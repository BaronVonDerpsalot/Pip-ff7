extends Node
## Runs every tests/test_*.gd and quits with exit code 0 when all pass, 1 otherwise. A test fails when it
## calls fail() or when Godot logs an error, script error or shader error while it runs. Warnings are listed
## but don't fail. Run it from the repo:
##   godot --headless --path . res://tests/run_tests.tscn
## Add `-- only=<file part>` to run a few, e.g. `-- only=input`. Headless, Godot draws nothing and its stand-in
## renderer logs errors about materials and shaders that a real one doesn't, so those are skipped there; run
## it in a window (or under xvfb-run in the cloud) to have shader errors count too.

const DIR := "res://tests/"


class ErrorCatcher extends Logger:
	var skip_renderer := DisplayServer.get_name() == "headless"
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := "%s (%s:%d %s)" % [rationale if rationale != "" else code, file, line, function]
		if skip_renderer and (file.begins_with("servers/rendering/") or error_type == Logger.ERROR_TYPE_SHADER):
			return
		_lock.lock()
		if error_type == Logger.ERROR_TYPE_WARNING:
			warnings.append(text)
		else:
			errors.append(text)
		_lock.unlock()

	func take() -> Array:
		_lock.lock()
		var out := [errors.duplicate(), warnings.duplicate()]
		errors.clear()
		warnings.clear()
		_lock.unlock()
		return out


func _ready() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.trim_prefix("only=")
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	await get_tree().process_frame  # the tree is still setting up in _ready, so a test that opens a menu can't go first
	for file in DirAccess.get_files_at(DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")) or (only != "" and not only in file):
			continue
		var test := (load(DIR + file) as GDScript).new() as SmokeTest
		test.name = file.get_basename()
		add_child(test)
		for m in test.get_method_list():
			var method: String = m["name"]
			if not method.begins_with("test_"):
				continue
			catcher.take()
			test.failures.clear()
			await test.call(method)
			await get_tree().process_frame
			# In the game a dialogue box goes with its scene; here the scene is this runner, so one a test's screen opened
			# would stay up and eat the next test's presses.
			for box in get_tree().get_nodes_in_group(&"dialogue_box"):
				box.queue_free()
			await get_tree().process_frame
			var logged := catcher.take()
			var problems: Array[String] = test.failures.duplicate()
			for e: String in logged[0]:
				problems.append("logged error: " + e)
			if problems.is_empty():
				passed += 1
				print("PASS  %s.%s" % [file.get_basename(), method])
			else:
				failed += 1
				print("FAIL  %s.%s" % [file.get_basename(), method])
				for p in problems:
					print("        " + p)
			for w: String in logged[1]:
				print("        (warning) " + w)
		test.queue_free()
		await get_tree().process_frame
	print("\n%d passed, %d failed" % [passed, failed])
	OS.remove_logger(catcher)
	get_tree().quit(0 if failed == 0 else 1)
