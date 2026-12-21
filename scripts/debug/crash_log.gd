class_name CrashLog
extends Node
## Saves what went wrong while the user plays, with nothing to switch on: script errors, engine and shader errors,
## crashes and freezes. ScreenChanger starts it, only where the debug menu exists (the editor and debug builds).
## Recipe: docs/recipes/crash-logs.md (how Claude collects them).
##
## One text file per play session, made only when something goes wrong, in `game-logs/` beside the repo folder
## (outside git: logs can hold paths), or user://game-logs/ when there is no repo around the game.
## Each entry is on disk before the engine moves on. That matters in the editor: a script error stops the game in
## the debugger, and the Stop button then kills it, so nothing saved later would survive.

const FOLDER := "game-logs"
## The main loop standing still this long counts as a freeze. Loading a district can take a few seconds.
const FREEZE_SECONDS := 8.0
const WATCH_MS := 100
const CONTEXT_EVERY := 0.5
const MAX_KINDS := 150  # different errors in one file
const MAX_FILES := 80
const RECENT_LINES := 25
## Sessions that never closed, one line each: the Stop button does that too, so it isn't a report by itself.
const ENDED_FILE := "ended-without-closing.txt"
const ALIVE_DIR := "user://crash_log_alive"
const ALIVE_EVERY := 10.0
const ALIVE_STALE := 30.0

static var _current: CrashLog

var _log: Catcher
var _thread := Thread.new()
var _next_context := 0.0


## Starts it once. Headless runs (tests, imports) are left out; `-- --no-crash-log` leaves out any other run, and
## `-- --crash-log-dir=<folder>` sends the files elsewhere.
static func start(host: Node) -> void:
	var args := OS.get_cmdline_user_args()
	if is_instance_valid(_current) or DisplayServer.get_name() == "headless" or args.has("--no-crash-log"):
		return
	_current = CrashLog.new()
	_current.name = "CrashLog"
	host.add_child(_current)


