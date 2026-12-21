extends Node
## In-process A/B of frame cost: fixed viewpoints, each setting measured in turn, two passes. Real GPU, vsync off.
## godot --path . --resolution 1920x1080 res://scratch/fps/fps_parts.tscn -- --map=wickwater [--only=none,all] [--noradius] [--shots=<dir>]

const WARM := 25
const FRAMES := 100
var _w: Node
var _env: Environment
var _sun: DirectionalLight3D
var _pip: Node3D
var _atmo: Node
var _sky0: Material
var _water0 := {}
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	Engine.max_fps = 0
	_w = (load("res://scenes/%s_3d.tscn" % _args.get("map", "wickwater")) as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	_env = _w.get("_env")
	_sun = _w.get("_sun")
	_pip = _w.get("_pip")
	_sky0 = _env.sky.sky_material
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	var spots: Array[Vector2] = []
	if String(_args.get("map", "wickwater")) == "wickwater":
		var sq: Dictionary = _w.get("squares")
		spots = [_w.get("start_spot"), (sq["OC.c"]["c"] as Vector2) + Vector2(0, float(sq["OC.c"]["r"]) * 0.55), Vector2(0, 30)]
	else:
		spots = [Vector2(0, 84), Vector2(0, 14), Vector2(7, -14)]
	var configs: Array = ["none", "all", "sky", "water", "fog", "paper", "clouds", "allfix", "noshadow", "ao"]
	if _args.has("only"):
		configs = Array(String(_args["only"]).split(","))
	var res := {}
	for pass_i in 2:
		for si in spots.size():
			await _stand(spots[si], 110.0)
			print("AT pass %d spot %d t %.0f s" % [pass_i, si, Time.get_ticks_msec() / 1000.0])
			if pass_i == 0:
				_census()
			for c: String in configs:
				_apply(c)
				await _measure(res, c)
				if _args.has("shots") and pass_i == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(String(_args["shots"]).path_join("%s_%d_%s.png" % [_args.get("map", "wickwater"), si, c]))
				_clear(c)
	if not _args.has("noradius"):
		for r: float in [85.0, 60.0, 110.0]:
			for si in spots.size():
				await _stand(spots[si], r)
				await _measure(res, "radius%d" % int(r))
	var base: float = res["none"]["ms"] / res["none"]["n"] if res.has("none") else 0.0
	for k: String in res:
		var e: Dictionary = res[k]
		var n: float = e["n"]
		print("PART %s %-9s %.2f ms  %.0f fps  %+.2f ms  draws %.0f  ktris %.0f" % [_args.get("map", "wickwater"), k, e["ms"] / n, 1000.0 * n / e["ms"], e["ms"] / n - base, e["draws"] / n, e["tris"] / n / 1000.0])
	print("PART water meshes dressed: ", _water0.size())
	get_tree().quit()


func _stand(p: Vector2, radius: float) -> void:
	_w.set("load_dist", radius)
	_w.set("unload_dist", radius + (35.0 if radius >= 110.0 else 25.0))
	_pip.position = Vector3(p.x, _w.call("_ground_y", p.x, p.y), p.y)
	_w.set("_cam_yaw", 0.0)
	_w.set("_cam_focus", Vector3.INF)
	_w.call("_update_stream")
	await get_tree().create_timer(0.6).timeout
	while bool(_w.get("_building")) or not (_w.get("_queue") as Array).is_empty():
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout


func _measure(res: Dictionary, key: String) -> void:
	for i in WARM:
		await get_tree().process_frame
	if not res.has(key):
		res[key] = {"ms": 0.0, "n": 0.0, "draws": 0.0, "tris": 0.0}
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		res[key]["ms"] += (now - last) / 1000.0
		last = now
		res[key]["n"] += 1.0
		res[key]["draws"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		res[key]["tris"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)


func _apply(c: String) -> void:
	if c == "noshadow":
		_sun.shadow_enabled = false
	elif c == "half" or c == "quarter" or c == "range30":
		for m: MultiMeshInstance3D in _w.find_children("*", "MultiMeshInstance3D", true, false):
			if m.multimesh.mesh == null or m.multimesh.instance_count < 50:
				continue
			if c == "range30":
				m.visibility_range_end = 30.0 + 36.0
			else:
				m.multimesh.visible_instance_count = int(m.multimesh.instance_count * (0.5 if c == "half" else 0.25))
	elif c == "res50":
		get_viewport().scaling_3d_scale = 0.5
	elif c == "msaa0":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	elif c == "novp":
		for v: SubViewport in _w.find_children("*", "SubViewport", true, false):
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif c == "nocover":
		for m: MultiMeshInstance3D in _w.find_children("*", "MultiMeshInstance3D", true, false):
			m.visible = false
	elif c == "nonpcmesh":
		for v: SubViewport in _w.find_children("*", "SubViewport", true, false):
			for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
				if not (mi.mesh is QuadMesh):
					mi.visible = false
	elif c == "notier":
		_tier(false)
	elif c == "inkonly":
		_w.set("_prop_end", 0.0)
		_tier(true)
	elif c.begins_with("prop"):
		_w.set("_prop_end", float(c.trim_prefix("prop")))
		_tier(true)
	elif c == "shadow60":
		_sun.directional_shadow_max_distance = 55.0
	elif c == "lod3":
		get_viewport().mesh_lod_threshold = 3.0
	elif c == "ao":
		_env.ssao_enabled = true
	elif c != "none":
		if c == "allnotier":
			_tier(false)
		elif c == "allink":
			_w.set("_prop_end", 0.0)
			_tier(true)
		var all := c.begins_with("all")
		var a := Look3DAtmosphere.new()
		a.anime_sky = all or c == "sky"
		a.toon_water = all or c == "water"
		a.gradient_fog = all or c == "fog"
		a.paper_overlay = all or c == "paper"
		a.cloud_shadows = c == "clouds"
		for mi: MeshInstance3D in _w.find_children("*", "MeshInstance3D", true, false):
			_water0[mi] = mi.material_override
		_atmo = a
		_w.add_child(a)


func _tier(on: bool) -> void:
	for ch: Dictionary in (_w.get("_chunks") as Dictionary).values():
		if ch["state"] == "ready":
			_w.call("_set_far_tier", ch["node"], on)


func _census() -> void:
	var vps := _w.find_children("*", "SubViewport", true, false)
	var tris := 0
	var skins := 0
	var sizes := {}
	for v: SubViewport in vps:
		sizes[v.size] = int(sizes.get(v.size, 0)) + 1
		var t := 0
		for mi: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh and mi.visible and not (mi is Node and mi.mesh is QuadMesh):
				for si in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(si)
					if arr.size() > 12 and arr[Mesh.ARRAY_INDEX] != null:
						t += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					elif arr[Mesh.ARRAY_VERTEX] != null:
						t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		tris += t
		print("CENSUS vp %s size %s tris %d" % [v.get_parent().name if v.get_parent() else "?", v.size, t])
	var mm := _w.find_children("*", "MultiMeshInstance3D", true, false)
	var inst := 0
	for m: MultiMeshInstance3D in mm:
		inst += m.multimesh.visible_instance_count if m.multimesh.visible_instance_count >= 0 else m.multimesh.instance_count
	print("CENSUS viewports %d total npc tris %d | multimeshes %d instances %d | sizes %s" % [vps.size(), tris, mm.size(), inst, sizes])


func _clear(c: String) -> void:
	if c == "half" or c == "quarter" or c == "range30":
		for m: MultiMeshInstance3D in _w.find_children("*", "MultiMeshInstance3D", true, false):
			m.multimesh.visible_instance_count = -1
			if c == "range30":
				m.visibility_range_end = 42.0 + 36.0
	get_viewport().scaling_3d_scale = 1.0
	if c == "novp":
		for v: SubViewport in _w.find_children("*", "SubViewport", true, false):
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if c == "nocover":
		for m: MultiMeshInstance3D in _w.find_children("*", "MultiMeshInstance3D", true, false):
			m.visible = true
	if c == "nonpcmesh":
		for mi: MeshInstance3D in _w.find_children("*", "MeshInstance3D", true, false):
			mi.visible = true
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 80.0
	get_viewport().mesh_lod_threshold = 1.0
	if c == "notier" or c == "inkonly" or c.begins_with("prop") or c == "allnotier" or c == "allink":
		_w.set("_prop_end", 0.0)
		_tier(true)
	_env.ssao_enabled = false
	if _atmo == null:
		return
	var cam: Camera3D = _w.get("_cam")
	for n in cam.get_children():
		n.free()
	var dressed := {}
	for mi: Variant in _water0:
		if is_instance_valid(mi) and mi.material_override != _water0[mi]:
			dressed[mi] = _water0[mi]
			mi.material_override = _water0[mi]
	_water0 = dressed
	_atmo.free()
	_atmo = null
	_env.sky.sky_material = _sky0
	_env.fog_enabled = true
