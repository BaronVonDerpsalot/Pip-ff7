extends "res://scripts/wickwater_3d.gd"
## Monarch's Rec (THE-301): can Pip walk in, does the mud slow him, does the ping pong go on?
##   godot --headless --path . res://tools/rec_probe/probe.tscn
##   xvfb-run godot --path . res://tools/rec_probe/probe.tscn -- --out=<dir>    (pictures, no checks)

const SQUARE := "BG.h1"


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _go() -> void:
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	var out := _arg_value("--out=")
	var c: Vector2 = squares[SQUARE]["c"]
	var way_in := _mouth(SQUARE, "BG.e1")
	slice_ms = 400.0
	_put_pip(way_in + (way_in - c).normalized() * 3.0)
	get_viewport().disable_3d = true
	_update_stream(true)
	_check(await _wait_ready([SQUARE, "BG.e1"] as Array[String], 200.0), "the rec and the willow are built")
	_check(is_instance_valid(_rec), "the rec stands")
	if out != "":
		await _pictures(out, c, way_in)
		get_tree().quit()
		return
	speed_scale = 1.0
	var firm := await _pace(way_in + (way_in - c).normalized() * 5.0, (c - way_in).normalized())
	var deep := await _pace(c + Vector2(0.5, 7.0), Vector2(0, -1))
	_check(deep > 0.1 and deep < firm * 0.65, "mud slows him: %.2f m/s against %.2f" % [deep, firm])
	_check(_ground_kind() == "mud", "his feet sound of mud")
	_check(not _rec._steps.is_empty(), "he leaves holes")
	var g := _flood(way_in)
	for p: Vector2 in [Vector2(-3.0, 1.0), Vector2(1.0, -3.5), Vector2(4.0, 6.0), Vector2(8.0, -2.0), Vector2(-3.4, -5.5)]:
		_check(_reach(g, c + p, 1.0) != Vector2i(-1, -1), "he can wade to %s" % p)
	var t0 := Time.get_ticks_msec()
	while _rec.rallies < 2 and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	_check(_rec.rallies >= 2 and _rec.hits >= 5, "the ball goes back and forth: %d rallies, %d hits" % [_rec.rallies, _rec.hits])
	get_tree().quit()


func _put_pip(p: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)


## Metres a second he makes from `at` in a second's walk.
func _pace(at: Vector2, dir: Vector2) -> float:
	_put_pip(at)
	for i in 60:
		_step_pip(dir, 1.0 / 60.0)
		_rec._process(0.0)
	return at.distance_to(Vector2(_pip.position.x, _pip.position.z))


func _pictures(out: String, c: Vector2, way_in: Vector2) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	while not ground_cover_ready(c):
		await get_tree().process_frame
	# name, where Pip stands, then for a close look: the camera and what it looks at (metres from the middle), else the game's own
	var shots := [["way_in", way_in + (way_in - c).normalized() * 2.0], ["middle", c + Vector2(-1.0, 4.6)],
			["table", c + Vector2(-0.6, 0.6), Vector3(-3.0, 2.6, 3.4), Vector3(-3.4, 0.9, -2.6)],
			["sunk", c + Vector2(2.0, 4.6), Vector3(6.2, 2.7, 7.6), Vector3(4.2, 0.5, 2.0)],
			["above", c + Vector2(0.0, 6.0), Vector3(0.0, 17.0, 19.0), Vector3(0.0, 0.0, 0.0)]]
	for s: Array in shots:
		var p: Vector2 = s[1]
		_put_pip(p + Vector2(0, 2.4))
		for i in 80:   # a few real steps, for the holes
			_step_pip(Vector2(0, -1), 1.0 / 30.0)
			_rec._process(1.0 / 30.0)
			if _pip.position.z <= p.y:
				break
		get_viewport().disable_3d = false
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for k in 6:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		while not (_rec._state == "fly" and _rec._t > 0.1) and Time.get_ticks_msec() - t0 < 25000:
			await get_tree().process_frame
		if s.size() > 2:
			var look := Camera3D.new()
			add_child(look)
			look.fov = 40.0
			var base := Vector3(c.x, _ground_y(c.x, c.y), c.y)
			look.look_at_from_position(base + (s[2] as Vector3), base + (s[3] as Vector3))
			look.make_current()
			await get_tree().process_frame
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % s[0]))
		print("SHOT ", s[0], " state ", _rec._state, " rallies ", _rec.rallies)
		_cam.make_current()
