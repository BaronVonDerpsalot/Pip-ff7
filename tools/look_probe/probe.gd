extends "res://scripts/wickwater_3d.gd"
## Same views of Wickwater in whichever renderer the run was started with, so Forward+ and Compatibility can be laid side
## by side (THE-240, docs/recipes/renderer.md). Run it once per renderer:
##   godot --rendering-method forward_plus --resolution 960x540 res://tools/look_probe/probe.tscn -- --nocap --out=<dir> [--views=a,b]
## `--set=name=value` sets an Environment property (e.g. adjustment_saturation) after the scene is built, to try a grade.
## `--no-msaa` turns edge smoothing off: the cloud's software Vulkan reads an empty depth texture with it on, which paints the
## whole picture with haze. A real card doesn't (checked on the user's PC with tools/depth_msaa_check).
## `--plain` leaves the sky and other atmosphere parts to the scene's flags. It uses this machine's saved look, if any.

## name: [x, z, yaw the camera looks along (degrees, 0 = north / -z), pitch, light]
const VIEWS := {
	"square": [0.0, 14.0, 0.0, 16.0, "day"],
	"street": [0.0, 34.0, 0.0, 22.0, "day"],
	"join": [0.0, 170.0, 180.0, 30.0, "day"],
	"join2": [235.0, 252.0, 180.0, 30.0, "day"],
	"lake": [397.98, -21.9, 85.0, 14.0, "day"],
	"lake_dusk": [397.98, -21.9, 85.0, 14.0, "dusk"],
	"golden": [0.0, 14.0, 0.0, 16.0, "golden"],
	"dusk": [0.0, 14.0, 0.0, 16.0, "dusk"],
	"night": [0.0, 14.0, 0.0, 16.0, "night"],
	"stair_north": [-22.7, -365.1, 0.0, 14.0, "day"],   # where props stood on an invisible 12 m shelf (THE-239)
	"corner": [-140.0, -200.0, -45.0, 24.0, "day"],
	"far_road": [304.0, 349.0, 150.0, 18.0, "dusk"],
}


func _run_flags(_args: PackedStringArray) -> void:
	_look_shots.call_deferred()


## "hill", "hill2"...: open country, looking at the highest ground more than 25 m from any street (each 60 m from the last).
func _hill_view(v: String) -> Array:
	var tops: Array[Vector2] = []
	for n in maxi(int(v.trim_prefix("hill")), 1):
		var top := Vector2.ZERO
		var top_y := -INF
		var r: float = _terrain.rim_start() - 30.0
		for x in range(int(-r), int(r), 6):
			for z in range(int(-r), int(r), 6):
				var p := boundary_c + Vector2(x, z)
				if p.distance_to(boundary_c) > r or _terrain.dmin(p) < 25.0:
					continue
				if tops.any(func(t: Vector2) -> bool: return t.distance_to(p) < 60.0):
					continue
				var y := _ground_y(p.x, p.y)
				if y > top_y:
					top_y = y
					top = p
		tops.append(top)
	var at: Vector2 = tops[-1]
	print("HILL %s top %s at %.1f m, Pip stands 26 m south at %.1f m" % [v, at, _ground_y(at.x, at.y), _ground_y(at.x, at.y + 26.0)])
	return [at.x, at.y + 26.0, 0.0, 14.0, "day"]


func _look_shots() -> void:
	var out := _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var want := _arg_value("--views=")
	var names: Array = want.split(",") if want != "" else VIEWS.keys()
	var method := RenderingServer.get_current_rendering_method()
	print("LOOK renderer ", method, " / ", RenderingServer.get_video_adapter_name())
	_auto = true
	if OS.get_cmdline_user_args().has("--road-lit"):
		GameState.set_flag("wickwater_done")
	for v: String in names:
		var d: Array = VIEWS[v] if VIEWS.has(v) else _hill_view(v)
		var p := Vector2(d[0], d[1])
		var yaw := deg_to_rad(float(d[2]))
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = -yaw
		_cam_pitch = deg_to_rad(float(d[3]))
		_pip.rotation.y = PI - yaw
		_apply_light(String(d[4]))
		get_viewport().disable_3d = true   # building a district is hundreds of frames, and a software renderer draws each one slowly
		_update_stream(true)
		await _wait_ready(_ids_near(p), 240.0)
		var t0 := Time.get_ticks_msec()
		while not ground_cover_ready(p) and Time.get_ticks_msec() - t0 < 120000:
			await get_tree().process_frame
		get_viewport().disable_3d = false
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		if OS.get_cmdline_user_args().has("--no-msaa"):
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--set="):
				var kv := a.trim_prefix("--set=").split("=")
				_env.set(kv[0], str_to_var(kv[1]))
		for i in 12:
			await get_tree().process_frame
		_look_ready(v)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [v, method]))
		print("LOOK shot ", v, " ", Time.get_ticks_msec() / 1000, " s")
	get_tree().quit()


## A hook for one-off checks on a view.
func _look_ready(_view: String) -> void:
	pass
