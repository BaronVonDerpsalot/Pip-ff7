extends "res://scripts/wickwater_3d.gd"
## The village's water (THE-320): do the ponds move, does Pip leave rings in them and in the lake, does a fart send out a big one, do the
## lamps shine on them after dark, is it all off on Low, and what does it cost?
##   godot --headless --path . res://tools/village_water_probe/probe.tscn
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/village_water_probe/probe.tscn -- --out=<dir> [--only=meadow,organ,lake,reeds] [--lights=day,dusk,night]

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> int:
	for i in 3:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	if name_ != "":
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name_], 0.9)
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


## From `from` toward the middle `c`: the first step in the water.
func _edge(water: VillageWater, from: Vector2, c: Vector2) -> Vector2:
	var p := from
	while not water.wet(p) and p.distance_to(c) > 1.0:
		p = p.move_toward(c, 0.1)
	return p.move_toward(c, 0.15)


func _moves(disc: MeshInstance3D, at: Vector2) -> bool:
	return Vector2(disc.global_position.x, disc.global_position.z).distance_to(at) < 1.0 and disc.material_override == VillageWater.pond_water()


func _stand(p: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)


func _go() -> void:
	_out = _arg_value("--out=")
	var pictures := _out != ""
	if pictures:
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var water := get_node("VillageWater") as VillageWater
	var tier := Quality.tier
	# the meadow pond with a street lamp's road nearest it
	var pond: Dictionary = {}
	for pd: Dictionary in _terrain.ponds:
		if not pd.get("lake", false) and (pond.is_empty() or _terrain.dmin(pd["c"]) < _terrain.dmin(pond["c"])):
			pond = pd
	var pc: Vector2 = pond["c"]
	var lake: Dictionary = lakes[0]
	var shore := (lake["shore"] as Vector2) + Vector2(0, 12)
	var organ: Vector2 = squares["OC.c"]["c"]
	var reeds := (squares["RR.c3"]["c"] as Vector2) + Vector2(4.65, 0.69)
	var ways := [   # name, where Pip stands, what he looks at, can he wade
		["meadow", _edge(water, pc + Vector2(-30, 0), pc), pc, true],
		["lake", _edge(water, shore, lake["c"]), lake["c"], true],
		["organ", organ + Vector2(0, 10.2), organ, false],
		["reeds", reeds + Vector2(0, 4.6), reeds, false]]
	var only := _arg_value("--only=")
	var lights := _arg_value("--lights=").split(",", false) if _arg_value("--lights=") != "" else PackedStringArray(["day", "dusk", "night"])
	for w: Array in ways:
		if only != "" and not only.split(",").has(w[0]):
			continue
		var at: Vector2 = w[1]
		var to: Vector2 = ((w[2] as Vector2) - at).normalized()
		_stand(at)
		_update_stream(true)
		_check(await _wait_ready(_ids_near(at), 200.0), "%s: built, Pip at %.0f, %.0f" % [w[0], at.x, at.y])
		_stand(at)
		_cam_yaw = atan2(-to.x, -to.y)
		_cam_pitch = deg_to_rad(30.0 if w[0] == "meadow" else 16.0)
		_pip.rotation.y = _cam_yaw + PI
		var discs := get_tree().get_nodes_in_group(VillageWater.PONDS)
		if w[0] != "lake":
			_check(discs.any(_moves.bind(w[2] as Vector2)), "%s: the pond has the moving water" % w[0])
		# his feet
		_apply_light("day")
		water.rings.clear()
		if pictures:
			await _secs(1.5)   # the camera catches him up
			water.rings.clear()
		var side := Vector2(-to.y, to.x)
		for i in 6:
			_stand(_edge(water, at + side * (i - 5) * 0.9 - to * 3.0, w[2]) if w[3] else at + side * (i - 5) * 0.1)
			await _secs(0.12)
		var feet := water.rings.size()
		_check(feet >= 4 if w[3] else feet == 0, "%s: %d rings from his feet" % [w[0], feet])
		if pictures:
			await _snap("%s_wade" % w[0])
		# a fart
		water.rings.clear()
		await let_fart()
		if pictures:
			await _secs(0.8)
		var big := water.rings.filter(func(r: Vector4) -> bool: return r.w == VillageWater.FART)
		_check(big.size() == 1, "%s: a fart leaves one big ring" % w[0])
		if pictures:
			await _snap("%s_fart" % w[0])
		water.rings.clear()
		for light in lights:
			_apply_light(light)
			await _secs(0.4)
			if light == "day":
				_check(water.lamps == 0, "%s: no lamps on it by day" % w[0])
			else:
				_check(water.lamps > 0, "%s, %s: %d lights on it, the moon with them" % [w[0], light, water.lamps])
			if pictures:
				var with := await _snap("%s_%s" % [w[0], light])
				water.process_mode = Node.PROCESS_MODE_DISABLED
				water._exit_tree()
				for d: MeshInstance3D in get_tree().get_nodes_in_group(VillageWater.PONDS):
					VillageWater._wear(d, true)
				var without := await _snap("%s_%s_before" % [w[0], light])
				for d: MeshInstance3D in get_tree().get_nodes_in_group(VillageWater.PONDS):
					VillageWater._wear(d, false)
				water.process_mode = Node.PROCESS_MODE_INHERIT
				water.lamps = 0
				print("COST %s %s: draws %d without, %d with" % [w[0], light, without, with])
		Quality.tier = Quality.Tier.LOW
		await _secs(0.3)
		discs = get_tree().get_nodes_in_group(VillageWater.PONDS)
		_check(water.rings.is_empty() and water.lamps == 0 and not discs.any(func(d: MeshInstance3D) -> bool: return d.material_override == VillageWater.pond_water()),
				"%s: the old water on Low" % w[0])
		Quality.tier = tier
		await _secs(0.3)
	get_tree().quit()
