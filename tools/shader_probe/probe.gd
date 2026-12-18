extends Node
## Shader-shortlist probe (THE-180 look pass). Not loaded by the game. Builds one small 3D test world, applies ONE
## candidate shader to the part of it that category is about, waits a few frames and saves a screenshot.
##   godot --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 960x540 \
##         res://tools/shader_probe/probe.tscn -- --cat=water --shader=res://tools/shader_probe/cand/x.gdshader --out=/tmp/x.png
## cat: base | wind | water | sky | fog | paper | cloudshadow.  Sampler uniforms with no hint get a seamless noise texture.

const KIT := "res://assets/fancy_world/models/"
var args := {}
var world := Node3D.new()
var cam := Camera3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var water_mat: Material = null


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var cat: String = args.get("cat", "base")
	var shader_path: String = args.get("shader", "")
	var sh: Shader = load(shader_path) if shader_path != "" else null
	var mat: ShaderMaterial = null
	if sh != null:
		mat = ShaderMaterial.new()
		mat.shader = sh
		_fill_defaults(mat)
		for k: String in args:
			if k.begins_with("p_"):
				if String(args[k]).begins_with("grad:"):
					var cs := String(args[k]).substr(5).split("|")
					var g := Gradient.new()
					g.colors = PackedColorArray([Color(cs[0]), Color(cs[1])])
					var gt := GradientTexture1D.new()
					gt.gradient = g
					mat.set_shader_parameter(k.substr(2), gt)
				else:
					mat.set_shader_parameter(k.substr(2), str_to_var(args[k]))
	add_child(world)
	_build_world(cat, mat)
	var frames: int = int(args.get("frames", "40"))
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var first := img
	if cat == "wind":
		for i in 25:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		img = get_viewport().get_texture().get_image()
		var diff := 0
		for y in range(0, img.get_height(), 2):
			for x in range(0, img.get_width(), 2):
				if first.get_pixel(x, y).is_equal_approx(img.get_pixel(x, y)) == false:
					diff += 1
		print("PROBE_WIND_CHANGED_PIXELS ", diff)
	img.save_png(String(args.get("out", "/tmp/probe.png")))
	print("PROBE_DONE ", cat, " ", shader_path)
	get_tree().quit()


func _fill_defaults(mat: ShaderMaterial) -> void:
	for u: Dictionary in mat.shader.get_shader_uniform_list():
		if u.type != TYPE_OBJECT:
			continue
		var nm: String = u.name
		if mat.get_shader_parameter(nm) != null:
			continue
		var hint_str: String = u.get("hint_string", "")
		if hint_str != "Texture2D" and hint_str != "":
			continue
		if int(u.get("hint", 0)) == PROPERTY_HINT_RESOURCE_TYPE and (nm.contains("depth") or nm.contains("screen") or nm.to_lower().contains("depth_tex")):
			continue
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		n.fractal_octaves = 4
		var t := NoiseTexture2D.new()
		t.noise = n
		t.seamless = true
		t.width = 256
		t.height = 256
		t.as_normal_map = nm.to_lower().contains("nor") or nm.to_lower().contains("normal")
		mat.set_shader_parameter(nm, t)


