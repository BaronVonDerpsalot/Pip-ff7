extends SmokeTest
## A phone with no pad (THE-389): the on-screen stick moves through a menu one row a push, Talk picks, and Back leaves.

var touch: TouchControls


func _press(at: Vector2, down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = at
	e.pressed = down
	touch._input(e)


func _push(by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 3
	e.position = TouchControls.STICK_HOME + by * TouchControls.STICK_RADIUS
	touch._input(e)


func _button(action: StringName) -> void:
	for b in touch.buttons:
		if b["action"] == action:
			_press(b["pos"])
			await _frames(2)
			_press(b["pos"], false)
			await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_the_stick_and_back_work_in_the_garage() -> void:
	var kept := GameState.to_dict()
	GameState.reset()
	for f: String in [KartGarage.MET, KartGarage.SHOWN_ROUND, KartGarage.SEAT, KartGarage.LAMPS, KartGarage.NAMED]:
		GameState.set_flag(f)
	touch = TouchControls.new()
	add_child(touch)
	var garage := KartGarage.new()
	add_child(garage)
	var shut := [false]
	garage.closed.connect(func() -> void: shut[0] = true)
	garage._age = 1.0
	_press(TouchControls.STICK_HOME)
	for y: float in [0.3, 0.7, 0.8, 0.9]:
		_push(Vector2(0, y))
	check(garage.row == 1, "one push of the stick moved %d rows" % garage.row)
	_push(Vector2(0, 0.1))
	_push(Vector2(0.1, 1.0))
	check(garage.row == 2, "a second push went to row %d" % garage.row)
	_press(Vector2.ZERO, false)
	check(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "letting go leaves Pip walking")
	await _button(&"cancel")
	check(shut[0], "Back doesn't leave the garage")
	garage.free()
	GameState.from_dict(kept)


## Stands in for the piano mid-game: all TouchControls asks of it is where its lanes are.
class FakePiano extends Node:
	func thumb_spots() -> Dictionary:
		return {&"move_left": Vector2(456, 868), &"piano_a": Vector2(1360, 964)}


func test_menu_and_the_pianos_places_are_thumb_buttons() -> void:
	GameSettings.ensure()
	NightPiano.ensure_actions()
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	await _frames(2)
	var menu: Dictionary = touch.buttons.filter(func(b: Dictionary) -> bool: return b["action"] == &"menu")[0]
	_press(menu["pos"])
	await _frames(2)
	check(Input.is_action_pressed("menu"), "the Menu button doesn't press menu")
	_press(menu["pos"], false)
	await _frames(2)
	var piano := FakePiano.new()
	piano.add_to_group(TouchControls.PIANO_GROUP)
	add_child(piano)
	await _frames(2)
	_press(Vector2(1360, 964))
	await _frames(2)
	check(Input.is_action_pressed("piano_a"), "tapping the piano's letter doesn't press it")
	check(not Input.is_action_pressed("talk"), "Talk is still under the thumb at the piano")
	piano.free()
	await _frames(2)
	check(not Input.is_action_pressed("piano_a"), "the letter stays down after the piano has gone")
	_press(Vector2.ZERO, false)
	touch.free()
	touch = null


func test_note_shows_after_a_line_and_opens_the_note() -> void:
	DebugMenu.add_key()
	var had := DialogueNotes.current()
	DialogueNotes.install(self)
	var notes := DialogueNotes.current()
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	await _frames(2)
	var note: Dictionary = touch.buttons.filter(func(b: Dictionary) -> bool: return b.get("show", "") == "note")[0]
	_press(note["pos"])
	_press(note["pos"], false)
	await _frames(2)
	check(not DialogueNotes.is_open(), "Note is there with nothing said")
	notes._add({"who": "Mole", "text": "Mind the gap.", "kind": "talk", "conversation": "", "hint": "", "mood": "", "expression": ""})
	await _frames(2)
	_press(note["pos"])
	_press(note["pos"], false)
	await _frames(2)
	check(DialogueNotes.is_open(), "Note doesn't open the note")
	await _button(&"cancel")
	await _frames(2)
	check(not DialogueNotes.is_open(), "Back doesn't close the note")
	if had == null:
		notes.free()
	else:
		notes._heard.clear()
	touch.free()
	touch = null


func test_review_opens_the_list_with_no_pad() -> void:
	var had := ReviewList.current()
	ReviewList.install(get_tree())
	await _frames(2)
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	await _frames(2)
	await _button(ReviewList.ACTION)
	check(ReviewList.current().page != ReviewList.Page.CLOSED, "Review doesn't open the list")
	await _button(ReviewList.ACTION)
	check(ReviewList.current().page == ReviewList.Page.CLOSED, "Review doesn't close it again")
	if had == null:
		ReviewList.current().free()
	touch.free()
	touch = null


func test_talk_presses_the_button_the_stick_is_on() -> void:
	if touch == null:
		touch = TouchControls.new()
		add_child(touch)
	var box := VBoxContainer.new()
	add_child(box)
	var picked := [""]
	for what: String in ["one", "two"]:
		var b := Button.new()
		b.text = what
		b.pressed.connect(func() -> void: picked[0] = what)
		box.add_child(b)
	await _frames(2)
	(box.get_child(0) as Button).grab_focus()
	_press(TouchControls.STICK_HOME)
	_push(Vector2(0, 0.9))
	_press(Vector2.ZERO, false)
	await _button(&"talk")
	check(picked[0] == "two", "picked \"%s\", not two" % picked[0])
	box.free()
	touch.free()
