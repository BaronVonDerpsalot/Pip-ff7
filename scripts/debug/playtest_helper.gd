class_name PlaytestHelper
extends CanvasLayer
## The playtest helper: an on-screen readout for play sessions, off by default, switched on in the debug menu
## ("Playtest helper"). It shows the screen, Pip's spot, the exit he took, story flags, frame rate and any script
## errors; drops marks (K, or RB on the pad: a note with the state and a screenshot); shows a "what to look for"
## note on screens that have one (lines/playtest_notes.cfg); and writes a session report, in markdown, to
## user://playtest/<start time>/report.md (and a copy in Documents/PipPlaytest/ where that works).
## The report is meant to be pasted into the project chat. Recipe: docs/recipes/playtest-helper.md.

const NOTES_FILE := "res://lines/playtest_notes.cfg"
const KEY_ACTION_MARK := &"playtest_mark"
const KEY_ACTION_REPORT := &"playtest_report"
const KEY_ACTION_NOTE := &"playtest_note"
const NOTE_SECONDS := 14.0
const DIP_FPS := 30.0
const MAX_ERRORS := 200
const MAX_FLAG_LINES := 5

static var on := false
static var _current: PlaytestHelper
static var _logger: _ErrorLog

var _panel: PanelContainer
var _label: Label
var _toast: Label
var _toast_left := 0.0
var _note_box: PanelContainer
var _note_label: Label
var _note_left := 0.0
var _note_wanted := true

var _started := Time.get_unix_time_from_system()
var _stamp := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
var _screens: Array[Dictionary] = []  # {"path", "name", "at", "left", "min_fps", "exit"}
var _marks: Array[Dictionary] = []
var _dips: Array[Dictionary] = []
var _scene_seen: Node
var _fps_avg := 60.0
var _in_dip := false
var _dip_min := 999.0
var _dip_at := 0.0
var _dip_screen := ""
var _notes := ConfigFile.new()
var _notes_ok := false
var _noted: Array[String] = []  # note keys shown this session
var _branch := ""
var _last_save := 0.0
var _dirty := false


## Adds the keys (kept out of project.godot, like the other debug keys): K and RB mark, P writes the report, H
## shows or hides the note. DebugMenu.add_key calls this. K, P and H are free; RB is only used by the debug menu
## itself, as its x10 modifier, and the helper skips marks while the menu is open.
static func add_keys() -> void:
	LookTrial.add_key(KEY_ACTION_MARK, KEY_K)
	LookTrial.add_key(KEY_ACTION_REPORT, KEY_P)
	LookTrial.add_key(KEY_ACTION_NOTE, KEY_H)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_RIGHT_SHOULDER
	InputMap.action_add_event(KEY_ACTION_MARK, pad)


## Turns the helper on or off (the debug menu's toggle).
static func set_on(tree: SceneTree, value: bool) -> void:
	on = value
	if value:
		if not is_instance_valid(_current):
			_current = PlaytestHelper.new()
			_current.name = "PlaytestHelper"
			tree.root.add_child(_current)
	elif is_instance_valid(_current):
		_current.write_report(false)
		_current.queue_free()
		_current = null


static func current() -> PlaytestHelper:
	return _current if is_instance_valid(_current) else null


func _ready() -> void:
	layer = 117
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _logger == null:
		_logger = _ErrorLog.new()
		OS.add_logger(_logger)
	_branch = git_info()
	_notes_ok = _notes.load(NOTES_FILE) == OK
	_build_ui()
	set_process_input(true)


func _build_ui() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.62)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color(0.9, 1.0, 0.9))
	_panel.add_child(_label)

	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 44)
	_toast.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.position = Vector2(760, 40)
	_toast.visible = false
	add_child(_toast)

	_note_box = PanelContainer.new()
	var nstyle := StyleBoxFlat.new()
	nstyle.bg_color = Color(0.05, 0.08, 0.16, 0.86)
	nstyle.border_color = Color(1.0, 0.85, 0.35)
	nstyle.set_border_width_all(3)
	nstyle.set_corner_radius_all(12)
	nstyle.set_content_margin_all(18)
	_note_box.add_theme_stylebox_override("panel", nstyle)
	_note_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.custom_minimum_size = Vector2(1180, 0)
	_note_box.position = Vector2(700, 130)
	_note_box.visible = false
	add_child(_note_box)
	_note_label = Label.new()
	_note_label.add_theme_font_size_override("font_size", 28)
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.custom_minimum_size = Vector2(1140, 0)
	_note_box.add_child(_note_label)


