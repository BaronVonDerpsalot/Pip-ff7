extends SmokeTest
## Pip's platformer (THE-261) from the level list to the win: the press that starts a level isn't a jump, a tumble goes
## back to the checkpoint with the coins kept, a level can be left and carried on, and every level is fit to play
## (tools/platformer/check_levels.py proves they can be finished).

const SCENE := "res://scenes/minigames/pip_platformer.tscn"
const LEVELS := "res://data/platformer/levels/"
const FLAGS: Array[String] = ["platformer_best_pip-level-01", "pip_platformer_done"]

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
	check(_state() == "picking", "it opens on the level list")
	await _press(&"talk")
	check(_state() == "playing", "talk starts the level")
	check(_game.get("pos").y < 2.1, "and that press isn't a jump")
	await _press(&"talk")
	check(_game.get("pos").y > 2.1, "the next one is")
	_game.set("pos", Vector2(16.5, -3.9))
	check(await _until("dead"), "a pit is a tumble")
	check(await _until("playing"), "and he's back by himself")
	check(_game.get("pos").x < 4.0, "at the start, before any checkpoint")
	_game.set("pos", Vector2(77.6, 2.0))  # the checkpoint, beside a coin
	await frames(4)
	var coins: int = _game.get("coins")
	check(coins > 0, "he took the coin")
	_game.call("_die", "spikes")
	check(await _until("playing"), "a second go")
	check(absf(_game.get("pos").x - 77.5) < 0.1, "from the checkpoint")
	check(_game.get("coins") >= coins, "with his coins")
	_game.set("pos", Vector2(98.5, 2.0))
	check(await _until("won"), "the flag wins")
	check(int(GameState.get_flag(FLAGS[0], 0)) > 0 and GameState.get_flag(FLAGS[1]), "the best time is kept")
	_game.set("_state_time", 1.0)
	await _press(&"talk")
	check(_state() == "playing" and not str(_game.get("level_path")).ends_with("level_01.json"), "talk goes on to the next level")
	await _close()


func test_leave_and_carry_on() -> void:
	await _open()
	await _press(&"talk")
	_game.set("pos", Vector2(20.0, 2.0))
	await _press(&"ui_cancel")
	check(_state() == "picking", "a tap opens the list")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("pos").x > 19.0, "talk carries on where he was")
	_game.call("_die", "fall")
	await _press(&"ui_cancel")
	check(_state() == "picking", "the list opens in a tumble too")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("pos").x < 4.0, "and he comes back at the checkpoint")
	await _press(&"ui_cancel")
	Input.action_press(&"move_down", 0.9)
	await frames(6)
	check(_game.get("_picker_index") == 1, "a held stick is one step")
	await _press(&"talk")
	check(_state() == "playing" and _game.get("time_played") < 1.0, "another level starts fresh")
	await _close()


func test_levels_are_fit_to_play() -> void:
	for file in DirAccess.get_files_at(LEVELS):
		var level := PlatformerLevel.load_file(LEVELS + file)
		check(level.cells(PlatformerLevel.START).size() == 1, "%s has one start" % file)
		check(level.cells(PlatformerLevel.GOAL).size() >= 1, "%s has a flag" % file)
		check(not level.checkpoints.is_empty(), "%s has checkpoints" % file)
		for cell in level.checkpoints:
			check(level.is_solid(cell.x, cell.y - 1) and level.at(cell.x, cell.y) in [".", "c"]
					and not level.is_solid(cell.x, cell.y + 1), "%s: a checkpoint at %s he can stand on" % [file, cell])
