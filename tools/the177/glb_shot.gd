extends SceneTree
## THE-177: render GLBs to PNGs for contact sheets.
## godot --path . --script tools/the177/glb_shot.gd -- out_dir in1.glb in2.glb ...   (needs a window, not --headless)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 640)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.5, 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.75)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -35, 0); sun.light_energy = 0.8; vp.add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam)
	await process_frame
	for i in range(1, args.size()):
		var path: String = args[i]
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		var buf := FileAccess.get_file_as_bytes(path)
		if doc.append_from_buffer(buf, "", st) != OK:
			push_error("load failed " + path); continue
		var node := doc.generate_scene(st)
		vp.add_child(node)
		var box := AABB(); var first := true
		var stack: Array = [node]
		var tris := 0
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children(): stack.append(c)
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				var b := mi.global_transform * mi.get_aabb()
				box = b if first else box.merge(b); first = false
				for s in range(mi.mesh.get_surface_count()):
					var arr := mi.mesh.surface_get_arrays(s)
					tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var c := box.get_center(); var r := box.size.length() * 0.62
		cam.position = c + Vector3(0.7, 0.45, 1.0).normalized() * r * 1.05
		cam.look_at(c)
		for f in 6: await process_frame
		vp.get_texture().get_image().save_png(out_dir.path_join(path.get_file().get_basename() + ".png"))
		print("shot ", path.get_file(), " tris=", tris)
		node.queue_free()
		await process_frame
	quit()
