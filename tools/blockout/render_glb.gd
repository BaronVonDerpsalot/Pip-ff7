extends SceneTree
## Render one GLB on a plain background: godot --path . -s res://tools/blockout/render_glb.gd -- <model.glb> <out.png> [--size 1024]
## Needs a window (xvfb). Used to get a 3D character render for the painting tests (depth and edges are taken from it afterwards).
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var size := 1024
	if args.has("--size"): size = int(args[args.find("--size") + 1])
	var sv := SubViewport.new()
	sv.size = Vector2i(size, size)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var gltf := GLTFDocument.new()
	var st := GLTFState.new()
	if gltf.append_from_file(ProjectSettings.globalize_path(args[0]) if args[0].begins_with("res://") else args[0], st) != OK:
		push_error("cannot load " + args[0]); quit(1); return
	var model := gltf.generate_scene(st)
	sv.add_child(model)
	var box := AABB()
	var first := true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var c := box.get_center()
	var r := maxf(box.size.y, box.size.x) * 0.5
	var cam := Camera3D.new()
	cam.fov = 30.0
	sv.add_child(cam)
	cam.look_at_from_position(c + Vector3(r * 0.9, r * 0.25, r * 3.6), c, Vector3.UP)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.82, 0.86, 0.78)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.7)
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sv.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.8, -0.5))
	for i in 6: await process_frame
	sv.get_texture().get_image().save_png(args[1])
	quit()
