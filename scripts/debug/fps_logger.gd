class_name FpsLogger
extends CanvasLayer
## The FPS session logger (THE-228): records EVERY frame's time to a CSV while the user plays, so a stutter
## that a once-a-second counter would miss still shows up. Toggle with F7 or the debug menu's "Record FPS log".
## Recipe: docs/recipes/fps-logging.md. Summary script: tools/perf/fps_summary.py.
##
## One CSV in user://perf/ (a copy goes to Documents/PipPerf/ when recording stops). Row kinds, in column `kind`:
##   F  every ordinary frame: just its times and the render counts (cheap).
##   S  once per half second: the full detail (fps, memory, scene, Pip, camera, ground cover, what is loading).
##   H  a hitch, any frame over HITCH_MS: the same full detail, so what was loading at that moment is on the line.
## Rows are collected in memory and appended to the file every few seconds, so the disk is never touched per frame.

const ACTION := &"debug_fps_log"
const DIR := "user://perf"
## A frame longer than this (about 30 fps) counts as a hitch and gets a full row. With the game capped at 30 every frame
## is that long, so then only one well over the cap's own length counts (`_hitch_ms`).
const HITCH_MS := 33.4
const OVER_CAP := 1.35
const SAMPLE_EVERY := 0.5
const FLUSH_EVERY := 4.0
const HEADER := "kind,t,fps,frame_ms,process_ms,physics_ms,draw_calls,primitives,objects,vmem_mb,scene,pip_x,pip_z,cam_x,cam_y,cam_z,cover_built,cover_pending,loading,render_cpu_ms,render_gpu_ms"

static var _current: FpsLogger

var _file: FileAccess
var _path := ""
var _lines := PackedStringArray()
var _t0 := 0
var _last := 0
var _frames := 0
var _hitches := 0
var _next_sample := 0.0
var _next_flush := 0.0
var _label: Label
var _scene_path := ""
var _scene_obj: Node


## Adds F7 as the key (kept out of project.godot, like the other debug keys). DebugMenu.add_key calls this.
static func add_key() -> void:
	LookTrial.add_key(ACTION, KEY_F7)


static func is_on() -> bool:
	return is_instance_valid(_current)


static func current_path() -> String:
	return _current._path if is_instance_valid(_current) else ""


## Starts or stops the recording. Returns the global path of the CSV when it starts or stops.
static func set_on(tree: SceneTree, on: bool) -> void:
	if on and not is_on():
		var logger := FpsLogger.new()
		tree.root.add_child(logger)
	elif not on and is_on():
		_current.stop()


static func toggle(tree: SceneTree) -> void:
	set_on(tree, not is_on())


func _ready() -> void:
	_current = self
	layer = 119
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(DIR)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_path = "%s/fps_%s.csv" % [DIR, stamp]
	_file = FileAccess.open(_path, FileAccess.WRITE)
	if _file == null:
		push_warning("FPS log: could not open " + _path)
		queue_free()
		return
	_file.store_line("# Pip FF7 fps log, godot %s, %s, %s, %s, window %s, started %s, cap %d" % [
		Engine.get_version_info().get("string", "?"), RenderingServer.get_video_adapter_name(),
		ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"), OS.get_name(),
		get_window().size, stamp, Engine.max_fps])
	_file.store_line(HEADER)
	_label = Label.new()
	_label.position = Vector2(24, 1010)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)   # the render_cpu_ms and render_gpu_ms columns
	_t0 = Time.get_ticks_usec()
	_last = _t0
	LookTrial.announce(self, "FPS log: recording")


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last) / 1000.0
	_last = now
	var t := (now - _t0) / 1000000.0
	_frames += 1
	var proc_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys_ms := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var objs := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var hitch := frame_ms > _hitch_ms()
	if hitch:
		_hitches += 1
	if hitch or t >= _next_sample:
		if t >= _next_sample:
			_next_sample = t + SAMPLE_EVERY
		_lines.append("%s,%.3f,%d,%.2f,%.2f,%.2f,%d,%d,%d,%s" % [
			"H" if hitch else "S", t, Engine.get_frames_per_second(), frame_ms, proc_ms, phys_ms, draws, prims, objs,
			_detail()])
	else:
		_lines.append("F,%.3f,,%.2f,%.2f,%.2f,%d,%d,%d" % [t, frame_ms, proc_ms, phys_ms, draws, prims, objs])
	if t >= _next_flush:
		_next_flush = t + FLUSH_EVERY
		_flush()
		_label.text = "● REC fps log  %d:%02d  %d hitches   (F7 stops)" % [int(t) / 60, int(t) % 60, _hitches]


