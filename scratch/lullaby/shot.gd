extends Node
## Pictures of the lullaby tiptoe's states, half size:
##   godot --path . res://scratch/lullaby/shot.tscn -- --out=<dir>

var _game: Node
var _out := "user://"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_game = (load("res://scenes/rhythm/lullaby.tscn") as PackedScene).instantiate()
	add_child(_game)
	_game.set_process(false)
	_to(0.0)
	await _shot("1_card")
	_game.call("_begin")
	var n: int = _game.get("_origin")
	_to(n - 1.5)
	await _shot("2_ready")
	while _game.get("_steps") < 17:
		_step(n)
		n += 1
	while _game.call("_kind", n) != "z":
		n += 1
	_to(n + 0.05)
	_game.call("_tap")
	_to(n + 0.2)
	await _shot("3_slip")
	for k in 2:
		_to(n + 1.4 + k)
		_game.call("_tap")
	_to(n + 2.6)
	await _shot("4_roar")
	n += 8
	while _game.get("_state") == "playing":
		_step(n)
		n += 1
	_to(n + 1.0)
	await _shot("5_won")
	_game.call("_begin")
	_to(_game.get("_origin") + 121.0)
	await _shot("6_over")
	get_tree().quit()


func _step(n: int) -> void:
	_to(n)
	if _game.call("_kind", n) == "s":
		_game.call("_tap")


func _to(b: float) -> void:
	_game.set("_set_beat", b)
	_game.call("_process", 0.3)


func _shot(title: String) -> void:
	for k in 12:
		_game.call("_process", 0.01)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	shot.resize(960, 540)
	shot.save_png(_out.path_join(title + ".png"))
