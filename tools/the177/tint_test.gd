extends SceneTree
## THE-177: recolour test. godot --path . --script tools/the177/tint_test.gd -- out.png model.glb roof_hue roof_width trim_hue
## Renders 4 variants side by side: original, roof +0.55 (blue/teal), roof +0.8 (purple/pink), roof +0.55 and trim to dark grey.
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]; var path: String = args[1]
	var roof_hue := float(args[2]); var roof_w := float(args[3]); var trim_hue := float(args[4])
	var sh := load("res://tools/the177/tint_test.gdshader") as Shader
	var variants := [
		{"roof_shift": 0.0, "trim_sat": 1.0, "trim_val": 1.0, "trim_shift": 0.0},
		{"roof_shift": 0.55, "trim_sat": 1.0, "trim_val": 1.0, "trim_shift": 0.0},
		{"roof_shift": 0.85, "trim_sat": 1.0, "trim_val": 1.0, "trim_shift": 0.0},
		{"roof_shift": 0.55, "trim_sat": 0.1, "trim_val": 0.45, "trim_shift": 0.0},
	]
	var vp := SubViewport.new(); vp.size = Vector2i(480, 640); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.5, 0.5, 0.5)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.75)
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -35, 0); sun.light_energy = 0.8; vp.add_child(sun)
	var cam := Camera3D.new(); vp.add_child(cam)
	await process_frame
	var doc := GLTFDocument.new(); var st := GLTFState.new()
	doc.append_from_buffer(FileAccess.get_file_as_bytes(path), "", st)
	var node := doc.generate_scene(st); vp.add_child(node)
	var mats: Array[ShaderMaterial] = []
	var box := AABB(); var first := true
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var b := mi.global_transform * mi.get_aabb(); box = b if first else box.merge(b); first = false
			for s in range(mi.mesh.get_surface_count()):
				var sm := mi.mesh.surface_get_material(s) as BaseMaterial3D
				var m := ShaderMaterial.new(); m.shader = sh
				m.set_shader_parameter("albedo", sm.albedo_texture)
				m.set_shader_parameter("roof_hue", roof_hue); m.set_shader_parameter("roof_width", roof_w); m.set_shader_parameter("trim_hue", trim_hue)
				mi.set_surface_override_material(s, m); mats.append(m)
	var ctr := box.get_center(); var r := box.size.length() * 0.62
	cam.position = ctr + Vector3(0.7, 0.45, 1.0).normalized() * r * 1.05; cam.look_at(ctr)
	var sheet := Image.create(480 * variants.size(), 640, false, Image.FORMAT_RGBA8)
	for i in variants.size():
		for m in mats:
			for k in variants[i]: m.set_shader_parameter(k, variants[i][k])
		for f in 6: await process_frame
		sheet.blit_rect(vp.get_texture().get_image(), Rect2i(0, 0, 480, 640), Vector2i(480 * i, 0))
	sheet.save_png(out)
	quit()
