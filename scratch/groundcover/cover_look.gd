extends Node
## THE-227: pictures and graphics time of the ground as the game builds it, at fixed spots.
## godot --path . --resolution 1920x1080 res://scratch/groundcover/cover_look.tscn -- --no-crash-log --nocap --quality=medium --shots=<dir>

var _w: Node
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	if _args.has("amount"):
		_w.set("cover_density", float(_args["amount"]))
	await get_tree().create_timer(2.0).timeout
	if _args.has("noturf"):
		for mi: MeshInstance3D in _w.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m != null and bool(m.get_shader_parameter("turf")):
				m.set_shader_parameter("turf", false)
	if _args.has("nocover"):
		(_w.get("_tuft_holder") as Node3D).visible = false
	_w.set("debug_frozen", true)
	_w.call("_skip_story_triggers")
	var spots: Array[Vector2] = [Vector2(-146.97, 243.0), Vector2(-110.97, 273.0), _w.get("start_spot")]
	for i in spots.size():
		var p := spots[i]
		var pip: Node3D = _w.get("_pip")
		pip.position = Vector3(p.x, _w.call("_ground_y", p.x, p.y), p.y)
		_w.set("_cam_yaw", 0.0)
		_w.set("_cam_focus", Vector3.INF)
		_w.call("_update_stream")
		await get_tree().create_timer(1.0).timeout
		var t0 := Time.get_ticks_msec()
		while (bool(_w.get("_building")) or not (_w.get("_queue") as Array).is_empty() or (not _args.has("nocover") and not _w.call("ground_cover_ready", p))) and Time.get_ticks_msec() - t0 < 90000:
			await get_tree().process_frame
		await get_tree().create_timer(3.0).timeout
		var gpu := 0.0
		for f in 120:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		print("R spot %d gpu %.2f ms ready %s" % [i, gpu / 120.0, _w.call("ground_cover_ready", p)])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(String(_args["shots"]).path_join("s%d.png" % i))
	get_tree().quit()
