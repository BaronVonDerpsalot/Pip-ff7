extends Node
## THE-227: ground cover alternatives, tried in the real Wickwater look at fixed meadow spots, each timed and shot.
## godot --path . --resolution 1920x1080 res://scratch/groundcover/cover_alt.tscn -- --no-crash-log --nocap --quality=medium --kenney=<dir> --shots=<dir>
## Third-party code in this folder: gennai_blades.gdshader (MIT) and parallax_turf.gdshader (CC0, adapted to world space).

const WARM := 30
const FRAMES := 120
const RADIUS := 40.0
const CELL := 10.0
var _w: Node
var _args := {}
var _made: Node3D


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
	await get_tree().create_timer(2.0).timeout
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	var spots: Array[Vector2] = [Vector2(-146.97, 243.0), Vector2(-110.97, 273.0)]
	var variants := ["none", "now20", "full", "restyled", "clumps", "clumps_flowers", "turf", "turf_clumps", "kenney"]
	var res := {}
	for pass_i in 2:
		for si in spots.size():
			await _stand(spots[si])
			for v: String in variants:
				_build(v, spots[si])
				await _measure(res, "%d %s" % [si, v])
				if pass_i == 0 and _args.has("shots"):
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(String(_args["shots"]).path_join("s%d_%s.png" % [si, v]))
				_unbuild(v)
	for k: String in res:
		var e: Dictionary = res[k]
		var n: float = e["n"]
		print("R %s | frame %.2f ms | gpu %.2f ms | draws %.0f | ktris %.0f" % [k, e["ms"] / n, e["gpu"] / n, e["draws"] / n, e["tris"] / n / 1000.0])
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


func _build(v: String, centre: Vector2) -> void:
	var holder: Node3D = _w.get("_tuft_holder")
	_made = Node3D.new()
	add_child(_made)
	var kit := v == "now20" or v == "full"
	_w.set("cover_density", 0.2 if v == "now20" else 1.0)
	var blob: Mesh = _w.get("_blob_mesh")
	for n: Node in holder.get_children():
		if n is MultiMeshInstance3D:
			(n as Node3D).visible = kit
		elif n.is_in_group(&"grass_jam"):
			(n as Node3D).visible = false
	match v:
		"restyled":
			# the same kit, tuned: short grass only, smaller, tinted toward the ground, a few small flowers
			_scatter(centre, 1.6, [_kit("Grass_Common_Short", Color(0.85, 1.0, 0.6)), _kit("Grass_Wispy_Short", Color(0.85, 1.0, 0.6))], 0.45, 0.7)
			_scatter(centre, 0.06, [_kit("Flower_3_Single", Color.WHITE), _kit("Clover_1", Color(0.85, 1.0, 0.7))], 0.35, 0.55)
		"clumps", "clumps_flowers":
			_scatter(centre, 2.2, [_clump(1), _clump(2)], 0.7, 1.2)
			if v == "clumps_flowers":
				_scatter(centre, 0.12, [_kit("Flower_3_Single", Color.WHITE), _kit("Flower_4_Group", Color.WHITE)], 0.3, 0.45)
		"turf", "turf_clumps":
			for n: Node in holder.get_children():
				if n is MeshInstance3D and not n.is_in_group(&"grass_jam"):
					n.set_meta("m0", (n as MeshInstance3D).material_override)
					(n as MeshInstance3D).material_override = _turf()
			if v == "turf_clumps":
				_scatter(centre, 0.7, [_clump(1), _clump(2)], 0.6, 1.0)
				_scatter(centre, 0.05, [_kit("Flower_3_Single", Color.WHITE)], 0.3, 0.45)
		"kenney":
			var grass: Array = []
			for f: String in ["grass", "grass_large", "grass_leafs"]:
				grass.append(_green(_glb(f)))
			_scatter(centre, 0.8, grass, 0.9, 1.5)
			_scatter(centre, 0.1, [_glb("flower_redA"), _glb("flower_yellowB"), _glb("flower_purpleA"), _glb("plant_bushSmall")], 0.8, 1.3)


func _unbuild(v: String) -> void:
	if v.begins_with("turf"):
		for n: Node in (_w.get("_tuft_holder") as Node3D).get_children():
			if n.has_meta("m0"):
				(n as MeshInstance3D).material_override = n.get_meta("m0")
				n.remove_meta("m0")
	_made.free()