# --- Input ---

func _input(event: InputEvent) -> void:
	if event.is_echo() or DialogueNotes.is_open():
		return  # typing a note on a line mustn't mark, write the report or hide the note
	if event.is_action_pressed(KEY_ACTION_MARK):
		if DialogueNotes.takes(event):
			return  # somebody was just talking: it is a note on that line (DialogueNotes)
		# RB is the debug menu's x10 modifier while it is open; a key press still marks.
		if DebugMenu.is_open() and event is InputEventJoypadButton:
			return
		mark()
	elif event.is_action_pressed(KEY_ACTION_REPORT):
		write_report(true)
		toast("Report saved and copied")
	elif event.is_action_pressed(KEY_ACTION_NOTE):
		_note_wanted = not _note_wanted
		if _note_wanted and _note_label.text != "":
			_note_left = NOTE_SECONDS
		else:
			_note_left = 0.0
		_note_box.visible = _note_left > 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if on and _screens.size() > 0:
			write_report(false)


# --- Per frame ---

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene_seen and scene != null and not ScreenChanger.busy:
		_scene_seen = scene
		_arrived(scene)
	_track_fps(delta)
	_toast_left = maxf(0.0, _toast_left - delta)
	_toast.visible = _toast_left > 0.0
	if _note_box.visible:
		_note_left -= delta
		_note_box.modulate.a = clampf(_note_left, 0.0, 1.0)
		if _note_left <= 0.0:
			_note_box.visible = false
	_panel.position = Vector2(24, 190 if DebugMenu.show_fps else 20)
	_label.text = "\n".join(_overlay_lines())
	_last_save += delta
	if _dirty and _last_save > 8.0:
		write_report(false)


func _track_fps(delta: float) -> void:
	if delta <= 0.0 or ScreenChanger.busy:
		return
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	_fps_avg = lerpf(_fps_avg, 1.0 / real_delta, clampf(real_delta * 2.0, 0.02, 1.0))
	var screen_name := _screen_name()
	if _screens.size() > 0:
		var cur: Dictionary = _screens[-1]
		cur["min_fps"] = minf(cur["min_fps"], _fps_avg)
		cur["left"] = _now()
	if _fps_avg < DIP_FPS:
		if not _in_dip:
			_in_dip = true
			_dip_min = _fps_avg
			_dip_at = _now()
			_dip_screen = screen_name
		_dip_min = minf(_dip_min, _fps_avg)
	elif _in_dip and _fps_avg > DIP_FPS + 5.0:
		_in_dip = false
		if _dips.size() < 60:
			_dips.append({"at": _dip_at, "screen": _dip_screen, "min": _dip_min, "for": _now() - _dip_at})
			_dirty = true


func _arrived(scene: Node) -> void:
	var from := ""
	var entry := ""
	if _screens.size() > 0:
		from = _screens[-1]["name"]
		entry = str(ScreenChanger.last_entry)
	var exit_text := ""
	if ScreenChanger.last_to == scene.scene_file_path and ScreenChanger.last_from != "":
		exit_text = "%s via entry '%s'" % [ScreenChanger.last_from.get_file().get_basename(), entry] if entry != "" else ScreenChanger.last_from.get_file().get_basename()
	elif from != "":
		exit_text = "%s (not an exit)" % from
	_screens.append({
		"path": scene.scene_file_path,
		"name": scene.scene_file_path.get_file().get_basename(),
		"at": _now(),
		"left": _now(),
		"min_fps": 999.0,
		"arrived_from": exit_text,
	})
	_in_dip = false
	_dirty = true
	_show_note_for(scene.scene_file_path.get_file().get_basename())


