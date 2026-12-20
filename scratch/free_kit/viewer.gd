extends SceneTree
const KH := preload("res://scripts/kit_house.gd")
## Renders kit houses side by side. Run: xvfb-run -a godot --path . -s scratch/free_kit/viewer.gd -- out.png
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var root_ := Node3D.new()
	get_root().add_child(root_)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	root_.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("a9d3e8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	root_.add_child(env)
	var cols := [Color("3f8f78"), Color("d6c9a0"), Color("4a9a6a")]
	var specs := [[3, 3, 1, 0], [3, 3, 2, 1], [4, 3, 1, 2], [2, 3, 2, 3]]
	var x := 0.0
	for s in specs:
		var mesh := KH.build(s[0], s[1], s[2], s[3])
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mats := [Color("3f8f78"), Color("b5683a"), Color("5a3a28"), Color("8d8576"), Color("2a2a30"), Color("3f8f78")]
		for i in 6:
			var m := StandardMaterial3D.new()
			m.albedo_color = mats[i]
			if i == 0:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color.RED if args.size() > 2 else m.albedo_color
			mi.set_surface_override_material(i, m)
		mi.position = Vector3(x, 0, 0)
		root_.add_child(mi)
		print("house ", s, " aabb ", mesh.get_aabb(), " surfaces ", mesh.get_surface_count())
		x += 12.0
	var cam := Camera3D.new()
	root_.add_child(cam)
	cam.look_at_from_position(Vector3(18, 9, 30), Vector3(18, 3, 0))
	if args.size() > 1:
		cam.look_at_from_position(Vector3(24 + 10, 6, 14), Vector3(24, 3.5, 0))
	cam.fov = 55
	await create_timer(0.5).timeout
	await process_frame
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/view.png")
	quit()
