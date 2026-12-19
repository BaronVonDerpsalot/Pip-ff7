extends SceneTree
## Side-by-side render of GLBs loaded at run time (no import needed), flat lit, so houses from different tools can be judged together.
## godot --rendering-method gl_compatibility --path <repo> --script tools/houses/glb_sheet.gd -- <out.png> <a.glb> <b.glb> ...
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]; var files := args.slice(1)
	var cell := Vector2i(520, 620)
	var sheet := Image.create(cell.x * files.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in files.size():
		var vp := SubViewport.new(); vp.size = cell; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
		var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.62, 0.7)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.7, 0.7, 0.7)
		var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -35, 0); sun.light_energy = 0.8; vp.add_child(sun)
		var cam := Camera3D.new(); vp.add_child(cam)
		await process_frame
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		doc.append_from_buffer(FileAccess.get_file_as_bytes(files[i]), "", st)
		var node := doc.generate_scene(st); vp.add_child(node)
		var box := AABB(); var first := true; var tris := 0
		var stack: Array = [node]
		while not stack.is_empty():
			var n: Node = stack.pop_back(); stack.append_array(n.get_children())
			if n is MeshInstance3D:
				var mi := n as MeshInstance3D
				var b := mi.global_transform * mi.get_aabb(); box = b if first else box.merge(b); first = false
				for s in mi.mesh.get_surface_count(): tris += mi.mesh.surface_get_array_len(s) / 3 if mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] == null else mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
		var ctr := box.get_center(); var r := box.size.length() * 0.62
		cam.position = ctr + Vector3(0.7, 0.45, 1.0).normalized() * r * 1.45; cam.look_at(ctr)
		for f in 6: await process_frame
		sheet.blit_rect(vp.get_texture().get_image(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i, 0))
		print(files[i], " tris ", tris, " size ", box.size)
	sheet.save_png(out)
	quit()
