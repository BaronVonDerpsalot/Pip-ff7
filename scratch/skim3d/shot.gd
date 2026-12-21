extends Node
## Throwaway probe (THE-231): runs the arena, glides, throws once with sweet values, saves two screenshots.
var arena: MinigameArena
func _ready() -> void:
	arena = (load("res://scenes/minigames/stone_skimming.tscn") as PackedScene).instantiate()
	add_child(arena)
	_run.call_deferred()
func _snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/skim_%s.png" % n)
func _press() -> void:
	var e := InputEventAction.new(); e.action = "talk"; e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	e = InputEventAction.new(); e.action = "talk"; e.pressed = false
	Input.parse_input_event(e)
func _run() -> void:
	while not arena.glided():
		await get_tree().process_frame
	for i in 5: await get_tree().process_frame
	await _snap("a_meter")
	var g := arena.game as StoneSkimming3D
	g.set("_power", 0.9); g.set("_angle", 20.0)
	g.call("_throw")
	await get_tree().create_timer(1.3).timeout
	await _snap("b_flight")
	await get_tree().create_timer(1.5).timeout
	await _snap("c_done")
	print("SKIPS ", (g.get("_stone") as StoneSkimming3D.Stone).skips)
	get_tree().quit()
