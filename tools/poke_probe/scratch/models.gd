extends Node3D
## The bare models the pokes are built on, side by side, with their boxes printed. -- --out=<png>
func _ready() -> void:
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("8fb0c0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color.WHITE; env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 0.5, 0); add_child(sun)
	var ids := ["dumpling_cart", "registration_desk", "festival_drum", "stone_frog", "bench", "zorb_mushroom", "zorb_bale", "zorb_sheep", "zorb_sheep_loaf", "sym_mushroom"]
	for i in ids.size():
		var n := (load("res://assets/new_models/%s.glb" % ids[i]) as PackedScene).instantiate() as Node3D
		add_child(n)
		var box := AABB(); var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := mi.transform * mi.get_aabb()
			box = b if first else box.merge(b); first = false
		var s := 1.8 / maxf(box.size.y, maxf(box.size.x, box.size.z))
		n.scale *= s
		n.position = Vector3((i % 5) * 2.4 - 4.8, 2.4 - 2.6 * (i / 5), 0) - box.position * s * Vector3(0, 1, 0)
		print("BOX ", ids[i], " ", box)
	var pip := (load("res://assets/pip/pip_live.glb") if ResourceLoader.exists("res://assets/pip/pip_live.glb") else null) as PackedScene
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 3.4, 9.5); cam.look_at(Vector3(0, 1.9, 0)); cam.fov = 45
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
