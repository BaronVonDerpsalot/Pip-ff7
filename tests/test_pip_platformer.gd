extends SmokeTest
## Pip's platformer (THE-261) from the level list to the win: the press that starts a level isn't a jump, a tumble goes
## back to the checkpoint with the coins kept, a level can be left and carried on, and every level is fit to play
## (tools/platformer/check_levels.py proves they can be finished).

const SCENE := "res://scenes/minigames/pip_platformer.tscn"
const LEVELS := "res://data/platformer/levels/"
const FLAGS: Array[String] = ["platformer_best_pip-level-01", "pip_platformer_done",
		"platformer_secret_pip-level-01", "platformer_secret_attnw1-07-brazil-to-mexico"]

var _game: Node


func _open() -> void:
	_game = (load(SCENE) as PackedScene).instantiate()
	add_child(_game)
	await frames(3)


func _close() -> void:
	Input.action_release(&"move_down")
	for flag in FLAGS:
		GameState.clear_flag(flag)
	_game.queue_free()
	await frames(2)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().physics_frame


func _state() -> String:
	return ["picking", "playing", "dead", "won", "leaving"][_game.get("state")]


func _until(state: String) -> bool:
	var end := Time.get_ticks_msec() + 10000
	while _state() != state and Time.get_ticks_msec() < end:
		await frames(1)
	return _state() == state


func test_list_tumble_and_win() -> void:
	await _open()
	check(_state() == "playing" and str(_game.get("level_path")).ends_with("level_01.json"), "the first time, it opens on the beetle's own course")
	await _press(&"talk")
	check(_game.get("pos").y > 2.1, "the next one is")
	_game.set("pos", Vector2(32.5, -3.9))
	check(await _until("dead"), "a pit is a tumble")
	check(await _until("playing"), "and he's back by himself")
	check(_game.get("pos").x < 20.0, "at the start, before any checkpoint")
	_game.set("pos", Vector2(93.6, 2.0))  # the checkpoint, beside a coin
	await frames(4)
	var coins: int = _game.get("coins")
	check(coins > 0, "he took the coin")
	_game.call("_die", "spikes")
	check(await _until("playing"), "a second go")
	check(absf(_game.get("pos").x - 93.5) < 0.1, "from the checkpoint")
	check(_game.get("coins") >= coins, "with his coins")
	_game.set("pos", Vector2(114.5, 2.0))
	check(await _until("won"), "the flag wins")
	check(int(GameState.get_flag(FLAGS[0], 0)) > 0 and GameState.get_flag(FLAGS[1]), "the best time is kept")
	_game.set("_state_time", 1.0)
	await _press(&"talk")
	check(_state() == "playing" and not str(_game.get("level_path")).ends_with("level_01.json"), "talk goes on to the next level")
	_game.queue_free()
	await frames(2)
	_game = (load("res://scenes/minigames/pip_platformer.tscn") as PackedScene).instantiate()
	add_child(_game)
	await frames(4)
	check(_state() == "picking", "after a win it opens on the level list")
	await _press(&"talk")
	check(_state() == "playing", "talk starts the level")
	check(_game.get("pos").y < 2.1, "and that press isn't a jump")
	await _close()


func test_leave_and_carry_on() -> void:
	await _open()
	_game.set("pos", Vector2(35.0, 2.0))
	await _press(&"ui_cancel")
	check(_state() == "picking", "a tap opens the list")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("pos").x > 34.0, "talk carries on where he was")
	_game.call("_die", "fall")
	await _press(&"ui_cancel")
	check(_state() == "picking", "the list opens in a tumble too")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("pos").x < 20.0, "and he comes back at the checkpoint")
	await _press(&"ui_cancel")
	Input.action_press(&"move_down", 0.9)
	await frames(6)
	check(_game.get("_picker_index") == 1, "a held stick is one step")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("time_played") < 1.0, "another level starts fresh")
	await _close()


func test_hidden_ice_creams() -> void:
	await _open()
	check(_game.get("_left_edge") == 16.0, "the room on the left is out of sight")
	_game.set("pos", Vector2(3.0, 4.0))
	await frames(30)
	check(GameState.get_flag(FLAGS[2]) and _game.get("_secret") == null, "going left finds the ice cream")
	check(_game.get("_left_edge") < 16.0, "and the view follows")
	_game.call("play_level", LEVELS + "attnw1-07-brazil-to-mexico.json")
	_game.set("pos", Vector2(83.0, 9.0))
	await frames(10)
	check(_game.get("_wall_open") and _state() == "playing", "the false wall lets him in")
	_game.set("pos", Vector2(84.4, 9.0))
	await frames(10)
	check(GameState.get_flag(FLAGS[3]), "to the ice cream behind it")
	await _close()


func test_levels_are_fit_to_play() -> void:
	for file in DirAccess.get_files_at(LEVELS):
		var level := PlatformerLevel.load_file(LEVELS + file)
		check(level.cells(PlatformerLevel.START).size() == 1, "%s has one start" % file)
		check(level.cells(PlatformerLevel.GOAL).size() >= 1, "%s has a flag" % file)
		check(level.secret.x >= 0 and level.at(level.secret.x, level.secret.y) in [".", "h"], "%s hides an ice cream" % file)
		check((level.left_room > 0) != (not level.cells(PlatformerLevel.FALSE_WALL).is_empty()), "%s hides it one way" % file)
		check(not level.checkpoints.is_empty(), "%s has checkpoints" % file)
		for cell in level.checkpoints:
			check(level.is_solid(cell.x, cell.y - 1) and level.at(cell.x, cell.y) in [".", "c"]
					and not level.is_solid(cell.x, cell.y + 1), "%s: a checkpoint at %s he can stand on" % [file, cell])
