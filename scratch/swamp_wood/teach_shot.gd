extends Node
## Pictures of Firefly's two lessons, played as the player gets them: real talks, real buttons.
##   xvfb-run -a godot --path . res://scratch/swamp_wood/teach_shot.tscn -- --pics=<dir> --only=shy|heavy

var wild: Node3D
var wood: SwampWood
var _dir := "/tmp"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			_dir = a.trim_prefix("--pics=")
	GameState.reset()
	SaveGame.autosave_enabled = false
	wild = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(wild)
	while not wild.has_node("SwampWood"):
		await get_tree().process_frame
	wood = wild.get_node("SwampWood")
	get_viewport().disable_3d = true
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(named: String) -> void:
	get_viewport().disable_3d = false
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED   # the cloud hazes it all over with it on (renderer.md)
	RenderingServer.render_loop_enabled = true   # off in between, which is a lot quicker; needs --fixed-fps 60
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])
	get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = not OS.get_cmdline_args().has("--fixed-fps")


func _press(what: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = what
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(3)


func _stand(p: Vector2, way: Vector2) -> void:
	wild.place_pip(wood.ground_at(p), atan2(way.x, way.y))
	wild.lay_round(p, 9)
	await _frames(20)


func _talk(named: String, out := false) -> void:
	await _shot(named)
	for i in 40:
		if not DialogueBox.is_open(get_tree()):
			break
		await _press("talk")
	print("%s  the talk ends, and sends her nowhere" % ["PASS" if not DialogueBox.is_open(get_tree()) and (wood.sent != Vector2.INF) == out else "FAIL"])
	await _frames(30)


func _run() -> void:
	await _stand(Vector2(630, 660), Vector2(-1, 0))
	if OS.get_cmdline_user_args().has("--only=shy"):
		await _shy()
	else:
		await _heavy()
	get_tree().quit()


func _shy() -> void:
	await _stand(Vector2(570, 650.5), Vector2(4, 16))
	wild._yaw = PI - atan2(4.0, 16.0) * -1.0
	await _frames(20)
	await _talk("1_shy_talk")
	await _shot("2_shy_told")
	await _press("talk")
	await _frames(80)
	await _shot("3_shy_lit")


func _heavy() -> void:
	await _stand(Vector2(503.3, 640.1), Vector2(-10, 11))
	wild._yaw = PI - 0.74   # behind him, as it is for the player
	await _talk("4a_heavy_talk")
	await _frames(60)
	await _shot("4b_turn_round")
	wild.pip.look.rotation.y = atan2(wood.teacher.at.x - 503.3, wood.teacher.at.y - 640.1)
	wild._yaw = wild.pip.look.rotation.y + PI
	await _frames(40)
	await _shot("4c_the_one")
	await _press("talk")
	print("%s  she goes to the lamp" % ["PASS" if wood.sent.distance_to(wood.teacher.at) < 1.6 else "FAIL"])
	wild.pip.look.rotation.y = atan2(-10.0, 11.0)
	wild._yaw = PI - 0.74
	await _frames(40)
	await _shot("4d_now_the_log")
	await _press("talk")
	await _frames(100)
	await _shot("5a_heaving")
	await _frames(200)
	print("%s  heaving" % ["PASS" if wood.heaving == "heavy" else "FAIL"])
	await _shot("5b_heaving")
	await _frames(100)
	await _shot("6a_over")
	await _frames(60)
	await _talk("6b_heavy_up", true)
	await _shot("7_open")
	wild._yaw = 0.9
	await _frames(40)
	await _shot("7b_from_the_side")
