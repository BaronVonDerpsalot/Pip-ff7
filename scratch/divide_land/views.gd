extends "res://scripts/towns/the_divide.gd"
## Pictures of the landscape.  xvfb-run ... scratch/divide_land/views.tscn -- --out=<dir> [--only=a,b]
## Each: a name, where the camera is and what it looks at (or where Pip stands and the way he looks), and the tide.
const VIEWS := [
	["all", Vector3(110, 120, 150), Vector3(125, 0, 60), "mid"], ["bluff", Vector3(110, 16, 62), Vector3(150, 9, 6), "mid"], ["fall", Vector3(108, 5, 22), Vector3(130, 9, 5), "mid"],
	["mouth_in", Vector3(121, 4, 6.4), Vector3(134, 3.4, 6), "mid"], ["mouth_out", Vector3(214, 9.4, 33), Vector3(207, 8, 16), "mid"], ["climb", Vector3(232, 14, 48), Vector3(200, 12, 18), "mid"],
	["pip_fall", Vector2(106, 17), -1.15, "mid"], ["pip_in", Vector2(127.5, 6.2), -1.6, "mid", 3.0], ["pip_cave", Vector2(146, 6), -1.7, "mid", 8.0], ["pip_mid", Vector2(170, 6.5), -1.7, "mid", 9.0], ["pip_cave_far", Vector2(186, 9), 1.5, "mid", 9.0], ["pip_out", Vector2(205, 12), 3.3, "mid", 9.0], ["pip_top", Vector2(181, 14), 3.0, "mid", 30.0],
	["pipe", Vector3(98, 7, 20), Vector3(84, 1, 6), "mid"], ["pip_lily", Vector2(160, 82), -0.5, "mid"], ["pip_est_low", Vector2(21, 150), 1.2, "low"], ["pip_est_high", Vector2(21, 150), 1.2, "high"], ["est", Vector3(48, 24, 246), Vector3(0, 0, 180), "low"]]
func _raise() -> void:
	await super()
	var out := "/tmp/dl"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	_go.call_deferred(out, only)
func _go(out: String, only: String) -> void:
	await _settle()
	for v: Array in VIEWS:
		if only != "" and not only.split(",").has(v[0]): continue
		set_tide(v[3], true)
		_said.text = ""
		_hint.visible = false
		var eye := v[1] is Vector3
		if not eye:
			put_pip(v[1], v[4] if v.size() > 4 else INF)
			_yaw = v[2]
			pip.look.rotation.y = _yaw + PI
		await _settle()
		if eye:
			set_process(false)
			set_physics_process(false)
			cam.look_at_from_position(v[1], v[2])
		else:
			set_process(true)
			set_physics_process(true)
			_follow(1.0, true)
		await _snap(out, v[0])
		print("%s: %.2f million triangles, pip %s" % [v[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, pip.position])
	get_tree().quit()
