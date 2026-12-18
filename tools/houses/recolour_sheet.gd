extends Node
## THE-186 probe: renders one house GLB in every HouseModel palette on a sheet.
## Run as a scene in a copy of the repo: godot --rendering-method gl_compatibility --path <copy> res://tools/houses/recolour_sheet.tscn -- <glb res path> <out.png>
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var glb: String = args[0]; var out: String = args[1]
	var names: Array = HouseModel.PALETTES.keys()
	var cell := Vector2i(420, 520)
	var sheet := Image.create(cell.x * names.size(), cell.y, false, Image.FORMAT_RGBA8)
	for i in names.size():
		var vp := SubViewport.new(); vp.size = cell; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
		var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.62, 0.7)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.75, 0.75, 0.75)
		var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -35, 0); sun.light_energy = 0.8; vp.add_child(sun)
		var h := HouseModel.new(); h.model = load(glb) as PackedScene; vp.add_child(h); h.apply_palette(names[i])
		var cam := Camera3D.new(); vp.add_child(cam)
		for f in 4: await get_tree().process_frame
		var box := AABB(); var first := true
		var stack: Array = [h]
		while not stack.is_empty():
			var n: Node = stack.pop_back(); stack.append_array(n.get_children())
			if n is MeshInstance3D:
				var b := (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb(); box = b if first else box.merge(b); first = false
		var ctr := box.get_center(); var r := box.size.length() * 0.62
		cam.position = ctr + Vector3(0.7, 0.45, 1.0).normalized() * r * 1.05; cam.look_at(ctr)
		for f in 6: await get_tree().process_frame
		sheet.blit_rect(vp.get_texture().get_image(), Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i, 0))
		print("palette ", names[i])
	sheet.save_png(out)
	get_tree().quit()
