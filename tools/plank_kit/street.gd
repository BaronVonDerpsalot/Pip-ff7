extends Node3D
## A corner of Tidesend put together from the plank kit, to judge the houses where they'd stand. Not part of the game.
## python3 tools/plank_kit/build.py street --out=/tmp/k, then
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 1920x1080 res://tools/plank_kit/street.tscn -- --dir=/tmp/k --out=/tmp/street.png [--view=street|boats]

const HAZE := Color("dfe3cf")
const VIEWS := {
	"street": [Vector3(1.0, 9.5, 29.0), Vector3(-0.3, 2.4, -3.0), 40.0],
	"boats": [Vector3(-4.4, 2.5, 4.4), Vector3(-4.0, 3.3, -8.0), 66.0],
}
## model, place (y is where its feet stand; the water is at 0, the land at 0.7), turn
const PLACES := [
	["s_two", Vector3(-14.4, 0.7, -8.0), 22.0], ["s_shop", Vector3(-8.4, 0.7, -7.2), 12.0], ["s_lookout", Vector3(-2.2, 0.7, -9.6), 6.0],
	["s_corner", Vector3(4.2, 0.7, -8.0), -10.0], ["s_row", Vector3(13.0, 0.7, -7.6), -20.0], ["s_grand", Vector3(3.2, 0.7, -19.0), -4.0],
	["s_shack", Vector3(-9.5, 0.7, -17.0), 14.0], ["s_privy", Vector3(-12.4, 0.7, -9.6), 30.0],
	["s_boathouse", Vector3(-15.6, -0.6, 2.6), 40.0], ["s_winch", Vector3(15.2, -0.6, 2.4), -34.0], ["s_hut", Vector3(6.2, -0.6, 1.4), -18.0],
	["s_boat", Vector3(-7.0, -0.35, 7.6), 12.0], ["s_boat2", Vector3(7.6, -0.35, 9.6), -10.0],
	["jetty", Vector3(-1.2, 0.9, 1.4), 0.0], ["jetty", Vector3(-1.2, 0.9, 5.4), 3.0], ["skiff", Vector3(1.2, -0.14, 7.0), 70.0],
	["lamp_post", Vector3(-0.1, 0.85, 7.0), 0.0], ["signpost", Vector3(-2.5, 0.8, 4.4), 14.0], ["crab_pot", Vector3(-1.4, 0.95, 6.4), 20.0],
	["barrel", Vector3(-1.6, 0.95, 2.2), 0.0], ["crate", Vector3(-4.9, 0.7, -3.4), 20.0], ["barrel", Vector3(-4.0, 0.7, -3.7), 70.0],
	["lamp_post", Vector3(8.4, 1.4, -3.2), 160.0],
]

var _dir := "/tmp/plank_kit"
var _look: Node3D


func _ready() -> void:
	var out := "/tmp/street.png"
	var view := "street"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			_dir = a.substr(6)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--view="):
			view = a.substr(7)
	_look = load("res://scripts/market_square_3d.gd").new()   # for its toon fill, ink, grass and water; never put in the tree
	for p: Array in PLACES:
		_put(p[0], p[1], p[2])
	_slab(Vector2(240, 240), Vector3(0, 0, 0), _look._mat(6, Color("6d8a78"), Color("7a9684")))
	_slab(Vector2(240, 120), Vector3(0, 0.7, -62.0), _look._mat(2, Color("5f7f3a"), Color("71903f")))
	var bank := BoxMesh.new()
	bank.size = Vector3(240, 1.2, 0.5)
	_solid(bank, Vector3(0, 0.08, -2.1), _look._mat(0, Color("6d5a45"), Color("6d5a45")))
	var cam := Camera3D.new()
	cam.fov = VIEWS[view][2]
	add_child(cam)
	cam.look_at_from_position(VIEWS[view][0], VIEWS[view][1])
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 34, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = HAZE
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("f3ecf0")
	env.environment.ambient_light_energy = 0.44
	env.environment.fog_enabled = true
	env.environment.fog_mode = Environment.FOG_MODE_DEPTH
	env.environment.fog_light_color = HAZE
	env.environment.fog_depth_begin = 30.0
	env.environment.fog_depth_end = 95.0
	add_child(env)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	_look.free()
	get_tree().quit()


func _slab(size: Vector2, pos: Vector3, mat: Material) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	_solid(plane, pos, mat)


func _solid(mesh: Mesh, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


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
	_look._dress(node, Color.WHITE, 0.028, 0.0)
