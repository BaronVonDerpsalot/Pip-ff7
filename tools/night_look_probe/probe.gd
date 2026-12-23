extends "res://scripts/wickwater_3d.gd"
## Wickwater after dark (THE-315): do the windows, halos and sky come on with the dark and go with the day and on Low, and what do
## they cost?
##   godot --headless --path . res://tools/night_look_probe/probe.tscn
##   xvfb-run -a godot --resolution 960x540 --path . res://tools/night_look_probe/probe.tscn -- --out=<dir> [--lights=night,murk] [--only=A,SB.c]

## A look down a square: [name, square, where Pip stands from its middle, camera yaw in degrees].
const VIEWS := [["market", "A", Vector2(0, 14), 0.0], ["street", "A", Vector2(-4, 4), 200.0], ["moon", "A", Vector2(3, 9), 27.0], ["baths", "SB.c", Vector2(0, 0), 999.0],
	["reeds", "RR.c", Vector2(0, 4), 30.0], ["hall", "CH.c", Vector2(0, 0), 999.0]]

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _cost() -> Array:
	for i in 3:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


func _go() -> void:
	_out = _arg_value("--out=")
	var pictures := _out != ""
	if pictures:
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var look := get_node("NightLook") as NightLook
	var tier := Quality.tier
	var only := _arg_value("--only=")
	var lights := _arg_value("--lights=").split(",", false) if _arg_value("--lights=") != "" else PackedStringArray(["dusk", "murk", "night"])
	for v: Array in VIEWS:
		if (only != "" and not only.split(",").has(v[0])) or (not pictures and v[0] not in ["market", "baths"]):
			continue
		var mid: Vector2 = squares[v[1]]["c"]
		var p := mid + (v[2] as Vector2)
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_update_stream(true)
		_check(await _wait_ready(_ids_near(mid), 200.0), "%s: built" % v[0])
		var yaw := deg_to_rad(v[3])
		if v[3] == 999.0:
			var way: Vector2 = landmark_at[v[1]] - mid
			yaw = atan2(-way.x, -way.y)
		_cam_yaw = yaw
		_cam_pitch = deg_to_rad(14.0)
		_pip.rotation.y = yaw + PI
		for light in lights:
			_apply_light(light)
			await _secs(NightLook.LIGHTING_UP * 0.4)
			var early := look.count()
			await _secs(NightLook.LIGHTING_UP * 0.7)
			var n := look.count()
			_check(n.x > 10 and n.y > n.x * 0.3 and n.y < n.x, "%s, %s: %d of %d windows are lit (%d on the way)" % [v[0], light, n.y, n.x, early.y])
			_check(look._panes.visible and look._halos.visible and look._sky.visible and look._halos.multimesh.instance_count == look._lamps.size() and not look._lamps.is_empty(),
					"%s, %s: windows, %d halos and the sky are out" % [v[0], light, look._lamps.size()])
			if pictures:
				var with: Array = await _cost()
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, v[0], light], 0.9)
				look.hide()
				var without: Array = await _cost()
				if light == lights[-1]:
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_before.jpg" % [_out, v[0], light], 0.9)
				look.show()
				print("COST %s %s: draws %d without, %d with; primitives %d, %d" % [v[0], light, without[0], with[0], without[1], with[1]])
		_apply_light("night")
		Quality.tier = Quality.Tier.LOW
		await _secs(0.3)
		_check(not look._panes.visible and not look._halos.visible and not look._sky.visible, "%s: nothing on Low" % v[0])
		Quality.tier = tier
		_apply_light("day")
		await _secs(0.3)
		_check(not look._panes.visible and not look._halos.visible and not look._sky.visible, "%s: nothing by day" % v[0])
	get_tree().quit()
