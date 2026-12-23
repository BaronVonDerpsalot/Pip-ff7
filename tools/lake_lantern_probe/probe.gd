extends "res://scripts/wickwater_3d.gd"
## Lanterns on the lake (THE-319): can Pip get to the launch, does Talk launch one, does it drift out and stay, does the save keep
## it, do the village's come for the festival and go after, what stays on Low, and what does it all cost?
##   godot --headless --fixed-fps 30 --path . res://tools/lake_lantern_probe/probe.tscn
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 10 --resolution 960x540 --path . res://tools/lake_lantern_probe/probe.tscn -- --out=<dir>

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name_], 0.9)


func _cost(what: String) -> void:
	if _out == "":
		return
	var got := []
	for on: bool in [false, true]:
		lanterns.visible = on
		for i in 3:
			await get_tree().process_frame
		RenderingServer.force_draw(false)
		got.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("COST %s: draws %d without, %d with; triangles %d, %d" % [what, got[0][0], got[1][0], got[0][1], got[1][1]])


## Presses Talk's way through a launch. Returns the lines it said.
func _launch(shots := "") -> int:
	while not _story.can_talk():
		await _secs(0.1)
	_story.talk(LakeLanterns.ID)
	var lines := 0
	var t := 0.0
	var shot := 0
	while _story.busy and t < 40.0:
		await _secs(0.2)
		t += 0.2
		var found := get_tree().root.find_children("*", "DialogueBox", true, false)
		if not found.is_empty():
			var box := found[0] as DialogueBox
			box._shown = 9999.0
			box._text.visible_characters = -1
			box._next()
			lines += 1
			t = 0.0
		elif shots != "" and t > shot * 1.6 + 0.6:
			_snap("%s_%d" % [shots, shot])
			shot += 1
	return lines


func _look_out(back := 0.0) -> void:
	var out := (lanterns.launch - lanterns.stand).normalized()
	var at := lanterns.stand - out * back
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_pip.rotation.y = atan2(out.x, out.y)
	_cam_yaw = atan2(-out.x, -out.y)
	_cam_pitch = deg_to_rad(17.0)
	await _secs(2.5)


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	clock.set_process(false)
	var s := lanterns.stand
	_pip.position = Vector3(s.x, _ground_y(s.x, s.y), s.y)
	_update_stream(true)
	_check(await _wait_ready(["BG.f2"] as Array[String], 240.0), "Lantern Launch is built")
	await _secs(0.5)
	# where it is
	var jetty := lake_anchor(lakes[0]).origin
	print("PROBE stand %s ground %.2f, launch %s ground %.2f, %.1f m apart; jetty %.1f m, centre %.1f m" % [s, _ground_y(s.x, s.y) - LAKE_LEVEL,
			lanterns.launch, _ground_y(lanterns.launch.x, lanterns.launch.y) - LAKE_LEVEL, s.distance_to(lanterns.launch),
			s.distance_to(Vector2(jetty.x, jetty.z)), s.distance_to(lakes[0]["c"])])
	_check(_free(s) and _fixed_in_way(s) == "", "Pip can stand there (%s)" % _fixed_in_way(s))
	_check(_story_npc_near() == LakeLanterns.ID and _spot_near().is_empty(), "and Talk is for the lanterns (%s)" % _story_npc_near())
	_check(s.distance_to(Vector2(jetty.x, jetty.z)) > 10.0, "clear of the skimming jetty")
	for spot: Dictionary in MinigameSpots.spots():
		if spot.get("square", "") == "BG.f2":
			var at: Array = spot["lantern_market"]
			_check(Vector2(at[0], at[1]).distance_to(s) > 8.0, "clear of %s's host (%.1f m)" % [spot["id"], Vector2(at[0], at[1]).distance_to(s)])
	# he can walk there from the square: straight there along dry ground
	var c: Vector2 = squares["BG.f2"]["c"]
	var stuck := 0
	for i in 41:
		if not _walkable_ground(c.lerp(s, i / 40.0)):
			stuck += 1
	_check(stuck == 0, "the ground from the square to it can be walked (%d of 41 can't)" % stuck)
	var bad := 0
	for p: Vector2 in Array(lanterns.rests) + Array(lanterns.village_rests):
		if not lanterns.clear_of_games(p) or _ground_y(p.x, p.y) > LAKE_LEVEL - 0.2:
			bad += 1
	_check(bad == 0, "every resting place is on open water and out of the games' way (%d aren't)" % bad)
	# launching
	_apply_light("golden")
	await _look_out()
	await _cost("golden, none launched")
	_snap("golden_before")
	_check(await _launch("launch") >= 2 and LakeLanterns.launched() == 1, "the first says what they are, and counts")
	_check(cam_scene.is_empty() and lanterns._ages.size() == 1, "the camera is Pip's again and it's on its way")
	_apply_light("night")
	_check(await _launch("night_launch") == 0 and LakeLanterns.launched() == 2, "the second just goes")
	var saved := GameState.to_dict()
	await _secs(LakeLanterns.arrives(lanterns.launch, lanterns.rests[1]) + 2.0)
	_check(lanterns._ages.is_empty(), "both have got where they were going")
	var mm := lanterns._body.multimesh
	var there := mm.get_instance_transform(3).origin
	_check(headless_or(Vector2(there.x, there.z).distance_to(lanterns.rests[1]) < 0.01), "and lie there")
	GameState.from_dict({})
	await _secs(0.3)
	_check(mm.visible_instance_count == 2, "a new game has none on the water")
	GameState.from_dict(saved)
	await _secs(0.3)
	_check(LakeLanterns.launched() == 2 and mm.visible_instance_count == 4, "a loaded save has both back")
	# the festival
	GameState.set_flag(LakeLanterns.FLAG, 12)
	for l: String in ["day", "dusk", "night"]:
		_apply_light(l)
		await _look_out(2.0)
		_snap("own12_" + l)
	await _cost("night, 12 of his")
	GameState.set_flag(LakeLanterns.FEST_FROM)
	_apply_light("dusk")
	await _look_out(2.0)
	_check(mm.visible_instance_count == 2 + 12 + LakeLanterns.VILLAGE, "festival night: the village's are out")
	_snap("festival_first")
	await _secs(60.0)
	_snap("festival_later")
	await _cost("festival, 12 of his")
	var tier := Quality.tier
	Quality.tier = Quality.Tier.LOW
	await _secs(0.3)
	_check(mm.visible_instance_count == 14 and lanterns._body.visible and not lanterns._shine.visible, "Low keeps his own and drops the rest")
	Quality.tier = tier
	GameState.set_flag(LakeLanterns.FEST_TO)
	await _secs(0.3)
	_check(mm.visible_instance_count == 14, "the morning after, only his are left")
	GameState.set_flag(LakeLanterns.FLAG, LakeLanterns.MOST)
	await _secs(0.3)
	_check(await _launch() >= 1 and LakeLanterns.launched() == LakeLanterns.MOST and mm.visible_instance_count == LakeLanterns.MOST, "when the paper runs out it says so")
	_pip.position = Vector3(262, _ground_y(262, -10), -10)
	await _secs(0.3)
	_check(not lanterns._body.visible and not lanterns._shine.visible, "nothing is drawn away from the lake")
	get_tree().quit()


## Headless Godot keeps no instance transforms to read back.
func headless_or(ok: bool) -> bool:
	return ok or DisplayServer.get_name() == "headless"
