extends Node3D
## The grass by itself, in seconds: Pip (a post) walks across and lets one off. One sheet of pictures, for tuning the look (THE-323).
##   xvfb-run -a godot --resolution 640x360 --path . res://tools/grass_probe/bench.tscn -- --out=<file.jpg> [--reeds]

const DT := 1.0 / 30.0
const FARTS_AT := 2.0
var _town: Node


func _ready() -> void:
	var out := "bench.jpg"
	var reeds := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		reeds = reeds or a == "--reeds"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("9cc4dc")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b8c8d8")
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(-1.5, 4.5, 7.5), Vector3(-1.5, 0.3, 0.5))
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(40, 40)
	_town = (load("res://scripts/district_3d.gd") as GDScript).new()
	var turf: ShaderMaterial = _town.call("_turfed", _town.call("_mat", 2, _town.get("GRASS_A"), _town.get("GRASS_B")))
	ground.material_override = turf
	add_child(ground)
	var post := MeshInstance3D.new()
	post.mesh = CapsuleMesh.new()
	(post.mesh as CapsuleMesh).radius = 0.35
	(post.mesh as CapsuleMesh).height = 1.5
	add_child(post)
	var mesh := _reed() if reeds else _tuft()
	var mat := mesh.surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("bends", 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = reeds
	mm.mesh = mesh
	mm.instance_count = 260 if reeds else 1200
	for i in mm.instance_count:
		var s := rng.randf_range(0.9, 1.6) if reeds else rng.randf_range(0.7, 1.2)
		mm.set_instance_transform(i, Transform3D((Basis() if reeds else Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3.ONE * s),
				Vector3(rng.randf_range(-10, 10), 0, rng.randf_range(-10, 7))))
		if reeds:
			mm.set_instance_color(i, Color(1, 1, 1, rng.randf()))
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = mm
	add_child(plants)
	var stir := GrassStir.new()
	var at := [Vector3(-5, 0, 1)]
	stir.pip_at = func() -> Vector3: return at[0]
	stir.mats.append(mat)
	stir.mats.append(turf)
	stir.set_process(false)
	add_child(stir)
	var shots: Array[Image] = []
	var t := 0.0
	for want: float in [0.0, 0.7, 1.9, 2.1, 2.25, 2.6, 3.2, 3.7, 4.0, 4.4, 5.0, 6.2]:
		while t < want:
			t += DT
			if t < 1.8:
				at[0] += Vector3(3.2 * DT, 0, 0)
			if t >= FARTS_AT and t - DT < FARTS_AT:
				stir.blast(at[0], Vector2(-1, 0))
			stir._process(DT)
		post.position = at[0] + Vector3(0, 0.75, 0)
		for i in 2:
			await get_tree().process_frame
		shots.append(get_viewport().get_texture().get_image())
	var size := shots[0].get_size()
	var sheet := Image.create(size.x * 3, size.y * 4, false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % 3, i / 3) * size)
	sheet.save_jpg(out, 0.85)
	_town.free()
	get_tree().quit()


func _tuft() -> Mesh:
	return _town.call("_clump_mesh", 1)


func _reed() -> Mesh:
	var tex := load(PrologueOverworld.CARDS % "reeds") as Texture2D
	var quad := QuadMesh.new()
	quad.size = Vector2(tex.get_width() / float(tex.get_height()), 1.0)
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = PrologueOverworld.CARD
	mat.set_shader_parameter("card", tex)
	quad.material = mat
	return quad