## Where the files go: beside the repo when the game runs from it or from a build next to it.
static func folder() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--crash-log-dir="):
			return arg.trim_prefix("--crash-log-dir=")
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(FOLDER)
	var dir := OS.get_executable_path().get_base_dir()
	for i in 4:  # ../builds/<platform>/game.exe sits beside the repo
		if FileAccess.file_exists(dir.path_join("Pip-ff7/project.godot")):
			return dir.path_join(FOLDER)
		dir = dir.get_base_dir()
	return ProjectSettings.globalize_path("user://" + FOLDER)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var stamp := "%s_%d" % [Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_"), OS.get_process_id()]
	var dir := folder()
	_log = Catcher.new(dir, stamp, "\n".join(PackedStringArray([
		"Pip FF7 play session %s" % stamp,
		"build: %s" % PlaytestHelper.git_info(),
		"started: %s" % ("from the Godot editor" if EngineDebugger.is_active() else "on its own"),
		"godot %s, %s, %s, %s" % [Engine.get_version_info().get("string", "?"), OS.get_name(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()],
		"arguments: %s" % " ".join(OS.get_cmdline_args() + OS.get_cmdline_user_args()),
	])))
	_update_context()
	_check_earlier_sessions(dir)
	OS.add_logger(_log)
	_thread.start(_log.watch)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now >= _next_context:
		_next_context = now + CONTEXT_EVERY
		_update_context()


## Kept ready from the main thread, because an error can come from any thread and a freeze is seen from another.
func _update_context() -> void:
	var scene := get_tree().current_scene
	var parts := PackedStringArray(["scene: %s" % (scene.scene_file_path if scene else "none yet")])
	if scene:
		var pip: Variant = scene.get("_pip")
		if pip == null:
			pip = scene.get("pip")
		if is_instance_valid(pip) and pip is Node3D:
			parts.append("Pip at %.1f, %.1f, %.1f" % [pip.global_position.x, pip.global_position.y, pip.global_position.z])
		elif is_instance_valid(pip) and pip is Node2D:
			parts.append("Pip at %d, %d" % [pip.position.x, pip.position.y])
	var changer := get_parent()
	if changer and str(changer.get("last_from")) not in ["", "<null>"]:
		parts.append("last exit: %s to %s" % [str(changer.get("last_from")).get_file(), str(changer.get("last_to")).get_file()])
	if changer and changer.get("busy") == true:
		parts.append("changing scene")
	parts.append("%d fps" % Engine.get_frames_per_second())
	_log.set_context(", ".join(parts))


## A session that closed properly removed its marker. One left behind was stopped from the editor, killed or crashed.
func _check_earlier_sessions(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(ALIVE_DIR)
	for file in DirAccess.get_files_at(ALIVE_DIR):
		var path := ALIVE_DIR.path_join(file)
		var last := FileAccess.get_modified_time(path)
		if Time.get_unix_time_from_system() - last < ALIVE_STALE:
			continue  # another copy of the game, still running
		var context := FileAccess.get_file_as_string(path).strip_edges()
		DirAccess.remove_absolute(path)
		if DirAccess.make_dir_recursive_absolute(dir) != OK:
			continue
		var out_path := dir.path_join(ENDED_FILE)
		var out := FileAccess.open(out_path, FileAccess.READ_WRITE if FileAccess.file_exists(out_path) else FileAccess.WRITE)
		if out:
			out.seek_end()
			out.store_line("%s (%s)" % [file.get_basename(), context])


func _exit_tree() -> void:
	if _log == null:
		return
	_log.stopping = true
	if _thread.is_started():
		_thread.wait_to_finish()
	OS.remove_logger(_log)
	_log.close()
	if _current == self:
		_current = null


## Listens to the engine's error stream (from any thread) and watches the main loop from its own thread.
class Catcher extends Logger:
	var stopping := false

	var _dir := ""
	var _path := ""
	var _alive_path := ""
	var _header := ""
	var _context := ""
	var _home := OS.get_environment("USERPROFILE" if OS.get_name() == "Windows" else "HOME")
	var _seen: Dictionary[String, int] = {}
	var _recent := PackedStringArray()
	var _file: FileAccess
	var _mutex := Mutex.new()
	var _writing := false
	var _crashing := false
	var _error_frame := -1

	func _init(dir: String, stamp: String, header: String) -> void:
		_dir = dir
		_path = dir.path_join(stamp + ".txt")
		_alive_path = ALIVE_DIR.path_join(stamp + ".txt")
		_header = header

	func set_context(text: String) -> void:
		_mutex.lock()
		_context = text
		_mutex.unlock()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_WARNING:
			return
		var kind: String = {Logger.ERROR_TYPE_SCRIPT: "SCRIPT ERROR", Logger.ERROR_TYPE_SHADER: "SHADER ERROR"}.get(error_type, "ERROR")
		var text := "%s\n  at %s:%d in %s" % [rationale if rationale != "" else code, file, line, function]
		for trace in backtraces:
			for i in trace.get_frame_count():
				text += "\n  from %s:%d in %s" % [trace.get_frame_file(i), trace.get_frame_line(i), trace.get_frame_function(i)]
		_mutex.lock()
		if not _writing:
			_error_frame = Engine.get_process_frames()
			var known := _seen.has(text)
			if known or _seen.size() < MAX_KINDS:
				_seen[text] = _seen.get(text, 0) + 1
			if not known and _seen.size() < MAX_KINDS:
				_entry(kind, text)
		_mutex.unlock()

	## Prints are kept as "what happened just before". The engine's crash handler prints its trace here too.
	func _log_message(message: String, _error: bool) -> void:
		_mutex.lock()
		if not _writing:
			var text := message.strip_edges(false, true)
			if _crashing:
				_write("  " + text + "\n")
			elif text.contains("Program crashed"):
				_crashing = true
				_entry("CRASH", text)
			elif text != "":
				_recent.append(text.left(300))
				if _recent.size() > RECENT_LINES:
					_recent.remove_at(0)
		_mutex.unlock()

	## The watching thread. It counts its own naps rather than reading a clock, so a PC that slept isn't a freeze.
	func watch() -> void:
		var frame := -1
		var still := 0.0
		var since_alive := ALIVE_EVERY
		var reported := false
		while not stopping:
			OS.delay_msec(WATCH_MS)
			var step := WATCH_MS / 1000.0
			since_alive += step
			if since_alive >= ALIVE_EVERY:
				since_alive = 0.0
				_mark_alive()
			var now := Engine.get_process_frames()
			if now != frame:
				if reported:
					_locked_entry("MOVING AGAIN", "The freeze above lasted about %d seconds." % roundi(still))
				frame = now
				still = 0.0
				reported = false
				continue
			still += step
			if still >= FREEZE_SECONDS and not reported:
				reported = true
				_locked_entry("FROZEN", _freeze_text(frame))

	func _freeze_text(frame: int) -> String:
		var text := "The game has not drawn a new frame for %d seconds." % roundi(FREEZE_SECONDS)
		if not EngineDebugger.is_active():
			return text
		if _error_frame == frame:
			return text + " The Godot editor stopped it on the error above."
		return text + " No error came first. In the editor this is a hang, a pause or breakpoint, or a script that failed to load."

	func _mark_alive() -> void:
		_mutex.lock()
		_writing = true
		var f := FileAccess.open(_alive_path, FileAccess.WRITE)
		if f:
			f.store_string(_context)
			f.close()
		_writing = false
		_mutex.unlock()

	func _locked_entry(kind: String, text: String) -> void:
		_mutex.lock()
		_entry(kind, text)
		_mutex.unlock()

	func _entry(kind: String, text: String) -> void:
		var out := "\n[%s] %s\n%s\n  while: %s\n" % [Time.get_time_string_from_system(), kind, text, _context]
		if not _recent.is_empty():
			out += "  printed just before:\n    " + "\n    ".join(_recent) + "\n"
			_recent.clear()
		_write(out)

	## `_writing` keeps an error raised in here from coming straight back in.
	func _write(text: String) -> void:
		_writing = true
		if _file == null:
			DirAccess.make_dir_recursive_absolute(_dir)
			_prune()
			_file = FileAccess.open(_path, FileAccess.WRITE)
			if _file:
				_file.store_string(_clean(_header) + "\n")
		if _file:
			_file.store_string(_clean(text))
			_file.flush()
		_writing = false

	## The user's home folder, and so his Windows name, never gets into a file that may be quoted on a public PR.
	func _clean(text: String) -> String:
		if _home.length() < 4:
			return text
		return text.replacen(_home, "~").replacen(_home.replace("\\", "/"), "~")

	## Only this logger's own session files, oldest first (their names sort by date).
	func _prune() -> void:
		var files: Array[String] = []
		for file in DirAccess.get_files_at(_dir):
			if file.begins_with("20") and file.ends_with(".txt"):
				files.append(file)
		files.sort()
		for i in maxi(0, files.size() - MAX_FILES + 1):
			DirAccess.remove_absolute(_dir.path_join(files[i]))

	func close() -> void:
		_mutex.lock()
		if _file:
			var repeats := ""
			for text in _seen:
				if _seen[text] > 1:
					repeats += "  %d times: %s\n" % [_seen[text], text.get_slice("\n", 0)]
			_write("\n[%s] Closed normally.\n%s" % [Time.get_time_string_from_system(), repeats])
			_file.close()
			_file = null
		_writing = true
		DirAccess.remove_absolute(_alive_path)
		_mutex.unlock()
