extends SmokeTest
## Mushroom stacking (THE-16): the rules on their own (StackBoard), then the game from the first card to the last.

const SCENE := "res://scenes/rhythm/mushroom_stack.tscn"

var _game: Node


func _board(first: int) -> StackBoard:
	var b := StackBoard.new()
	b.rng.seed = 7
	b.bring_next()
	b._bring(first)
	return b


## Fills the bottom `rows` rows but for one column.
func _fill(b: StackBoard, rows: int, gap: int) -> void:
	for r in range(StackBoard.DEEP - rows, StackBoard.DEEP):
		for x in StackBoard.COLS:
			if x != gap:
				b.grid[r][x] = 1


func test_the_shapes_are_the_seven_of_four() -> void:
	check(StackBoard.SHAPES.size() == 7, "seven shapes")
	for i in 7:
		check((StackBoard.SHAPES[i] as Array).size() == 4, "%s has four cells" % StackBoard.NAMES[i])
	var b := StackBoard.new()
	for bag in 5:
		var seen := {}
		for i in 7:
			seen[b._draw()] = true
		check(seen.size() == 7, "every seven has one of each")


func test_turning_comes_back_round() -> void:
	for kind in 7:
		var b := _board(kind)
		b.at = Vector2i(3, 10)
		var was := b.cells.duplicate()
		var where := b.at
		for i in 4:
			check(b.turn(true), "%s turns in the open" % StackBoard.NAMES[kind])
		was.sort()
		var now := b.cells.duplicate()
		now.sort()
		check(now == was and b.at == where, "four turns put %s back" % StackBoard.NAMES[kind])


func test_turning_shuffles_off_the_wall() -> void:
	var b := _board(StackBoard.I)
	b.at = Vector2i(3, 10)
	b.turn(true)
	while b.shift(1):
		pass
	check(b.turn(true), "the long one turns flat against the right wall")
	b = _board(StackBoard.T)
	b.at = Vector2i(3, 10)
	b.turn(true)
	while b.shift(-1):
		pass
	check(b.turn(true), "the toadstool turns against the left wall")
	for c in b.cells:
		check(c.x + b.at.x >= 0, "and stays in the basket")


func test_keeping_one_is_once_a_piece() -> void:
	var b := _board(StackBoard.T)
	var next: int = b.queue[0]
	check(b.keep() and b.kept == StackBoard.T and b.kind == next, "the first kept brings the next one in")
	check(not b.keep(), "not twice for one piece")
	b.drop()
	b.bring_next()
	check(b.keep() and b.kind == StackBoard.T, "the next piece may be swapped for it")


func test_a_landed_piece_may_still_be_moved() -> void:
	var b := _board(StackBoard.O)
	b.at = b.landing()
	check(b.tick(b.lock_delay * 0.9, false).is_empty(), "it doesn't settle at once")
	check(b.shift(1), "it slides along")
	check(b.tick(b.lock_delay * 0.9, false).is_empty(), "which gives it a little longer")
	check(not b.tick(b.lock_delay * 0.2, false).is_empty(), "then it settles")
	b.bring_next()
	b._bring(StackBoard.O)
	b.at = Vector2i(0, 0)
	b.at = b.landing()
	var ticks := 0
	while b.tick(b.lock_delay * 0.5, false).is_empty() and ticks < 100:
		b.shift(1 if ticks % 2 == 0 else -1)
		ticks += 1
	check(ticks >= StackBoard.FIDGETS and ticks < 100, "but not for ever, got %d" % ticks)


func test_rows_go_and_score() -> void:
	var b := _board(StackBoard.I)
	_fill(b, 5, 9)
	b.turn(true)
	while b.shift(1):
		pass
	var out := b.drop()
	check((out["rows"] as Array).size() == 4 and out["points"] == 800, "four at once: %s" % out)
	b.clear_rows()
	check(b.lines == 4 and b.height() == 1, "one row is left, got %d" % b.height())
	_fill(b, 5, 9)
	b._bring(StackBoard.I)
	b.turn(true)
	while b.shift(1):
		pass
	out = b.drop()
	check(out["streak"] and out["combo"] == 1 and out["points"] == 1250, "a second four in a row is worth more: %s" % out)
	check(out["level_up"] and b.level == 2, "eight rows is the next level")


func test_a_full_basket_ends_it() -> void:
	var b := _board(StackBoard.O)
	for i in 30:
		if b.over:
			break
		b._bring(StackBoard.O)
		if not b.over:
			b.drop()
	check(b.over, "blocks in one place fill the basket")


# --- The game itself ---------------------------------------------------------------------------------------------

func _open() -> void:
	_game = (load(SCENE) as PackedScene).instantiate()
	add_child(_game)
	await frames(3)


