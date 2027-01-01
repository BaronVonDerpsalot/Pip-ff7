extends SmokeTest
## Pipdoku the phone app: Pip's suggestions are always the answer, a wrong symbol is red even where it fits, and the
## game's stick isn't there.

const SCENE := "res://scenes/pipdoku/pipdoku_app.tscn"

var _game: Node


func _open() -> void:
	_game = (load(SCENE) as PackedScene).instantiate()
	add_child(_game)
	_game.call("_start", 2)   # Toad: the fewest givens, so the most places a wrong symbol fits
	await frames(2)
	while _game.get("_state") == "making":
		await frames(1)


func _shut() -> void:
	_game.queue_free()
	for flag: String in ["symbol_sudoku_kept", "symbol_sudoku_solved_0", "symbol_sudoku_solved_1", "symbol_sudoku_solved_2"]:
		GameState.clear_flag(flag)
	DirAccess.remove_absolute("user://pipdoku.cfg")
	await frames(2)


func test_every_suggestion_is_right() -> void:
	await _open()
	var solution: Array = _game.get("_solution")
	var right := true
	var asked := 0
	while (_game.get("_board") as Array).has(0) and asked < 81:
		_game.call("_pip_hint")
		asked += 1
		var at: int = _game.get("_hint_cell")
		right = right and at >= 0 and _game.get("_hint_symbol") == solution[at]
		if not right:
			break
		_game.call("_place", solution[at])
	check(right, "every suggestion is the answer")
	check(_game.get("_state") == "won", "doing only what Pip says solves a Toad")
	await _shut()


func test_wrong_but_fits_is_flagged() -> void:
	await _open()
	var board: Array = _game.get("_board")
	var solution: Array = _game.get("_solution")
	var at := -1
	var wrong := 0
	for i in 81:
		for d in range(1, 10):
			if at < 0 and board[i] == 0 and d != solution[i] and _game.call("_allowed", board, i, d):
				at = i
				wrong = d
	check(at >= 0, "there is a wrong symbol that fits")
	_game.set("_cursor", Vector2i(at % 9, at / 9))
	_game.call("_place", wrong)
	check((_game.call("_clashes") as Dictionary).keys() == [at], "it's red, and nothing else is")
	check(not (_game.get("_bubble") as Label).text.begins_with("I scratched"), "Pip says so")
	_game.call("_pip_hint")
	check(_game.get("_hint_cell") == at and _game.get("_hint_symbol") == 0, "asked, Pip points at it first")
	_game.call("_place", solution[at])
	check((_game.call("_clashes") as Dictionary).is_empty(), "the right one clears it")
	check(get_tree().root.find_children("*", "TouchControls", true, false).is_empty(), "no stick")
	await _shut()


func test_the_old_count_comes_over_once() -> void:
	# Two Tadpoles solved in Pipdoku 2 before the count came over
	var file := ConfigFile.new()
	file.set_value("flags", "symbol_sudoku_solved_0", 2)
	file.save("user://pipdoku.cfg")
	var brought: int = _game_script().get_script_constant_map()["BROUGHT_OVER"][0]
	for start in 2:
		_game = (load(SCENE) as PackedScene).instantiate()
		add_child(_game)
		await frames(2)
		check(_game.call("_solved", 0) == 2 + brought, "start %d: hers and the old ones" % (start + 1))
		_game.queue_free()
		await frames(2)
		GameState.clear_flag("symbol_sudoku_solved_0")
	DirAccess.remove_absolute("user://pipdoku.cfg")


func _game_script() -> Script:
	return load("res://scripts/pipdoku/pipdoku_app.gd")
