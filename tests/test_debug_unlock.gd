extends SmokeTest
## L3 + R3 shows the debug things and the next one hides them; one stick alone does nothing.


func _stick(button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click_both() -> void:
	_stick(JOY_BUTTON_LEFT_STICK, true)
	_stick(JOY_BUTTON_RIGHT_STICK, true)
	await frames(3)
	_stick(JOY_BUTTON_LEFT_STICK, false)
	_stick(JOY_BUTTON_RIGHT_STICK, false)
	await frames(3)


func test_both_sticks_show_and_hide_debug() -> void:
	DebugMenu.unlocked = false
	for button: JoyButton in [JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_BACK]:
		_stick(button, true)
		await frames(2)
		_stick(button, false)
		await frames(2)
		check(not DebugMenu.unlocked and not DebugMenu.is_open(), "button %d alone brought debug out" % button)
		check(ReviewList.current() == null or ReviewList.current().page == ReviewList.Page.CLOSED, "button %d opened the review list" % button)
		if OptionsMenu.is_open():
			get_tree().root.find_children("*", "OptionsMenu", true, false)[0].close()
			await frames(2)
	await _click_both()
	check(DebugMenu.unlocked and DebugMenu.is_open(), "L3 + R3 didn't open the debug menu")
	await _click_both()
	check(not DebugMenu.unlocked and not DebugMenu.is_open(), "L3 + R3 again didn't hide it")
