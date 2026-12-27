extends Node3D
## A corner of Tidesend put together from the plank kit, to judge the models where they'd stand. Not part of the game.
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1920x1080 res://tools/plank_kit/dock.tscn -- --dir=/tmp/k --out=/tmp/dock.png

var _dir := "/tmp/plank_kit"
var _look: Node3D


func _ready() -> void:
	var out := "/tmp/dock.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
		elif a.begins_with("--out="):
			out = a.substr(6)
	_look = load("res://scripts/market_square_3d.gd").new()   # for its toon fill, ink and water; never put in the tree
	# the water is at 0; decks are at 1.0. The shack's own deck is 1.55 above its feet.
	_put("shack", Vector3(-4.3, -0.55, -3.2), 32.0)
	_put("shack_teal", Vector3(5.6, -0.55, -6.2), -38.0)
	_put("shack_mustard", Vector3(-12.8, -0.55, -9.0), 44.0)
	_put("jetty", Vector3(1.2, 0.95, 0.4), 4.0)
	_put("jetty", Vector3(1.0, 0.95, -3.55), 0.0)
	_put("skiff", Vector3(4.4, -0.14, 1.6), 28.0)
	_put("skiff_coral", Vector3(-6.8, -0.14, 2.2), -160.0)
	_put("lamp_post", Vector3(2.35, 0.9, 1.9), 0.0)
	_put("signpost", Vector3(0.05, 0.9, 2.2), 12.0)
	_put("barrel", Vector3(0.75, 1.0, -1.0), 40.0)
	_put("crate", Vector3(1.55, 1.0, -1.9), 24.0)
	_put("crab_pot", Vector3(1.0, 1.0, 0.75), 10.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = _look._mat(6, Color("6f8878"), Color("7b9484"))
	add_child(water)
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.look_at_from_position(Vector3(3.6, 5.6, 17.0), Vector3(-0.4, 1.7, -1.5))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e6dfc4")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff6e6")
	env.environment.ambient_light_energy = 0.42
	env.environment.fog_enabled = true
	env.environment.fog_mode = Environment.FOG_MODE_DEPTH
	env.environment.fog_light_color = Color("e6dfc4")
	env.environment.fog_depth_begin = 24.0
	env.environment.fog_depth_end = 110.0
	add_child(env)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	_look.free()
	get_tree().quit()


func _put(model: String, pos: Vector3, yaw: float) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(_dir.path_join(model + ".glb"), state) != OK:
		push_error("can't read " + model)
		return
	var node := doc.generate_scene(state) as Node3D
	node.position = pos
	node.rotation_degrees.y = yaw
	add_child(node)
	_look._dress(node, Color.WHITE, 0.03, 0.0)
