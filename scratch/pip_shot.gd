extends SceneTree
# screenshot of each level in a sheet: godot --path . -s res://scratch/pip_shot.gd (needs a display)
func _init() -> void:
	var p: Node3D = load("res://scenes/pip_level_picker.tscn").instantiate()
	root.add_child(p)
	root.size = Vector2i(900, 900)
	p.set("spinning", false)
	p.set("yaw", 0.0)
	await process_frame
	for i in 9:
		p.call("_set_level", i)
		for f in 4: await process_frame
		root.get_texture().get_image().save_png("/tmp/lv_%d.png" % i)
	quit()
