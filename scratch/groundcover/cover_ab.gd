extends Node
## THE-227: what does the ground cover cost? Fixed spots, each setting measured in turn (two passes), real GPU.
## godot --path . --resolution 1920x1080 res://scratch/groundcover/cover_ab.tscn -- --no-crash-log --nocap --quality=max --shots=<dir>

const WARM := 30
const FRAMES := 120
var _w: Node
var _args := {}
var _flat := StandardMaterial3D.new()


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


func _spots() -> Array[Vector2]:
	var terrain: Object = _w.get("_terrain")
	var paving: Dictionary = _w.call("_paving_radii")
	var start: Vector2 = _w.get("start_spot")
	var found: Array[Vector2] = []
	# two open, thickly grown spots, the nearest to the start
	var cands: Array = []
	for x in range(-120, 121, 6):
		for z in range(-120, 121, 6):
			var p := start + Vector2(x, z)
			var d := 0.0
			for o: Vector2 in [Vector2.ZERO, Vector2(0, -8), Vector2(6, -4), Vector2(-6, -4), Vector2(0, -16)]:
				d += float(_w.call("_grass_density", p + o))
			if d / 5.0 > 0.8 and float(terrain.call("dmin_paved", p, paving)) > 10.0:
				cands.append(p)
	cands.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(start) < b.distance_to(start))
	for p: Vector2 in cands:
		if found.all(func(q: Vector2) -> bool: return q.distance_to(p) > 45.0):
			found.append(p)
		if found.size() == 2:
			break
	found.append(start)
	return found


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	var spots := _spots()
	print("SPOTS ", spots)
	print("GPU ", RenderingServer.get_video_adapter_name(), " size ", get_viewport().size, " cam ", ViewPrefs.camera_distance())
	var configs := ["off", "now20", "half", "full", "full_jam", "lumps_only", "plain_ground"]
	var res := {}
	for pass_i in 2:
		for si in spots.size():
			await _stand(spots[si])
			for c: String in configs:
				_apply(c)
				await _measure(res, "%d %s" % [si, c])
				if _args.has("shots") and pass_i == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(String(_args["shots"]).path_join("s%d_%s.png" % [si, c]))
				_restore_ground(c)
	for k: String in res:
		var e: Dictionary = res[k]
		var n: float = e["n"]
		print("R %s | frame %.2f ms | gpu %.2f ms | cpu %.2f ms | draws %.0f | ktris %.0f" % [k, e["ms"] / n, e["gpu"] / n, e["cpu"] / n, e["draws"] / n, e["tris"] / n / 1000.0])
	get_tree().quit()


func _stand(p: Vector2) -> void:
	var pip: Node3D = _w.get("_pip")
	pip.position = Vector3(p.x, _w.call("_ground_y", p.x, p.y), p.y)
	_w.set("_cam_yaw", 0.0)
	_w.set("_cam_focus", Vector3.INF)
	_w.call("_update_stream")
	await get_tree().create_timer(1.0).timeout
	var t0 := Time.get_ticks_msec()
	while (bool(_w.get("_building")) or not (_w.get("_queue") as Array).is_empty() or not _w.call("ground_cover_ready", p)) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	print("AT ", p, " ready ", _w.call("ground_cover_ready", p))


func _apply(c: String) -> void:
	var holder: Node3D = _w.get("_tuft_holder")
	holder.visible = true
	_w.set("cover_density", {"now20": 0.2, "half": 0.5}.get(c, 1.0))
	var blob: Mesh = _w.get("_blob_mesh")
	for n: Node in holder.get_children():
		if n is MultiMeshInstance3D:
			var is_lump: bool = (n as MultiMeshInstance3D).multimesh.mesh == blob
			(n as Node3D).visible = c != "off" and c != "plain_ground" and (is_lump or c != "lumps_only")
		elif n.is_in_group(&"grass_jam"):
			(n as Node3D).visible = c == "full_jam"
		elif c == "plain_ground" and n is MeshInstance3D:
			n.set_meta("m0", (n as MeshInstance3D).material_override)
			_flat.albedo_color = Color(0.3, 0.45, 0.2)
			(n as MeshInstance3D).material_override = _flat


func _restore_ground(c: String) -> void:
	if c != "plain_ground":
		return
	for n: Node in (_w.get("_tuft_holder") as Node3D).get_children():
		if n.has_meta("m0"):
			(n as MeshInstance3D).material_override = n.get_meta("m0")


func _measure(res: Dictionary, key: String) -> void:
	for i in WARM:
		await get_tree().process_frame
	if not res.has(key):
		res[key] = {"ms": 0.0, "n": 0.0, "gpu": 0.0, "cpu": 0.0, "draws": 0.0, "tris": 0.0}
	var rid := get_viewport().get_viewport_rid()
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var e: Dictionary = res[key]
		e["ms"] += (now - last) / 1000.0
		last = now
		e["n"] += 1.0
		e["gpu"] += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		e["cpu"] += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		e["draws"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		e["tris"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
