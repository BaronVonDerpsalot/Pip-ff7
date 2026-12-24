extends Node
func _ready() -> void:
	var tree := get_tree()
	var args := OS.get_cmdline_user_args()
	reparent.call_deferred(tree.root)
	await tree.process_frame
	await tree.process_frame
	ReviewList.install(tree)
	await tree.process_frame
	for id in args:
		var it := {}
		for x in ReviewList.items():
			if x["id"] == id:
				it = x
		await ReviewList.current().jump(it)
		await tree.create_timer(8.0).timeout
		var s := tree.current_scene
		var pip := s.get("_pip") as Node3D
		var p := Vector2(pip.position.x, pip.position.z)
		print("JUMP ", id, " pip ", p, " free ", s.call("_free", p), " busy ", s.get("_story").busy)
		if DisplayServer.get_name() != "headless":
			tree.root.get_texture().get_image().save_jpg("/tmp/rp/j_%s.jpg" % id)
	tree.quit()
