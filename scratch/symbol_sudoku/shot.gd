extends Node
## Pictures of the symbol sudoku's states, and how long puzzles take to make:
##   godot --path . res://scratch/symbol_sudoku/shot.tscn -- --out=<dir>

var _game: Node
var _out := "user://"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_game = (load("res://scenes/minigames/symbol_sudoku.tscn") as PackedScene).instantiate()
	_game.set("puzzle_seed", 11)
	add_child(_game)
	for level in 3:
		var times: Array[int] = []
		for k in 8:
			var from := Time.get_ticks_msec()
			_game.call("_make_puzzle", level)
			times.append(Time.get_ticks_msec() - from)
		print("level %d: ms %s, last one %s" % [level, times, _game.call("_grade", (_game.get("_made") as Dictionary).puzzle)])
	await _shot("1_choice")
	_game.call("_start", 1)
	while _game.get("_state") == "making":
		await get_tree().process_frame
	await _shot("2_start")
	_game.call("_pip_hint")
	await _shot("3_guess")
	var at := (_game.get("_board") as Array).find(0)
	_game.set("_cursor", Vector2i(at % 9, at / 9))
	_game.call("_talk")
	await _shot("4_picker")
	var row_has := (_game.get("_board") as Array).slice(0, 9).filter(func(v: int) -> bool: return v > 0)
	_game.call("_place", row_has[0])
	await _shot("5_clash")
	_game.call("_pip_hint")
	_game.call("_pip_hint")
	await _shot("6_peek")
	_game.call("_back")
	await _shot("7_carry_on")
	_game.call("_talk")
	var solution: Array = _game.get("_solution")
	for i in 81:
		if (_game.get("_board") as Array)[i] != solution[i]:
			_game.set("_cursor", Vector2i(i % 9, i / 9))
			_game.call("_place", solution[i])
	_game.set("_won_for", 2.0)
	await _shot("8_won")
	get_tree().quit()


func _shot(title: String) -> void:
	for k in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(title + ".png"))