func _show_note_for(screen_name: String) -> void:
	_note_box.visible = false
	_note_label.text = ""
	if not _notes_ok:
		return
	var parts: Array[String] = []
	if not _noted.has("_start") and _notes.has_section("_start"):
		_noted.append("_start")
		parts.append_array(_note_lines("_start"))
	if _notes.has_section(screen_name):
		if not _noted.has(screen_name):
			_noted.append(screen_name)
		parts.append_array(_note_lines(screen_name))
	if parts.is_empty():
		return
	_note_label.text = "LOOK FOR  (H hides)\n" + "\n".join(parts)
	_note_left = NOTE_SECONDS
	_note_box.visible = _note_wanted
	_note_box.modulate.a = 1.0


func _note_lines(section: String) -> Array[String]:
	var out: Array[String] = []
	var look: Variant = _notes.get_value(section, "look", [])
	if look is String:
		look = [look]
	for line in look:
		out.append("• " + str(line))
	var ask: String = str(_notes.get_value(section, "ask", ""))
	if ask != "":
		out.append("? " + ask)
	return out


# --- What is shown ---

static func _now_since(start: float) -> float:
	return Time.get_unix_time_from_system() - start


func _now() -> float:
	return _now_since(_started)


func _screen_name() -> String:
	var scene := get_tree().current_scene
	return scene.scene_file_path.get_file().get_basename() if scene else "(no scene)"


func _pip() -> Pip:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for n in scene.find_children("*", "", true, false):
		if n is Pip:
			return n
	return null


func _flag_lines() -> Array[String]:
	var names: Array[String] = []
	for k in GameState.flags:
		var v: Variant = GameState.flags[k]
		if v is bool and not v:
			continue
		names.append(str(k) if v is bool else "%s=%s" % [k, v])
	names.sort()
	return names


func _woken_count() -> int:
	var n := 0
	for id in GameState.npcs:
		if GameState.get_npc_flag(id, "woken", false):
			n += 1
	return n


func _overlay_lines() -> Array[String]:
	var scene := get_tree().current_scene
	var lines: Array[String] = []
	lines.append("PLAYTEST  %s   K / RB mark (note a line, after talk) · P report · H note" % _clock_text(_now()))
	lines.append("%s" % _screen_name())
	if scene:
		lines.append(scene.scene_file_path.trim_prefix("res://"))
	var pip := _pip()
	if pip:
		lines.append("Pip %d, %d" % [pip.position.x, pip.position.y])
	if _screens.size() > 0 and _screens[-1]["arrived_from"] != "":
		lines.append("came from: " + _screens[-1]["arrived_from"])
	if ScreenChanger.last_from != "":
		lines.append("last exit: %s → %s" % [ScreenChanger.last_from.get_file().get_basename(), ScreenChanger.last_to.get_file().get_basename()])
	var flags := _flag_lines()
	if flags.is_empty():
		lines.append("flags: none")
	else:
		var shown := flags.slice(0, MAX_FLAG_LINES)
		lines.append("flags: " + ", ".join(shown) + (" +%d" % (flags.size() - MAX_FLAG_LINES) if flags.size() > MAX_FLAG_LINES else ""))
	var quests := QuestLog.active_quests()
	if quests.size() > 0:
		lines.append("quests: " + ", ".join(quests))
	lines.append("woken: %d" % _woken_count())
	lines.append("%d fps   marks %d   screens %d" % [Engine.get_frames_per_second(), _marks.size(), _screens.size()])
	if _branch != "":
		lines.append(_branch)
	var err := _logger.counts() if _logger else Vector2i.ZERO
	if err.x + err.y > 0:
		lines.append("errors %d   warnings %d" % [err.x, err.y])
		var last := _logger.last_line()
		if last != "":
			lines.append("! " + last.left(70))
	return lines


