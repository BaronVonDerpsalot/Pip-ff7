extends Node3D
## Photographs .glb files next to each other as the game draws a building (its toon fill and ink lines), with no import,
## so a cut or a new model can be judged beside the old one. One row a file group, one column a file.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1600x900 res://tools/art3d/side_by_side.tscn -- --out=/tmp/s.png [--cols=3] [--yaw=35] [--wires] a.glb b.glb ...

const STEP := 10.0


func _ready() -> void:
	var out := "/tmp/side_by_side.png"
	var cols := 0
	var yaw := 35.0
	var files: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--cols="):
			cols = a.substr(7).to_int()
		elif a.begins_with("--yaw="):
			yaw = a.substr(6).to_float()
		elif not a.begins_with("--"):
			files.append(a)
	if cols == 0:
		cols = files.size()
	if "--wires" in OS.get_cmdline_user_args():
		RenderingServer.set_debug_generate_wireframes(true)
		get_viewport().debug_draw = Viewport.DEBUG_DRAW_WIREFRAME
	var look: Node3D = load("res://scripts/market_square_3d.gd").new()   # for its toon fill and ink; never put in the tree, so it builds nothing
	var rows := ceili(float(files.size()) / cols)
	for i in files.size():
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(files[i]), state) != OK:
			push_error("can't read " + files[i])
			continue
		var model := doc.generate_scene(state) as Node3D
		var hold := Node3D.new()
		add_child(hold)
		hold.add_child(model)
		var box: AABB = look._aabb(model, Transform3D.IDENTITY)
		var s := 7.0 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		look._dress(model, Color.WHITE, 0.04, 0.0)
		model.scale = Vector3.ONE * s
		model.position = -box.get_center() * s
		hold.rotation_degrees.y = yaw
		hold.position = Vector3((i % cols) * STEP, -floorf(float(i) / cols) * STEP * 0.85, 0.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var size := get_viewport().get_visible_rect().size
	cam.size = maxf(rows * STEP * 0.85, cols * STEP * size.y / size.x)
	add_child(cam)
	cam.rotation_degrees.x = -12.0
	cam.position = Vector3((cols - 1) * STEP / 2.0, -(rows - 1) * STEP * 0.425, 0.0) + cam.basis.z * 40.0
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 25, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8f9a9f")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	look.free()
	get_tree().quit()
