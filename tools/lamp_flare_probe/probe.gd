extends "res://scripts/wickwater_3d.gd"
## Farts and street lamps (THE-308): does the nearest catch, do three in a row go round the square, and are they as they were after?
##   godot --headless --fixed-fps 30 --path . res://tools/lamp_flare_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/lamp_flare_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


## How much clear ground there is between a lamp and the middle, for the camera.
func _open(l: OmniLight3D) -> int:
	var n := 0
	var at := Vector2(l.global_position.x, l.global_position.z)
	for i in 24:
		var p := at - at.normalized() * (1.5 + i * 0.7)
		if not _free(p) or not _free(p + at.normalized().orthogonal() * 1.5) or not _free(p - at.normalized().orthogonal() * 1.5):
			break
		n += 1
	return n


func _as_it_was(light: OmniLight3D) -> bool:
	var own: float = _look_now["lamp"]
	return is_equal_approx(light.light_energy, own) and light.visible == (own > 0.0)


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag(FireflyFollower.FLAG)
	_pip.position = Vector3(6.0, _ground_y(6.0, 6.0), 6.0)
	_check(await _wait_ready(["A"] as Array[String], 100.0), "the Market Square is built")
	await _secs(0.5)
	for light in ["day", "night"]:
		_apply_light(light)
		await _secs(0.5)
		# in the open, well away from any lamp
		_pip.position = Vector3(5.5, _ground_y(5.5, 5.5), 5.5)
		await _secs(0.3)
		var far := _lamp_lights.filter(func(l: OmniLight3D) -> bool: return is_instance_valid(l) and Vector2(l.global_position.x - 5.5, l.global_position.z - 5.5).length() < LampFlare.REACH)
		var before := lamp_flare.flared
		if far.is_empty():
			let_fart()
			await _secs(2.0)
			_check(lamp_flare.flared == before, "%s: nothing catches out in the middle" % light)
		# beside one
		var best: OmniLight3D = null
		for l in _lamp_lights:
			if is_instance_valid(l) and Vector2(l.global_position.x, l.global_position.z).length() < 30.0 and (best == null or _open(l) > _open(best)):
				best = l
		var at := Vector2(best.global_position.x, best.global_position.z)
		var stand := at - at.normalized() * 2.6
		_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.y), stand.y)
		_cam_yaw = atan2(-at.x, -at.y)
		_pip.rotation.y = _cam_yaw
		await _secs(10.0)   # no longer one of a row
		before = lamp_flare.flared
		let_fart()
		await _secs(1.0)
		_snap("%s_one" % light)
		await _secs(2.6)
		var few := lamp_flare.flared - before
		_check(few >= 1 and few <= 5, "%s: the lamp beside him catches (%d)" % [light, few])
		_check(_as_it_was(best), "%s: and goes back to what it was" % light)
		let_fart()
		await _secs(3.2)
		before = lamp_flare.flared
		let_fart()
		await _secs(1.5)
		_snap("%s_round" % light)
		await _secs(0.5)
		_snap("%s_round_2" % light)
		await _secs(4.0)
		_check(lamp_flare.flared - before > few + 3, "%s: the third in a row goes round the square (%d)" % [light, lamp_flare.flared - before])
		_check(_lamp_lights.all(func(l: Variant) -> bool: return not is_instance_valid(l) or _as_it_was(l)), "%s: and every one goes back" % light)
	get_tree().quit()
