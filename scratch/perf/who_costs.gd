extends Node
## Headless: what each part of a standing-still frame in Wickwater costs the main thread, at a few spots (THE-314). It times a
## frame, then switches one kind of thing off at a time and times it again. Engine work (animation, skeletons) shows too.
##   godot --headless --path . res://scratch/perf/who_costs.tscn -- --nocap --no-crash-log [--at=OC.c]

const FRAMES := 400
var _w: Node


func _ready() -> void:
	Engine.max_fps = 0
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return other


func _run() -> void:
	_w.set("debug_frozen", true)
	_w.call("_skip_story_triggers")
	var sq: Dictionary = _w.get("squares")
	var pip: Node3D = _w.get("_pip")
	for id in _arg("at", "OC.c").split(","):
		var c: Vector2 = sq[id]["c"]
		c += Vector2(0, float(sq[id]["r"]) * 0.55)
		pip.position = Vector3(c.x, _w.call("_ground_y", c.x, c.y), c.y)
		_w.set("_cam_focus", Vector3.INF)
		_w.call("_update_stream", true)
		await get_tree().create_timer(3.0).timeout
		while not _w.get("_preloaded"):
			await get_tree().process_frame
		while _w.get("_building") or not (_w.get("_queue") as Array).is_empty() or not _w.call("ground_cover_ready", c):
			await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		await _at(id)
	get_tree().quit()


## One kind of thing after another is switched off and stays off, so each line is what that kind took off the frame.
func _at(id: String) -> void:
	var groups := {}
	for n: Node in _w.find_children("*", "", true, false):
		var key := ""
		if n is AnimationPlayer or n is AnimationTree:
			key = "(animation players)"
		elif n is AudioStreamPlayer3D or n is AudioStreamPlayer:
			key = "(sounds)"
		elif n is CPUParticles3D:
			key = "(particles)"
		elif n.is_processing() or n.is_physics_processing():
			key = (n.get_script() as Script).resource_path.get_file() if n.get_script() != null else n.get_class()
		if key != "":
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(n)
	groups["(district script)"] = [_w]
	print("AT %s, %d nodes" % [id, get_tree().get_node_count()])
	var before := await _time()
	print("COST %-26s %.2f ms a frame" % ["everything", before])
	for key: String in groups:
		for n: Node in groups[key]:
			if not is_instance_valid(n):
				continue
			if key.begins_with("("):
				if n != _w:
					n.process_mode = Node.PROCESS_MODE_DISABLED
			n.set_process(false)
			n.set_physics_process(false)
		var after := await _time()
		print("COST %-26s %.2f ms  x%d" % [key, before - after, (groups[key] as Array).size()])
		before = after
	for kind in ["Label3D", "Skeleton3D", "OmniLight3D", "Control"]:
		for n: Node in _w.find_children("*", kind, true, false):
			n.set("visible", false)
			n.set_process_internal(false)
			n.process_mode = Node.PROCESS_MODE_DISABLED
		var after := await _time()
		print("COST %-26s %.2f ms" % ["hide " + kind, before - after])
		before = after
	_w.process_mode = Node.PROCESS_MODE_DISABLED
	var off := await _time()
	print("COST %-26s %.2f ms" % ["the rest of the town", before - off])
	print("COST %-26s %.2f ms" % ["left (outside the town)", off])


## Milliseconds of processor time the main thread used, a frame. Read from Linux's own count, because a headless run sleeps
## out every frame to 6.9 ms and its wall clock hides anything shorter.
func _time(frames := FRAMES) -> float:
	for i in 8:
		await get_tree().process_frame
	var from := _cpu_ns()
	for i in frames:
		await get_tree().process_frame
	return (_cpu_ns() - from) / 1000000.0 / frames


func _cpu_ns() -> int:
	return int(FileAccess.open("/proc/self/task/%d/schedstat" % OS.get_process_id(), FileAccess.READ).get_line().get_slice(" ", 0))
