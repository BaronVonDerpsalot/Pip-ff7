extends Node
## Frame-rate bisect for the 3D districts. Walks a fixed route on the real GPU, vsync off, and prints one FPS line.
## godot --path . --resolution 1920x1080 res://scratch/fps/fps_bisect.tscn -- --map=wickwater --tag=base
## Toggles: --radius=60 --unload=85 --ao --nobeacons --noshadow --shadowdist=40 --msaa=0 --nohull --noglow

var _args := {}
var _w: Node
var _hide_timer := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var map := String(_args.get("map", "wickwater"))
	_w = (load("res://scenes/%s_3d.tscn" % map) as PackedScene).instantiate()
	if _args.has("radius"):
		_w.set("load_dist", float(_args["radius"]))
		_w.set("unload_dist", float(_args.get("unload", float(_args["radius"]) + 25.0)))
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	var env: Environment = _w.get("_env")
	if _args.has("ao"):
		env.ssao_enabled = true
	if _args.has("noglow"):
		env.glow_enabled = false
	var sun: DirectionalLight3D = _w.get("_sun")
	if _args.has("noshadow"):
		sun.shadow_enabled = false
	if _args.has("shadowdist"):
		sun.directional_shadow_max_distance = float(_args["shadowdist"])
	if _args.has("msaa"):
		get_viewport().msaa_3d = int(_args["msaa"]) as Viewport.MSAA
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var pip: Node3D = _w.get("_pip")
	var squares: Dictionary = _w.get("squares")
	var route: Array[Vector2] = []
	if String(_args.get("map", "wickwater")) == "wickwater":
		route = [squares["OC.a2"]["c"], squares["OC.a1"]["c"], _w.call("_mouth", "OC.c", "OC.a1"), _w.call("_mouth", "OC.c", "OC.e1"),
				squares["OC.e1"]["c"], Vector2(0, 88), Vector2(0, 30), Vector2(0, -30), Vector2(0, -80)]
		pip.position = Vector3((_w.get("start_spot") as Vector2).x, 0, (_w.get("start_spot") as Vector2).y)
	else:
		route = [Vector2(0, 30), Vector2(7, 14), Vector2(7, -14), Vector2(0, -30), Vector2(0, -80), Vector2(0, -30), Vector2(8, 4), Vector2(40, -9), Vector2(78, -20), Vector2(8, 4), Vector2(-30, 8), Vector2(-76, 14)]
		pip.position = Vector3(0, 0, 84)
	_w.set("_auto", true)
	_w.set("speed_scale", 2.0)
	# let the start chunks finish
	await tree.create_timer(1.0).timeout
	while bool(_w.get("_building")) or not (_w.get("_queue") as Array).is_empty():
		await tree.process_frame
	_apply_hides()
	await tree.create_timer(1.5).timeout
	var frames: Array[float] = []
	var draws := 0.0
	var prims := 0.0
	var gpu := 0.0
	var cpu := 0.0
	var proc := 0.0
	var max_chunks := 0
	var max_draw := 0
	var wi := 0
	var stuck := 0.0
	var skipped := 0
	var last_us := Time.get_ticks_usec()
	var last_pp := Vector2(pip.position.x, pip.position.z)
	var total := 0.0
	while wi < route.size() and total < 150.0:
		var pp := Vector2(pip.position.x, pip.position.z)
		var to := route[wi] - pp
		if to.length() < 2.0 or stuck > 2.0:
			if stuck > 2.0:
				skipped += 1
				pip.position = Vector3(route[wi].x, pip.position.y, route[wi].y)
			stuck = 0.0
			wi += 1
			continue
		_w.set("_auto_dir", _w.call("_steer", pp, to.normalized()))
		await tree.process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last_us) / 1000000.0
		last_us = now
		total += dt
		frames.append(dt * 1000.0)
		var np := Vector2(pip.position.x, pip.position.z)
		stuck = stuck + dt if np.distance_to(last_pp) < 0.5 * dt else 0.0
		last_pp = np
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		draws += d
		max_draw = maxi(max_draw, d)
		prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		max_chunks = maxi(max_chunks, (_w.get("_chunks") as Dictionary).size())
		_hide_timer += dt
		if _hide_timer > 0.5:
			_hide_timer = 0.0
			_apply_hides()
	var n := float(frames.size())
	var sum := 0.0
	for f in frames:
		sum += f
	frames.sort()
	print("FPS %s %s avg %.1f low1 %.1f draws %.0f max %d ktris %.0f gpu %.1f cpu %.1f proc %.1f chunks %d secs %.0f skipped %d win %s ao %s" % [
		_args.get("map", "wickwater"), _args.get("tag", "base"), 1000.0 / (sum / n), 1000.0 / frames[int(n * 0.99)], draws / n, max_draw,
		prims / n / 1000.0, gpu / n, cpu / n, proc / n, max_chunks, total, skipped, get_window().size, env.ssao_enabled])
	tree.quit()


func _apply_hides() -> void:
	if not (_args.has("nobeacons") or _args.has("nohull")):
		return
	var hull: Shader = load("res://scripts/m3d_hull.gdshader")
	for mi: MeshInstance3D in _w.find_children("*", "MeshInstance3D", true, false):
		if _args.has("nobeacons") and mi.mesh is CylinderMesh and (mi.mesh as CylinderMesh).height == 22.0:
			mi.visible = false
		if _args.has("nohull"):
			var m := mi.material_override as ShaderMaterial
			if m != null and m.shader == hull:
				mi.visible = false
