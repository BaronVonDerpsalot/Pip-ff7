extends Node
## Notes a line by touch alone, then copies it. Run with xvfb and -- --companion-dir=/tmp/shot3/notes.

func _ready() -> void:
	await get_tree().process_frame
	DebugMenu.add_key()
	DialogueNotes.install(self)
	var notes := DialogueNotes.current()
	var touch := TouchControls.new()
	add_child(touch)
	touch.visible = true
	var said := ""
	for raw in FileAccess.get_file_as_string("res://lines/story_3d.txt").split("\n"):
		if raw.begins_with("Firefly: ") or (said == "" and raw.contains(": ") and not raw.begins_with("#") and not raw.begins_with("sets")):
			said = raw
	notes._add({"who": said.get_slice(": ", 0), "text": said.substr(said.find(": ") + 2), "kind": "talk",
			"conversation": "", "hint": "res://lines/story_3d.txt", "mood": "", "expression": ""})
	await _frames(3)
	await _tap(touch, Vector2(420, 110))   # Note
	await _push(touch, Vector2(0, -0.9))   # up to the row for words
	await _tap(touch, Vector2(1690, 820))  # Talk
	await _shot("typing")
	print("EDITING ", notes._words.is_editing())
	notes._words.text = "typed by thumb"
	notes._words.text_submitted.emit(notes._words.text)
	await _frames(5)
	await _tap(touch, Vector2(420, 110))
	await _tap(touch, Vector2(1690, 820))  # a verdict, no words
	await _frames(5)
	print("FOLDER ", Companion.folder())
	print(ReviewList.copy_text())
	get_tree().quit()

func _tap(t: TouchControls, at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.position = at
		e.pressed = down
		t._input(e)
		await _frames(3)

func _push(t: TouchControls, by: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.position = TouchControls.STICK_HOME
	e.pressed = true
	t._input(e)
	var d := InputEventScreenDrag.new()
	d.position = TouchControls.STICK_HOME + by * TouchControls.STICK_RADIUS
	t._input(d)
	await _frames(3)
	e.pressed = false
	t._input(e)
	await _frames(3)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name_: String) -> void:
	await _frames(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shot3/%s.png" % name_)
