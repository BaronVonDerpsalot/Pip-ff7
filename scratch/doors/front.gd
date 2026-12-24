extends SceneTree
## Front (+Z) view of each door building, with a grid every 0.1 model units (origin: middle of the footprint, on the ground).
## godot --path . -s scratch/doors/front.gd -- --out=/tmp/front --names=sweet_shop,store

func _init() -> void:
	_run()


func _run() -> void:
	var out := "/tmp/front"
	var names := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--names="): names = a.substr(8).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	for raw in names:
		var n := raw.get_slice("@", 0)   # name@degrees turns the model first
		var turn := float(raw.get_slice("@", 1)) if raw.contains("@") else 0.0
		var vp := SubViewport.new()
		vp.size = Vector2i(720, 720)
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.8, 0.85, 0.9)
		vp.add_child(env)
		var inst := (load("res://assets/houses/doors/%s.glb" % n) as PackedScene).instantiate() as Node3D
		vp.add_child(inst)
		var box := AABB()
		var front := AABB()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			box = mi.get_aabb() if box.size == Vector3.ZERO else box.merge(mi.get_aabb())
			for s in mi.mesh.get_surface_count():
				var m := StandardMaterial3D.new()
				var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
				if src: m.albedo_texture = src.albedo_texture
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mi.set_surface_override_material(s, m)
		var c := box.get_center()
		inst.position = Vector3(-c.x, -box.position.y, -c.z)
		var spin := Node3D.new()
		vp.remove_child(inst)
		spin.add_child(inst)
		spin.rotation_degrees.y = turn
		vp.add_child(spin)
		print(n, " size ", box.size)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.2
		vp.add_child(cam)
		cam.position = Vector3(0, 0.5, 5.0)
		for i in 5:
			await process_frame
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		# grid: x from -0.6 to 0.6, y from -0.1 to 1.1
		for k in range(-5, 11):
			var px := int(360.0 + k * 60.0)
			if px >= 0 and px < 720:
				for y in 720:
					if y % 6 < 2: img.set_pixel(px, y, Color(0.9, 0, 0.9) if k == 0 else Color(0.3, 0.3, 0.8))
			var py := int(360.0 - (k * 0.1 - 0.5) * 600.0)
			if py >= 0 and py < 720:
				for x in 720:
					if x % 6 < 2: img.set_pixel(x, py, Color(0.9, 0, 0.9) if k == 0 else Color(0.3, 0.3, 0.8))
		img.save_png("%s/%s.png" % [out, raw])
		vp.queue_free()
	quit()
