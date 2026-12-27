extends Node
## Walks into Wickwater, talks, and notes a line with the pad as the user would (dialogue-notes.md).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/dialogue_notes_probe/probe.tscn -- --companion-dir=/tmp/notes
## Saves the open panel to <that folder>/panel.png. Exits 1 if anything is wrong.

var _failed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("PASS " if ok else "FAIL ", what)
	_failed += 0 if ok else 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _press(button: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _frames(3)


func _key(code: Key, unicode := 0) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = unicode if down else 0
		e.pressed = down
		Input.parse_input_event(e)


func _run() -> void:
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/wickwater_3d.tscn")
	for i in 3000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s != null and s.get("_pip") != null and s.get("_starting") != true:
			break
	await _frames(60)
	var notes := DialogueNotes.current()
	_check(notes != null, "ScreenChanger started DialogueNotes")
	PlaytestHelper.set_on(get_tree(), true)
	var box := DialogueBox.open(get_tree(), "lantern_first", false, LakeLanterns.FILE)
	_check(box != null, "a talk opened")
	await get_tree().create_timer(1.0).timeout
	await _press(JOY_BUTTON_A)  # finish the line
	await _press(JOY_BUTTON_A)  # on to the next
	await get_tree().create_timer(1.0).timeout
	var at := box.at_line()
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(DialogueNotes.is_open() and get_tree().paused, "RB opens the note and stops the game")
	_check(PlaytestHelper.current()._marks.is_empty(), "the helper left that press alone")
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _press(JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	var shot := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(Companion.folder())
	if shot:
		shot.save_png(Companion.folder().path_join("panel.png"))
	await _press(JOY_BUTTON_A)
	await _frames(5)
	_check(not DialogueNotes.is_open() and not get_tree().paused, "talk (A) saves and carries on")
	_check(is_instance_valid(box) and box.at_line() == at, "the talk is still on the same line")
	var path := notes.notes_path()
	var lines := FileAccess.get_file_as_string(path).strip_edges().split("\n")
	_check(lines.size() == 2, "a session line and a note in %s" % path)
	var note: Dictionary = JSON.parse_string(lines[-1])
	print(JSON.stringify(note, " "))
	var line: Dictionary = note["moment"]["line"]
	_check(note["tag"] == DialogueNotes.VERDICTS[2], "the verdict under the hand")
	_check(line.get("file", "") == "lines/lake_lanterns.txt" and int(line.get("line", 0)) > 0, "where the line is written")
	_check(FileAccess.file_exists(path.get_base_dir().path_join(note["moment"]["shot"])), "a picture of the screen")

	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(DialogueNotes.is_open(), "a second note opens")
	await _press(JOY_BUTTON_B)
	await _frames(5)
	_check(not DialogueNotes.is_open() and not get_tree().paused, "B backs out")
	box.queue_free()
	await _frames(5)

	# words over a head, just after the talk, and typed words about them
	var bubble := Label3D.new()
	bubble.text = "Mind how you go."
	bubble.add_to_group(&"speech")
	get_tree().current_scene.add_child(bubble)
	var camera := get_viewport().get_camera_3d()
	bubble.global_position = camera.global_position - camera.global_basis.z * 6.0
	await get_tree().create_timer(0.6).timeout
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_key(KEY_TAB)
	await _frames(3)
	for c in "keh":  # K, E and H are keys the game uses
		_key(OS.find_keycode_from_string(c.to_upper()), c.unicode_at(0))
		await _frames(2)
	_check(DialogueNotes.is_open(), "typing doesn't save or close it")
	_key(KEY_ENTER)
	await _frames(8)
	lines = FileAccess.get_file_as_string(path).strip_edges().split("\n")
	note = JSON.parse_string(lines[-1])
	_check(note["moment"]["line"]["text"] == bubble.text and note["moment"]["line"]["kind"] == "bubble", "a bubble can be noted")
	_check(note["text"] == "keh" and not get_tree().paused, "typed words are saved: '%s'" % note["text"])
	bubble.queue_free()

	# a passer-by's words are found in the barks file
	var barks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lantern_market/barks.json"))
	var bark: String = barks["bark_after_tidier_frog"]["lines"][0]
	var found := DialogueNotes.source_of(bark)
	_check(found.get("conversation", "") == "bark_after_tidier_frog", "a bark's source: %s" % found)
	print("FAILED %d" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)