## `per_m2` plants per square metre at full grass density, in CELL sized MultiMeshes so the view culls them.
func _scatter(centre: Vector2, per_m2: float, meshes: Array, smin: float, smax: float) -> void:
	var terrain: Object = _w.get("_terrain")
	var paving: Dictionary = _w.call("_paving_radii")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var half := int(ceil(RADIUS / CELL))
	for cx in range(-half, half):
		for cz in range(-half, half):
			var o := centre + Vector2(cx, cz) * CELL
			var lists: Array = []
			for m in meshes.size():
				lists.append([])
			for i in int(per_m2 * CELL * CELL):
				var p := o + Vector2(rng.randf(), rng.randf()) * CELL
				if p.distance_to(centre) > RADIUS or rng.randf() > float(_w.call("_grass_density", p)) or float(terrain.call("dmin_paved", p, paving)) < 2.0:
					continue
				var sc := rng.randf_range(smin, smax)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
				(lists[rng.randi() % meshes.size()] as Array).append(Transform3D(b, Vector3(p.x, _w.call("_ground_y", p.x, p.y) - 0.02, p.y)))
			for m in meshes.size():
				var l: Array = lists[m]
				if l.is_empty() or meshes[m] == null:
					continue
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = meshes[m]
				mm.instance_count = l.size()
				for i in l.size():
					mm.set_instance_transform(i, l[i])
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.extra_cull_margin = 2.0
				_made.add_child(mmi)


func _kit(piece: String, tint: Color) -> Mesh:
	var src: Mesh = _w.call("_nature_mesh", piece)
	var mesh: Mesh = src.duplicate()
	for k in mesh.get_surface_count():
		var m := mesh.surface_get_material(k) as BaseMaterial3D
		if m != null:
			var d := m.duplicate() as BaseMaterial3D
			d.albedo_color = m.albedo_color * tint
			mesh.surface_set_material(k, d)
	return mesh


## A tuft of 9 curved blades as one mesh, shaded by the gennai blade shader.
func _clump(seed_: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var at := Vector3(rng.randf_range(-0.18, 0.18), 0.0, rng.randf_range(-0.18, 0.18))
		var yaw := Basis(Vector3.UP, rng.randf() * TAU)
		var h := rng.randf_range(0.25, 0.5)
		var lean := yaw * Vector3(0, 0, rng.randf_range(0.05, 0.18))
		var rows := 3
		for r in rows:
			var q: Array = []
			for y: int in [r, r + 1]:
				var f := float(y) / rows
				for x: float in [0.0, 1.0]:
					q.append([at + yaw * Vector3((x - 0.5) * 0.1, 0, 0) + Vector3(0, f * h, 0) + lean * f * f, Vector2(x, 1.0 - f)])
			for k: int in [0, 2, 1, 1, 2, 3]:
				st.set_uv(q[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k][0])
	var mesh := st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://scratch/groundcover/gennai_blades.gdshader")
	m.set_shader_parameter("blade_height", 0.4)
	m.set_shader_parameter("wind_strength", 0.16)
	m.set_shader_parameter("color_base", Color("3f6e26"))
	m.set_shader_parameter("color_tip", Color("a4c455"))
	mesh.surface_set_material(0, m)
	return mesh


## Kenney's plants are teal; give them the meadow's green.
func _green(mesh: Mesh) -> Mesh:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6f9e35")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in mesh.get_surface_count():
		mesh.surface_set_material(k, m)
	return mesh


func _turf() -> Material:
	var m := ShaderMaterial.new()
	m.shader = load("res://scratch/groundcover/parallax_turf.gdshader")
	var scales := {"noise_texture": [0.06, 1], "detail_noise_texture": [0.12, 2], "colour_noise_texture": [0.01, 3]}
	for k: String in scales:
		var noise := FastNoiseLite.new()
		noise.frequency = scales[k][0]
		noise.seed = scales[k][1]
		var t := NoiseTexture2D.new()
		t.noise = noise
		t.seamless = true
		t.generate_mipmaps = true
		t.width = 256
		t.height = 256
		m.set_shader_parameter(k, t)
	return m


func _glb(name_: String) -> Mesh:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(String(_args["kenney"]).path_join(name_ + ".glb"), state) != OK:
		push_error("kenney load failed " + name_)
		return null
	var root := doc.generate_scene(state)
	var mesh: Mesh = null
	for n: Node in root.find_children("*", "", true, false):
		if n is MeshInstance3D:
			mesh = (n as MeshInstance3D).mesh
			break
		if n is ImporterMeshInstance3D:
			mesh = (n as ImporterMeshInstance3D).mesh.get_mesh()
			break
	root.free()
	return mesh


func _measure(res: Dictionary, key: String) -> void:
	for i in WARM:
		await get_tree().process_frame
	if not res.has(key):
		res[key] = {"ms": 0.0, "n": 0.0, "gpu": 0.0, "draws": 0.0, "tris": 0.0}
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
		e["draws"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		e["tris"] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
