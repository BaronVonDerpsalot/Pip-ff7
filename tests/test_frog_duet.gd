extends SmokeTest
## The frog duet (THE-255) from the first card to the last: a stick held over is one answer, wrong notes are forgiven
## three times and then end it, a full tune wins, and every ending can be played on from.

const SCENE := "res://scenes/minigames/frog_duet.tscn"

var _arena: MinigameArena
var _duet: Node


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_duet = _arena.game
	_duet.set("note_time", 0.02)
	_duet.set("min_note_time", 0.02)
	Engine.time_scale = 8.0
	await frames(3)


func _close() -> void:
	Engine.time_scale = 1.0
	Input.action_release(&"move_left")
	GameState.clear_flag("frog_duet_best")
	GameState.clear_flag("frog_duet_done")
	_arena.queue_free()
	await frames(2)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await frames(2)


func _until(state: String) -> bool:
	var end := Time.get_ticks_msec() + 15000
	while _duet.get("_state") != state and Time.get_ticks_msec() < end:
		await frames(1)
	return _duet.get("_state") == state


func _action(right: bool) -> StringName:
	var i: int = _duet.get("_tune")[_duet.get("_played")]
	return _duet.get("ACTIONS")[i if right else (i + 1) % 4]


func test_win_then_encore() -> void:
	await _open()
	await _press(&"talk")
	for length in range(2, 9):
		check(await _until("yours"), "Pip gets his go at %d notes" % length)
		check((_duet.get("_tune") as Array).size() == length, "the tune has %d notes" % length)
		for n in length:
			await _press(_action(true))
	check(await _until("won"), "eight notes win the duet")
	check(GameState.get_flag("frog_duet_done"), "the win is flagged")
	check(GameState.get_flag("frog_duet_best") == 8, "the best is kept")
	await _press(&"talk")
	check(await _until("yours") and (_duet.get("_tune") as Array).size() == 9, "the encore carries the tune on")
	await _close()


func test_easy_mode_is_shorter() -> void:
	GameSettings.ensure()
	var was: bool = GameSettings.easy_minigames
	GameSettings.easy_minigames = true
	await _open()
	await _press(&"talk")
	check(_duet.get("_patience") == 5, "easy mode forgives five slips")
	for length in range(2, 7):
		check(await _until("yours"), "Pip gets his go at %d notes" % length)
		for n in length:
			await _press(_action(true))
	check(await _until("won"), "six notes win it in easy mode")
	GameSettings.easy_minigames = was
	await _close()


func test_lose_then_retry() -> void:
	await _open()
	await _press(&"talk")
	for slip in 4:
		check(await _until("yours"), "Pip gets his go before slip %d" % (slip + 1))
		await _press(_action(false))
	check(await _until("over"), "the fourth slip ends the duet")
	await _press(&"talk")
	check(await _until("yours"), "talk starts again")
	check(_duet.get("_patience") == 3 and (_duet.get("_tune") as Array).size() == 2, "a retry starts afresh")
	await _press(&"talk")
	check(_duet.get("_state") == "croaking", "talk asks for the tune again")
	check(await _until("yours") and _duet.get("_patience") == 3, "and that costs nothing")
	await _close()


func test_held_stick_is_one_answer() -> void:
	await _open()
	await _press(&"talk")
	check(await _until("yours"), "Pip gets his go")
	_duet.set("_tune", [0, 0, 0] as Array[int])
	Input.action_press(&"move_left", 0.9)
	await frames(6)
	Input.action_press(&"move_left", 0.7)
	await frames(6)
	check(_duet.get("_played") == 1, "a stick held over is one fart, got %d" % _duet.get("_played"))
	Input.action_release(&"move_left")
	await frames(3)
	Input.action_press(&"move_left", 0.9)
	await frames(3)
	check(_duet.get("_played") == 2, "a second push is a second")
	await _close()