func _close() -> void:
	GameState.clear_flag("mushroom_stack_best")
	GameState.clear_flag("mushroom_stack_done")
	_game.queue_free()
	await frames(2)


func _press(event: InputEvent) -> void:
	for down: bool in [true, false]:
		var e := event.duplicate() as InputEvent
		e.set("pressed", down)
		Input.parse_input_event(e)
		await frames(2)


func _key(code: Key) -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	return e


func _pad(button: JoyButton) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func _until(state: String) -> bool:
	var end := Time.get_ticks_msec() + 8000
	while _game.get("_state") != state and Time.get_ticks_msec() < end:
		await frames(1)
	return _game.get("_state") == state


func _hand(kind: int) -> void:
	var b: StackBoard = _game.get("board")
	b._bring(kind)
	b.may_keep = true
	_game.call("_new_in_hand")


func test_keys_and_pad() -> void:
	await _open()
	check(_game.get("_state") == "idle", "it opens on the card")
	_game.set("_card_wait", 0.0)
	await _press(_key(KEY_SPACE))
	check(_game.get("_state") == "playing", "Space starts it")
	var b: StackBoard = _game.get("board")
	_hand(StackBoard.T)
	await _press(_key(KEY_LEFT))
	check(b.at.x == 2, "left moves it one, got %d" % b.at.x)
	await _press(_key(KEY_UP))
	check(b.pose == 1, "Up turns it")
	await _press(_key(KEY_Q))
	check(b.pose == 0, "Q turns it back")
	await _press(_key(KEY_C))
	check(b.kept == StackBoard.T, "C keeps it for later")
	var held := b.kind
	await _press(_key(KEY_SPACE))
	check(b.may_keep and b.height() > 0, "Space drops it (%d)" % held)
	_hand(StackBoard.L)
	await _press(_pad(JOY_BUTTON_DPAD_RIGHT))
	check(b.at.x == 4, "D-pad right moves it one, got %d" % b.at.x)
	await _press(_pad(JOY_BUTTON_A))
	check(b.pose == 1, "A turns it")
	await _press(_pad(JOY_BUTTON_X))
	check(b.pose == 0, "X turns it back")
	await _press(_pad(JOY_BUTTON_LEFT_SHOULDER))
	check(b.kept == StackBoard.L, "a bumper keeps it")
	_hand(StackBoard.J)
	await _press(_pad(JOY_BUTTON_Y))
	check(b.kept == StackBoard.J, "Y keeps it")
	var high := b.height()
	await _press(_pad(JOY_BUTTON_DPAD_UP))
	check(b.height() > high, "D-pad up drops it")
	await _close()


func test_eating_winning_and_losing() -> void:
	await _open()
	_game.call("_start")
	var b: StackBoard = _game.get("board")
	b.lines = 31
	_fill(b, 2, 9)
	_hand(StackBoard.I)
	b.turn(true)
	while b.shift(1):
		pass
	_game.call("_drop")
	check(_game.get("_state") == "clearing", "the rows are eaten")
	check(await _until("won"), "thirty-two rows fill him up")
	check(GameState.get_flag("mushroom_stack_done"), "the win is flagged")
	check(int(GameState.get_flag("mushroom_stack_best", 0)) == b.score and b.score > 0, "the best is kept")
	var things: Array = _game.get("_things")
	for r in StackBoard.DEEP:
		for x in StackBoard.COLS:
			if b.grid[r][x] < 0:
				check(things[r][x] == null, "nothing is drawn where nothing is (%d, %d)" % [x, r])
	_game.set("_card_wait", 0.0)
	await _press(_key(KEY_SPACE))
	check(_game.get("_state") == "playing" and _game.get("_encore"), "he may carry on")
	for i in 30:
		if _game.get("_state") == "over":
			break
		_hand(StackBoard.O)
		_game.call("_drop")
	check(_game.get("_state") == "over", "until the basket is full")
	_game.set("_card_wait", 0.0)
	await _press(_key(KEY_SPACE))
	check(_game.get("_state") == "playing" and b.score == 0 and b.lines == 0, "and he may start again")
	await _close()


## Rows bring up the fuller music, and quiet lets it sink.
func test_music_follows_the_rows() -> void:
	await _open()
	_game.call("_start")
	var before: float = _game.get("_heat")
	var b: StackBoard = _game.get("board")
	_fill(b, 4, 9)
	_hand(StackBoard.I)
	b.turn(true)
	while b.shift(1):
		pass
	_game.call("_drop")
	check(_game.get("_heat") > before + 1.0, "four rows bring it up")
	var hot: float = _game.get("_heat")
	_game.call("_step_music", 2.0)
	check(_game.get("_heat") < hot, "and it sinks back")
	await _close()
