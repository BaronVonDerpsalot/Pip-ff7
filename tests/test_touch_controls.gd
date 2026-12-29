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
	for f: String in [KartGarage.MET, KartGarage.SHOWN_ROUND, KartGarage.SEAT, KartGarage.HOLD_TOLD, KartGarage.LAMPS, KartGarage.NAMED]:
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
	notes._list.push_front({"who": "Vole", "text": "Earlier.", "kind": "talk"})
	notes._pick = 1
	_press(TouchControls.STICK_HOME)
	_push(Vector2(-0.9, 0.3))  # a thumb going left, not level
	await _frames(3)
	_press(Vector2.ZERO, false)
	await _frames(2)
	check(notes._pick == 0 and notes._row == 0, "a sideways push picked line %d, row %d" % [notes._pick, notes._row])
	_press(TouchControls.STICK_HOME)
	_push(Vector2(0.2, -0.9))
	await _frames(3)
	_press(Vector2.ZERO, false)
	await _frames(2)
	check(notes._row == DialogueNotes.VERDICTS.size(), "up from the top isn't the row for words")
	await _button(&"talk")
	check(notes._words.has_focus() and notes._words.is_editing(), "Talk doesn't go into the box for words")
	check(not notes._rows[0].visible, "the verdicts don't make way for the keyboard")
	await _button(&"cancel")
	check(not notes._words.has_focus() and notes._rows[0].visible and DialogueNotes.is_open(), "Back doesn't leave the box")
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


func test_sprint_is_held_and_only_where_he_can() -> void:
	GameSettings.ensure()
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	await _frames(2)
	var at := Vector2(1315, 760)
	_press(at)
	await _frames(2)
	check(not Input.is_action_pressed("sprint"), "Sprint is there with nowhere to sprint")
	_press(at, false)
	var bar := Sprint.bar(self, null)
	await _frames(2)
	_press(at)
	await _frames(2)
	check(Input.is_action_pressed("sprint"), "holding Sprint doesn't sprint")
	_press(at, false)
	await _frames(2)
	check(not Input.is_action_pressed("sprint"), "Sprint stays down after letting go")
	bar.get_parent().free()
	touch.free()
	touch = null


func test_the_review_card_hides_shows_and_can_be_put_down() -> void:
	var had := ReviewList.current()
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	await _frames(2)
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	list.item = ReviewList.items()[0]
	await _frames(2)
	check(list.card_button() == "Hide", "no Hide button with an item in hand")
	await _button(ReviewList.HIDE_ACTION)
	check(list.card_button() == "Show", "Hide doesn't hide the card")
	await _button(ReviewList.HIDE_ACTION)
	check(list.card_button() == "Hide", "Show doesn't bring the card back")
	list._drop()
	await _frames(2)
	check(list.item.is_empty() and list.card_button() == "", "Put it down leaves the card")
	if had == null:
		list.free()
	touch.free()
	touch = null


func test_the_debug_menu_opens_is_steered_and_closes_by_thumb() -> void:
	touch = TouchControls.new()
	add_child(touch)
	touch.visible = true
	await _frames(2)
	await _button(DebugMenu.ACTION)
	await _frames(2)
	check(DebugMenu.is_showing(), "Debug doesn't open the menu")
	var menu := DebugMenu._open
	check(menu._panel.position.x + DebugMenu.PANEL_W < 1585.0, "the menu sits under Talk")
	var from := menu._choice
	_press(TouchControls.STICK_HOME)
	_push(Vector2(0, 0.9))
	await _frames(3)
	_press(Vector2.ZERO, false)
	await _frames(2)
	check(menu._choice != from, "the stick doesn't move down the rows")
	await _button(&"talk")
	await _frames(3)
	check(menu._pages.size() == 2, "Talk doesn't pick a row (%s)" % [menu._pages])
	await _button(&"cancel")
	await _frames(3)
	check(menu._pages.size() == 1, "Back doesn't go back a page")
	await _button(DebugMenu.ACTION)
	await _frames(3)
	check(not DebugMenu.is_open(), "Debug doesn't close the menu")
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
