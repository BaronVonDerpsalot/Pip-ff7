extends Node
## Seven taps on the title's logo take the setup line from the clipboard. Needs a window:
## xvfb-run -a godot --path . res://scratch/answer_post/taps.tscn


func _ready() -> void:
	AnswerPost.file = "user://taps_post_box.cfg"
	DirAccess.remove_absolute(AnswerPost.file)
	TitleWorld.enabled = false
	Canon.minutes = ""
	var title: Control = load("res://scenes/title_screen.tscn").instantiate()
	add_child(title)
	await get_tree().create_timer(1.5).timeout
	DisplayServer.clipboard_set("something else")
	await _tap(title)
	_say(not AnswerPost.is_set_up(), "anything else on the clipboard does nothing")
	DisplayServer.clipboard_set("pip-post http://127.0.0.1:9/exec secret")
	await _tap(title)
	_say(AnswerPost.is_set_up() and title._news.text == "Post box set up.", "the line is taken, and says so")
	DirAccess.remove_absolute(AnswerPost.file)
	get_tree().quit()


func _tap(title: Control) -> void:
	for i in 7:
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = get_viewport().get_screen_transform() * title._logo.get_global_rect().get_center()
			Input.parse_input_event(e)
			await get_tree().process_frame


func _say(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
