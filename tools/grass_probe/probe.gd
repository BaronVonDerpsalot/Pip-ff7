extends "res://scripts/wickwater_3d.gd"
## The grass and Pip (THE-323): does it part round him and close again, does a fart lay it down behind him, does it all stand still on Low
## and what does it cost?
##   godot --headless --path . res://tools/grass_probe/probe.tscn
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/grass_probe/probe.tscn -- --nocap --out=<dir>

const AT := Vector2(-145, 249)   # open meadow
const DT := 1.0 / 30.0


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _stand(p: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)


func _snap(out: String, name_: String) -> int:
	for i in 2:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name_], 0.9)
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


## Milliseconds a picture takes, the middle one of nine.
func _cost() -> float:
	var ms: Array[float] = []
	for i in 9:
		var t0 := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
	ms.sort()
	return ms[4]


func _go() -> void:
	var out := _arg_value("--out=")
	var pictures := out != ""
	if pictures:
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var grass := get_node("GrassStir") as GrassStir
	var tier := Quality.tier
	Quality.tier = Quality.Tier.HIGH
	_stand(AT)
	_update_stream(true)
	_check(await _wait_ready(_ids_near(AT), 200.0), "built")
	while not ground_cover_ready(AT):
		await get_tree().process_frame
	_stand(AT)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(grass.mats.size() >= 4 and turfs.size() >= 2, "%d kinds of plant bend, %d of turf" % [grass.mats.size(), turfs.size()])
	var stones: Array = NATURE_PIECES.filter(func(n: String) -> bool: return n.contains("Pebble") or n.contains("Rock"))
	_check(stones.all(func(n: String) -> bool: return not grass.mats.has(_nature_mesh(n).surface_get_material(0))), "no stone does")
	grass.set_process(false)   # its clock is ours from here
	_cam_yaw = 0.0
	_cam_pitch = deg_to_rad(28.0)
	if pictures:
		await get_tree().create_timer(2.0).timeout
		grass._hush()
		var before := await _snap(out, "before")
		var ms_before := _cost()
		for i in 20:
			_stand(AT + Vector2(i * 0.11 - 2.2, 0))
			grass._process(DT)
		_stand(AT)
		grass._process(DT)
		_pip.rotation.y = PI * 0.5
		var after := await _snap(out, "walk")
		print("COST walking: draws %d before, %d after; a picture %.1f ms before, %.1f after" % [before, after, ms_before, _cost()])
	grass._hush()
	for i in 20:
		_stand(AT + Vector2(i * 0.11 - 2.2, 0))
		grass._process(DT)
	_check(grass.steps.size() >= 4, "he leaves a parting of %d places" % grass.steps.size())
	for i in 40:
		grass._process(DT)
	_check(grass.steps.is_empty(), "it closes behind him")
	_pip.rotation.y = PI * 0.5
	let_fart()
	while grass.blasts.is_empty() and grass._farts != farts_let or grass._due >= 0.0:
		grass._process(DT)
	_check(grass.blasts.size() == 1 and grass._ways[0].x < -0.9, "a fart blows out behind him")
	var t := 0.0
	for want: float in [0.15, 0.5, 1.5, 2.2]:
		while t < want:
			t += DT
			grass._process(DT)
		if pictures:
			var draws := await _snap(out, "fart_%d" % int(want * 100))
			print("COST fart at %.2f s: draws %d, a picture %.1f ms" % [want, draws, _cost()])
	for i in 80:
		grass._process(DT)
	_check(grass.blasts.is_empty(), "and it stands up again")
	Quality.tier = Quality.Tier.LOW
	grass.blast(_pip.global_position, Vector2(1, 0))
	_stand(AT + Vector2(1, 0))
	grass._process(DT)
	_check(grass.blasts.is_empty() and grass.steps.is_empty() and (grass.mats[0].get_shader_parameter("stir") as Vector3).z < 0.0, "nothing on Low")
	Quality.tier = tier
	var us := Time.get_ticks_usec()
	for i in 100:
		_stand(AT + Vector2(i * 0.05, 0))
		grass._process(DT)
	print("COST a walking frame of script: %.0f us" % ((Time.get_ticks_usec() - us) / 100.0))
	print("GRASS PROBE %s" % ("PASS" if _fails.is_empty() else "FAIL"))
	get_tree().quit(1 if not _fails.is_empty() else 0)