func _clock_text(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


func toast(text: String) -> void:
	_toast.text = text
	_toast_left = 2.2
	_toast.visible = true


# --- Marks ---

## Drops a mark: the time, the state and a screenshot.
func mark() -> void:
	var n := _marks.size() + 1
	var shot := ""
	var dir := _session_dir()
	var img := get_viewport().get_texture().get_image()
	if img:
		shot = "mark_%02d.png" % n
		# The overlay and its own toast would be in the shot, which is what the player saw, so leave them.
		img.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
		img.save_png(dir.path_join(shot))
	_marks.append({
		"n": n,
		"at": _now(),
		"screen": _screen_name(),
		"state": _state_lines(),
		"shot": shot,
	})
	toast("Mark %d  %s" % [n, _clock_text(_now())])
	_dirty = true
	write_report(false)


func _state_lines() -> Array[String]:
	var out: Array[String] = []
	var pip := _pip()
	if pip:
		out.append("Pip at %d, %d" % [pip.position.x, pip.position.y])
	if ScreenChanger.last_from != "":
		out.append("last exit %s → %s (entry %s)" % [ScreenChanger.last_from.get_file().get_basename(), ScreenChanger.last_to.get_file().get_basename(), ScreenChanger.last_entry if str(ScreenChanger.last_entry) != "" else "default"])
	out.append("flags: " + (", ".join(_flag_lines()) if not _flag_lines().is_empty() else "none"))
	out.append("quests: " + (", ".join(QuestLog.active_quests()) if QuestLog.active_quests().size() > 0 else "none") + "; woken %d" % _woken_count())
	out.append("%d fps" % Engine.get_frames_per_second())
	var weather := get_tree().root.get_node_or_null("Weather")
	if weather and weather.has_method("clock_text"):
		out.append("time: " + str(weather.call("clock_text")))
	var err := _logger.counts() if _logger else Vector2i.ZERO
	out.append("errors so far %d, warnings %d" % [err.x, err.y])
	return out


# --- The report ---

func _session_dir() -> String:
	var dir := "user://playtest/" + _stamp
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func report_text() -> String:
	var t := PackedStringArray()
	t.append("## Playtest report %s" % _stamp.replace("_", " "))
	t.append("")
	t.append("- Build: %s" % (_branch if _branch != "" else "unknown (no git here)"))
	t.append("- Played: %s   Screens visited: %d   Marks: %d" % [_clock_text(_now()), _screens.size(), _marks.size()])
	t.append("- Device: %s, %s, pad %s" % [OS.get_name(), RenderingServer.get_video_adapter_name(), "yes" if Input.get_connected_joypads().size() > 0 else "no"])
	t.append("- Screenshots: `%s`" % ProjectSettings.globalize_path(_session_dir()))
	t.append("")
	t.append("### Marks")
	if _marks.is_empty():
		t.append("(none)")
	for m in _marks:
		t.append("%d. **%s** on `%s`" % [m["n"], _clock_text(m["at"]), m["screen"]])
		for line in m["state"]:
			t.append("   - " + line)
		if m["shot"] != "":
			t.append("   - screenshot: %s" % m["shot"])
	t.append("")
	t.append("### Screens in order")
	for i in _screens.size():
		var s: Dictionary = _screens[i]
		var line := "%d. `%s` at %s, %s" % [i + 1, s["name"], _clock_text(s["at"]), "%ds" % int(s["left"] - s["at"])]
		if s["min_fps"] < 999.0:
			line += ", lowest %d fps" % int(s["min_fps"])
		if s["arrived_from"] != "":
			line += "  (from " + s["arrived_from"] + ")"
		t.append(line)
	t.append("")
	t.append("### Frame-rate dips (under %d fps)" % int(DIP_FPS))
	if _dips.is_empty() and not _in_dip:
		t.append("(none)")
	for d in _dips:
		t.append("- %s on `%s`: down to %d fps for %.1fs" % [_clock_text(d["at"]), d["screen"], int(d["min"]), d["for"]])
	if _in_dip and _dips.size() < 60:
		t.append("- %s on `%s`: down to %d fps, still low at the end of the session" % [_clock_text(_dip_at), _dip_screen, int(_dip_min)])
	t.append("")
	t.append("### Errors and warnings")
	var errors: Array[String] = _logger.report_lines() if _logger else []
	if errors.is_empty():
		t.append("(none)")
	for e in errors:
		t.append("- " + e)
	t.append("")
	t.append("### What it asked me to look for")
	if _noted.is_empty():
		t.append("(no notes were shown)")
	for key in _noted:
		t.append("- `%s`: %s" % [key, " / ".join(_note_lines(key))])
	return "\n".join(t) + "\n"


## Writes the report to user://playtest/<start>/report.md, a copy to Documents/PipPlaytest/ (best effort), and, if
## `copy`, onto the clipboard.
func write_report(copy: bool) -> void:
	_last_save = 0.0
	_dirty = false
	var text := report_text()
	var path := _session_dir().path_join("report.md")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()
	if copy:
		var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		if docs != "":
			var out_dir := docs.path_join("PipPlaytest").path_join(_stamp)
			if DirAccess.make_dir_recursive_absolute(out_dir) == OK:
				var g := FileAccess.open(out_dir.path_join("report.md"), FileAccess.WRITE)
				if g:
					g.store_string(text)
					g.close()
					for m in _marks:
						if m["shot"] != "":
							DirAccess.copy_absolute(_session_dir().path_join(m["shot"]), out_dir.path_join(m["shot"]))
		DisplayServer.clipboard_set(text)
		print("Playtest report: ", ProjectSettings.globalize_path(path))


## Where the report is, for the debug menu.
func report_path() -> String:
	return ProjectSettings.globalize_path(_session_dir().path_join("report.md"))


## "main 5d52a30" from the project's .git folder, when there is one (the editor and a clone; not an export).
static func git_info() -> String:
	var root := ProjectSettings.globalize_path("res://")
	var head := FileAccess.get_file_as_string(root.path_join(".git/HEAD")).strip_edges()
	if head == "":
		return ""
	var branch := head.trim_prefix("ref: refs/heads/")
	var sha := ""
	if head.begins_with("ref: "):
		sha = FileAccess.get_file_as_string(root.path_join(".git/" + head.trim_prefix("ref: "))).strip_edges()
		if sha == "":
			for l in FileAccess.get_file_as_string(root.path_join(".git/packed-refs")).split("\n"):
				if l.ends_with(" " + head.trim_prefix("ref: ")):
					sha = l.split(" ")[0]
	else:
		sha = head
		branch = "detached"
	return "%s %s" % [branch, sha.left(7)]


## Collects script errors and warnings from the engine's log, from any thread.
class _ErrorLog extends Logger:
	var _mutex := Mutex.new()
	var _errors := 0
	var _warnings := 0
	var _seen: Dictionary = {}  # text -> {"n", "kind"}
	var _last := ""

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, backtraces: Array[ScriptBacktrace]) -> void:
		var is_warning := error_type == Logger.ERROR_TYPE_WARNING
		var text := rationale if rationale != "" else code
		# A script's own push_error reports the engine's file; the first script frame says where it came from.
		if backtraces.size() > 0 and backtraces[0].get_frame_count() > 0:
			file = backtraces[0].get_frame_file(0)
			line = backtraces[0].get_frame_line(0)
		text = "%s (%s:%d)" % [text.strip_edges().replace("\n", " ").left(160), file.get_file(), line]
		_mutex.lock()
		if is_warning:
			_warnings += 1
		else:
			_errors += 1
		if _seen.size() < MAX_ERRORS or _seen.has(text):
			var e: Dictionary = _seen.get(text, {"n": 0, "kind": "warning" if is_warning else "error"})
			e["n"] += 1
			_seen[text] = e
		_last = text
		_mutex.unlock()

	func counts() -> Vector2i:
		_mutex.lock()
		var c := Vector2i(_errors, _warnings)
		_mutex.unlock()
		return c

	func last_line() -> String:
		_mutex.lock()
		var l := _last
		_mutex.unlock()
		return l

	func report_lines() -> Array[String]:
		var out: Array[String] = []
		_mutex.lock()
		for text in _seen:
			out.append("%s ×%d: %s" % [_seen[text]["kind"], _seen[text]["n"], text])
		_mutex.unlock()
		return out
