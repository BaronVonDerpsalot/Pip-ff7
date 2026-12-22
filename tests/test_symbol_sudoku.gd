extends SmokeTest
## Symbol sudoku from the rock's choice to the last symbol: every level's puzzle matches its own answers and needs
## its own moves, a puzzle left halfway is there next time, and Pip's third hint is always the truth.

const SCENE := "res://scenes/minigames/symbol_sudoku.tscn"
const KEPT := "symbol_sudoku_kept"

var _game: Node


func _open(level := -1) -> void:
	_game = (load(SCENE) as PackedScene).instantiate()
	_game.set("difficulty", level)
	_game.set("puzzle_seed", 5)
	add_child(_game)
	await _made()


func _made() -> void:
	await frames(2)
	while _game.get("_state") == "making":
		await frames(1)


func _shut() -> void:
	_game.queue_free()
	await frames(2)


func _forget() -> void:
	for flag: String in [KEPT, "symbol_sudoku_done", "symbol_sudoku_solved_0", "symbol_sudoku_solved_1", "symbol_sudoku_solved_2"]:
		GameState.clear_flag(flag)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


## Fills cells with the right symbol through the game's own placing until `leave` are empty.
func _fill(leave: int) -> void:
	var board: Array = _game.get("_board")
	var solution: Array = _game.get("_solution")
	for i in 81:
		if board.count(0) <= leave:
			return
		if board[i] == 0:
			_game.set("_cursor", Vector2i(i % 9, i / 9))
			_game.call("_place", solution[i])


func test_puzzles_match_their_answers() -> void:
	_forget()
	await _open()
	for level in 3:
		for k in 4:
			_game.call("_make_puzzle", level)
			var made: Dictionary = _game.get("_made")
			var fits := true
			for i in 81:
				fits = fits and (made.puzzle[i] == 0 or made.puzzle[i] == made.solution[i])
			check(fits, "level %d: the symbols given are in the answers" % level)
			check(_game.call("_count_solutions", made.puzzle.duplicate(), 2) == 1, "level %d: one solution" % level)
			if level < 2:
				check(_game.call("_logic_solve", made.puzzle.duplicate(), level + 1) == 81, "level %d: its own moves finish it" % level)
	await _shut()


func test_play_leave_carry_on_and_win() -> void:
	_forget()
	await _open()
	check(_game.get("_state") == "choose", "it opens on the choice")
	await _press(&"move_down")
	check(_game.get("_row") == 1, "down picks the next level")
	await _press(&"move_up")
	await _press(&"talk")
	await _made()
	check(_game.get("_state") == "playing", "talk starts it")
	_fill(3)
	var board: Array = (_game.get("_board") as Array).duplicate()
	await _shut()
	await _open()
	check(_game.get("_row") == 0 and (_game.call("_rows") as Array)[0] == -1, "the rock offers to carry on")
	await _press(&"talk")
	check(_game.get("_board") == board, "with every symbol where it was")
	_fill(0)
	check(_game.get("_state") == "won", "the last symbol wins")
	check(GameState.get_flag("symbol_sudoku_solved_0", 0) == 1 and not GameState.get_flag(KEPT, false), "counted, and nothing left to carry on")
	await _press(&"talk")
	check(_game.get("_state") == "won", "a press too many doesn't skip the win")
	_game.set("_won_for", 5.0)
	await _press(&"talk")
	check(_game.get("_state") == "choose", "talk offers another")
	await _shut()
	_forget()


func test_picker_and_back_keep_the_puzzle() -> void:
	_forget()
	await _open(1)
	var board: Array = _game.get("_board")
	var at := board.find(0)
	_game.set("_cursor", Vector2i(at % 9, at / 9))
	await _press(&"talk")
	check(_game.get("_state") == "picking", "talk opens the picker")
	await _press(&"ui_cancel")
	check(_game.get("_state") == "playing", "back closes only the picker")
	await _press(&"ui_cancel")
	check(_game.get("_state") == "choose", "back again goes to the choice")
	await _press(&"talk")
	check(_game.get("_state") == "playing" and _game.get("_level") == 1, "and talk carries straight on")
	var given := (_game.get("_board") as Array).find_custom(func(v: int) -> bool: return v > 0)
	_game.set("_cursor", Vector2i(given % 9, given / 9))
	await _press(&"talk")
	check(_game.get("_state") == "playing", "a symbol that was there from the start can't be changed")
	await _shut()
	_forget()


func test_pip_cracks_on_the_third_ask() -> void:
	_forget()
	await _open(2)
	var solution: Array = _game.get("_solution")
	for round_ in 4:
		for k in 3:
			await _press(&"fart")
		var cell: int = _game.get("_hint_cell")
		check(_game.get("_hint_true") and _game.get("_hint_symbol") == solution[cell], "the third hint is right")
	var at := (_game.get("_board") as Array).find(0)
	_game.set("_cursor", Vector2i(at % 9, at / 9))
	_game.call("_place", solution[at] % 9 + 1)
	for k in 3:
		await _press(&"fart")
	check(_game.get("_hint_cell") == at and _game.get("_hint_symbol") == 0, "a wrong symbol is what he points out first")
	await _shut()
	_forget()


func test_damaged_kept_puzzle_is_ignored() -> void:
	_forget()
	for junk: Variant in ["", "0|12|3", true, "9|%s|%s|%s" % ["1".repeat(81), "0".repeat(81), "0".repeat(81)],
			"0|%s|%s|%s" % ["1".repeat(81), "0".repeat(81), "0".repeat(81)]]:
		GameState.set_flag(KEPT, junk)
		await _open()
		check((_game.call("_rows") as Array).size() == 3, "no carry on for %s" % str(junk).left(12))
		await _shut()
	_forget()