static func _hitch_ms() -> float:
	return HITCH_MS if Engine.max_fps <= 0 else maxf(HITCH_MS, 1000.0 / Engine.max_fps * OVER_CAP)


## The full-detail tail of an S or H row (columns vmem_mb to loading).
func _detail() -> String:
	var vmem := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
	var scene := get_tree().current_scene
	var name := scene.scene_file_path.get_file() if scene else ""
	var pip := ""
	var cam := ",,"
	var cover_built := -1
	var cover_pending := -1
	var loading: Array[String] = []
	if scene:
		var p: Variant = scene.get("_pip")
		if p is Node3D:
			pip = "%.1f,%.1f" % [(p as Node3D).global_position.x, (p as Node3D).global_position.z]
		elif p is Node2D:
			pip = "%.1f,%.1f" % [(p as Node2D).position.x, (p as Node2D).position.y]
		else:
			pip = ","
		var holder: Variant = scene.get("_tuft_holder")
		if holder is Node:
			cover_built = (holder as Node).get_child_count()
		var pending: Variant = scene.get("_tuft_pending")
		if pending is Array:
			cover_pending = (pending as Array).size()
		var job: Variant = scene.get("_tuft_job")
		if job is Dictionary and not (job as Dictionary).is_empty():
			loading.append("cover_build")
		var jam: Variant = scene.get("_jam_job")
		if jam is Dictionary and not (jam as Dictionary).is_empty():
			loading.append("jam_build")
		var chunks: Variant = scene.get("_chunks")
		if chunks is Dictionary:
			for id: Variant in (chunks as Dictionary):
				var st: Variant = (chunks[id] as Dictionary).get("state", "")
				if str(st) == "building" or str(st) == "queued":
					loading.append("chunk_%s_%s" % [id, st])
	else:
		pip = ","
	var c := get_viewport().get_camera_3d()
	if c:
		cam = "%.1f,%.1f,%.1f" % [c.global_position.x, c.global_position.y, c.global_position.z]
	else:
		cam = ",,"
	var changer := get_tree().root.get_node_or_null("ScreenChanger")
	if changer and changer.get("busy"):
		loading.append("scene_change")
	if scene != _scene_obj:
		_scene_obj = scene
		loading.append("scene_new")
	var rid := get_viewport().get_viewport_rid()
	return "%.0f,%s,%s,%s,%d,%d,%s,%.2f,%.2f" % [vmem, name, pip, cam, cover_built, cover_pending, "+".join(loading),
			RenderingServer.viewport_get_measured_render_time_cpu(rid), RenderingServer.viewport_get_measured_render_time_gpu(rid)]


func _flush() -> void:
	if _file == null or _lines.is_empty():
		return
	_file.store_string("\n".join(_lines) + "\n")
	_file.flush()
	_lines.clear()


func stop() -> void:
	_flush()
	_file.close()
	var full := ProjectSettings.globalize_path(_path)
	var copy := ""
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs != "":
		var dir := docs.path_join("PipPerf")
		DirAccess.make_dir_recursive_absolute(dir)
		var dest := dir.path_join(_path.get_file())
		if DirAccess.copy_absolute(_path, dest) == OK:
			copy = dest
	_current = null
	_show_result(full, copy)
	queue_free()


## After stopping, a card with the file's path stays on screen for a while, so it can be read out or copied.
func _show_result(full: String, copy: String) -> void:
	var layer_node := CanvasLayer.new()
	layer_node.layer = 121
	var lab := Label.new()
	lab.text = "FPS log saved (%d hitches over %.0f ms):\n%s%s" % [_hitches, HITCH_MS, full,
			("\ncopy: " + copy) if copy != "" else ""]
	lab.position = Vector2(32, 880)
	lab.add_theme_font_size_override("font_size", 26)
	lab.add_theme_color_override("font_outline_color", Color.BLACK)
	lab.add_theme_constant_override("outline_size", 8)
	layer_node.add_child(lab)
	var root := get_tree().root
	root.add_child(layer_node)
	DisplayServer.clipboard_set(copy if copy != "" else full)
	print("FPS_LOG ", full)
	var timer := root.get_tree().create_timer(12.0)
	timer.timeout.connect(layer_node.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action(ACTION) and event.is_action_pressed(ACTION) and not event.is_echo():
		set_on(get_tree(), false)


func _exit_tree() -> void:
	if is_instance_valid(_current) and _current == self:
		_flush()
		_current = null
