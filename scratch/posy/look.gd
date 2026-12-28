extends Node3D
## Pictures of the cart and of Pip in everything: look.tscn -- <dir>
func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	get_window().size = Vector2i(1500, 1000)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("9fb7b0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.6, 0); add_child(sun)
	var cam := Camera3D.new(); cam.fov = 35; add_child(cam)
	var cart := TadKit.make("cart", 0.012, "res://assets/houses/posy/"); add_child(cart)
	for v: Array in [["cart_a", Vector3(-2.5, 1.8, 5.5)], ["cart_b", Vector3(5.0, 2.6, 3.8)]]:
		cam.look_at_from_position(v[1], Vector3(0.2, 1.1, 0))
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir + "/" + v[0] + ".png")
	cart.visible = false
	var ids := ["tea_cosy", "saucepan_hat", "duck_hat", "magnificent_hat", "bow_tie", "ice_cream"]
	var x := 0
	for id: String in ids:
		var m: Node3D
		if PipWear.place_of(id) != "":
			m = (load("res://assets/pip/live3d/pip_live.glb") as PackedScene).instantiate() as Node3D
			add_child(m)
			PipWear.trying = {PipWear.place_of(id): id}
			PipHat.dress(m)
			for w in m.find_children("*", "PipWear", true, false): w.set_process(false)
			for w in m.find_children("*", "BoneAttachment3D", true, false): w.set_process(false)
		else:
			m = Node3D.new(); add_child(m)
			for k in 2:
				var it := PipWear.model_of(["ice_lolly", "ice_cream"][k]); it.scale = Vector3.ONE * 3; it.position = Vector3(k * 1.4 - 0.7, 2, 0); m.add_child(it)
		m.position = Vector3((x % 3) * 4.2 - 4.2, -(x / 3) * 7.0, 0)
		x += 1
	for v: Array in [["wear_front", 0.35], ["wear_side", -1.1]]:
		for c in get_children():
			if c is Node3D and not c is Camera3D and not c is DirectionalLight3D and c != cart: (c as Node3D).rotation.y = v[1]
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 14.5
		cam.look_at_from_position(Vector3(0, 0.0, 30), Vector3(0, -0.4, 0))
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dir + "/" + v[0] + ".png")
	get_tree().quit()