func _mesh(shape: Mesh, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	var sm := StandardMaterial3D.new()
	sm.albedo_color = col
	sm.roughness = 1.0
	m.material_override = sm
	m.position = pos
	world.add_child(m)
	return m


func _box(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, pos, col)


func _kit(name: String, pos: Vector3, rot_y: float, scale_f: float, mat: ShaderMaterial) -> Node3D:
	var n: Node3D = load(KIT + name + ".glb").instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * scale_f
	world.add_child(n)
	# The Nature Kit's own colormap isn't in the repo, so each kind gets a flat colour texture instead.
	var col := Color(0.18, 0.45, 0.16)
	if name.begins_with("flower_red"):
		col = Color(0.85, 0.2, 0.25)
	elif name.begins_with("flower_yellow"):
		col = Color(0.95, 0.8, 0.2)
	elif name.begins_with("rock") or name.begins_with("lily"):
		col = Color(0.5, 0.5, 0.52) if name.begins_with("rock") else Color(0.3, 0.6, 0.3)
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(col)
	var cmap: Texture2D = ImageTexture.create_from_image(img)
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for s in m3.mesh.get_surface_count():
			if mat != null:
				var own := mat.duplicate() as ShaderMaterial
				for pn in ["tex", "texture_albedo", "albedo_texture", "albedo_tex", "colormap", "color_ramp"]:
					if _has_param(own.shader, pn):
						own.set_shader_parameter(pn, cmap)
				m3.set_surface_override_material(s, own)
			else:
				var sm := StandardMaterial3D.new()
				sm.albedo_texture = cmap
				sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				sm.roughness = 1.0
				m3.set_surface_override_material(s, sm)
	return n


func _has_param(sh: Shader, nm: String) -> bool:
	for u: Dictionary in sh.get_shader_uniform_list():
		if u.name == nm:
			return true
	return false


func _build_world(cat: String, mat: ShaderMaterial) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.78)
	sky_mat.sky_horizon_color = Color(0.97, 0.80, 0.62)
	sky_mat.ground_horizon_color = Color(0.97, 0.80, 0.62)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	if cat == "sky" and mat != null:
		sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	if args.has("envfog"):
		env.fog_enabled = true
		env.fog_light_color = Color(0.93, 0.85, 0.72)
		env.fog_density = float(args["envfog"])
		env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	sun.rotation_degrees = Vector3(-38, -52, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	world.add_child(sun)
	# Ground with a pond hole (x 0..5, z -1..3), pond floor at y -0.8.
	var grass := Color(0.36, 0.56, 0.2)
	_box(Vector3(200, 1, 400), Vector3(-100, -0.5, -100), grass)
	_box(Vector3(200, 1, 400), Vector3(105, -0.5, -100), grass)
	_box(Vector3(5, 1, 400), Vector3(2.5, -0.5, -201), grass)
	_box(Vector3(5, 1, 100), Vector3(2.5, -0.5, 53), grass)
	_box(Vector3(5, 0.2, 4), Vector3(2.5, -0.9, 1), Color(0.55, 0.47, 0.32))
	# Water plane just under the bank top.
	var wp := PlaneMesh.new()
	wp.size = Vector2(5, 4)
	wp.subdivide_width = 16
	wp.subdivide_depth = 16
	var wi := MeshInstance3D.new()
	wi.mesh = wp
	wi.position = Vector3(2.5, -0.2, 1)
	if cat == "water" and mat != null:
		wi.material_override = mat
	else:
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.2, 0.5, 0.6, 0.85)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wi.material_override = wm
	world.add_child(wi)
	var wm_for: ShaderMaterial = mat if cat == "wind" else null
	# Props (Kenney Nature Kit)
	_kit("tree_default", Vector3(-4, 0, -2), 0.3, 1.6, wm_for)
	_kit("tree_oak", Vector3(-7.5, 0, -5), 1.0, 1.6, wm_for)
	_kit("tree_pineTallA", Vector3(8, 0, -4), 0.0, 1.6, wm_for)
	_kit("tree_fat", Vector3(-1.5, 0, -6), 0.5, 1.5, wm_for)
	for p: Vector3 in [Vector3(-2.2, 0, 1.0), Vector3(-0.8, 0, 0.2), Vector3(0.0, 0, 3.8), Vector3(5.8, 0, 3.4), Vector3(6.4, 0, -0.5), Vector3(-3.5, 0, 3.6), Vector3(-5.5, 0, 0.5)]:
		_kit("grass_large", p, p.x * 3.0, 1.6, wm_for)
	_kit("flower_yellowA", Vector3(-1.3, 0, 2.6), 0.0, 1.6, wm_for)
	_kit("flower_redA", Vector3(-0.2, 0, 2.2), 0.0, 1.6, wm_for)
	_kit("plant_bushLarge", Vector3(6.8, 0, 1.6), 0.4, 1.5, wm_for)
	_kit("rock_largeA", Vector3(0.0, 0, -0.2), 0.0, 1.2, null)
	_kit("lily_large", Vector3(2.6, -0.18, 1.2), 0.0, 1.4, null)
	# Pip stand-in
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.0
	_mesh(cap, Vector3(-1.2, 0.5, 1.6), Color(0.95, 0.55, 0.2))
	# Camera, like the overworld's (fov 52, high angle)
	cam.fov = 52.0
	cam.far = 240.0 if cat != "fog" else 400.0
	cam.position = Vector3(1.0, 5.2, 8.5)
	world.add_child(cam)
	var look := Vector3(2.0, 0.6, -0.5)
	if cat == "sky":
		look = Vector3(2.0, 3.2, -10.0)
	cam.look_at(look, Vector3.UP)
	if cat == "fog":
		_far_scene()
	if cat == "fog" and mat != null:
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		var qi := MeshInstance3D.new()
		qi.mesh = q
		qi.material_override = mat
		qi.extra_cull_margin = 16384.0
		qi.position = Vector3(0, 0, -1)
		cam.add_child(qi)
	if cat == "paper" and mat != null:
		var cl := CanvasLayer.new()
		var cr := ColorRect.new()
		cr.material = mat
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		cl.add_child(cr)
		add_child(cl)
	if cat == "cloudshadow" and mat != null:
		# the candidate computes cloud shade in light(); lay it over the ground as a second skin.
		var gi := MeshInstance3D.new()
		var gp := PlaneMesh.new()
		gp.size = Vector2(60, 60)
		gi.mesh = gp
		gi.position = Vector3(0, 0.01, 0)
		gi.material_override = mat
		world.add_child(gi)


func _far_scene() -> void:
	# a row of trees receding into the distance, so depth fog has something to eat
	for i in 14:
		var z := -10.0 - float(i) * 9.0
		_kit("tree_pineTallA", Vector3(-9.0 + float(i % 3) * 7.0, 0, z), float(i), 2.0, null)
		_kit("tree_oak", Vector3(9.0 - float(i % 2) * 6.0, 0, z - 4.0), float(i), 2.0, null)
	var far := _box(Vector3(400, 1, 400), Vector3(0, -0.6, -200), Color(0.30, 0.5, 0.2))
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
