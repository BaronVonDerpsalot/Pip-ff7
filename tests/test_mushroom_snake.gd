extends SmokeTest
## The mushroom snake (THE-258) from the first card to the last: a bot eats its way to the win and into the encore,
## a crash can be retried, a turn at the wall saves him, a stick held over is one turn, and a full board ends well.

const SCENE := "res://scenes/minigames/mushroom_snake.tscn"

var _snake: Node


func _open(intro := 0.0) -> void:
	_snake = (load(SCENE) as PackedScene).instantiate()
	_snake.set("intro_time", intro)
	add_child(_snake)
	await frames(3)


func _close() -> void:
	Engine.time_scale = 1.0
	Input.action_release(&"move_left")
	Input.action_release(&"move_up")
	GameState.clear_flag("mushroom_snake_best")
	GameState.clear_flag("mushroom_snake_done")
	_snake.queue_free()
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
	while _snake.get("_state") != state and Time.get_ticks_msec() < end:
		await frames(1)
	return _snake.get("_state") == state


## Puts the ice cream on the cell in front of Pip and takes the step.
func _feed() -> void:
	var cells: Array[Vector2i] = _snake.get("_cells")
	var grid: Vector2i = _snake.get("grid")
	# Sweep the board in rows, right then left, which never meets the tail at these lengths.
	var dir: Vector2i = _snake.get("_dir")
	var next := cells[0] + dir
	if next.x < 0 or next.x >= grid.x:
		dir = Vector2i(0, 1)
		next = cells[0] + dir
	elif dir.y != 0:
		dir = Vector2i(1 if cells[0].x == 0 else -1, 0)
		next = cells[0] + dir
	_snake.set("_dir", dir)
	_snake.set("_treat", next)
	_snake.call("_step")


func test_win_then_encore_then_crash() -> void:
	await _open()
	check(_snake.get("_state") == "idle", "it opens on the first card")
	await frames(20)
	check(_snake.get("_score") == 0 and _snake.get("_state") == "idle", "nothing moves before he starts")
	await _press(&"talk")
	check(_snake.get("_state") == "playing", "talk starts it")
	_snake.set_process(false)
	for i in 15:
		_feed()
	check(_snake.get("_state") == "won", "fifteen ice creams win")
	check(GameState.get_flag("mushroom_snake_done"), "the win is flagged")
	check(GameState.get_flag("mushroom_snake_best") == 15, "the best is kept")
	check((_snake.get("_cells") as Array).size() == 19, "he grew by fifteen")
	_snake.set_process(true)
	await _press(&"talk")
	check(_snake.get("_state") == "playing" and _snake.get("_score") == 15, "the encore carries on")
	Engine.time_scale = 6.0
	check(await _until("over"), "left alone, he crashes")
	await _press(&"talk")
	check(_snake.get("_state") == "playing" and _snake.get("_score") == 0, "talk tries again from the start")
	check((_snake.get("_cells") as Array).size() == 4, "at his first length")
	await _close()


func test_turn_at_the_wall_saves_him() -> void:
	await _open()
	await _press(&"talk")
	_snake.set("_treat", Vector2i(0, 0))
	var end := Time.get_ticks_msec() + 15000
	while not _snake.get("_teetering") and Time.get_ticks_msec() < end:
		await frames(1)
	check(_snake.get("_teetering") and _snake.get("_state") == "playing", "he teeters at the wall")
	await _press(&"move_up")
	check(_snake.get("_state") == "playing" and _snake.get("_dir") == Vector2i(0, -1), "a turn in time saves him")
	await _close()


func test_stick_push_is_one_turn() -> void:
	await _open()
	await _press(&"talk")
	_snake.set("_wait_left", 1000.0)
	Input.action_press(&"move_up", 0.9)
	await frames(4)
	Input.action_press(&"move_up", 0.7)
	await frames(4)
	check(_snake.get("_queued") == [Vector2i(0, -1)], "a stick held over is one turn, got %s" % [_snake.get("_queued")])
	Input.action_release(&"move_up")
	Input.action_press(&"move_left", 0.9)
	await frames(4)
	check(_snake.get("_queued") == [Vector2i(0, -1), Vector2i(-1, 0)], "rolling it round is a second")
	await _close()


func test_intro_can_be_skipped() -> void:
	await _open(3.0)
	check(_snake.get("_state") == "intro", "the intro plays")
	await _press(&"talk")
	check(_snake.get("_state") == "idle", "talk skips it to the card")
	await _close()


func test_full_board_ends_and_restarts() -> void:
	await _open()
	await _press(&"talk")
	_snake.set_process(false)
	var grid: Vector2i = _snake.get("grid")
	var cells: Array[Vector2i] = []
	for y in grid.y:
		for x in grid.x:
			cells.append(Vector2i(x if y % 2 == 0 else grid.x - 1 - x, y))
	cells.reverse()  # the head next to the last free cell
	var last: Vector2i = cells.pop_front()
	_snake.set("_cells", cells)
	_snake.set("_prev", cells.duplicate())
	_snake.set("_queued", [] as Array[Vector2i])
	_snake.set("_dir", last - cells[0])
	_snake.set("_treat", last)
	_snake.set("_encore", true)
	_snake.set("_score", 100)
	_snake.call("_step")
	check(_snake.get("_state") == "won", "a full board is a win")
	_snake.set_process(true)
	await _press(&"talk")
	check(_snake.get("_state") == "playing" and _snake.get("_score") == 0, "and talk starts afresh")
	await _close()
