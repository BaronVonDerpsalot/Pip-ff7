extends "res://scratch/ui_looks/capture.gd"
## A finished place without its windows, and Pip and Firefly cut out large, for the same mock-ups. Run as capture.gd is.


func _run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(dir)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	RenderingServer.render_loop_enabled = false
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	await _cutouts()
	GameState.set_flag(FireflyFollower.FLAG, true)
	var j: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/review/divide_gap.json")) as Dictionary)["jump"]
	var heard: Dictionary = j["towns"]
	heard["divide"]["heard"].merge({"dv_archduke": 1, "dv_duchess": 1, "dv_tolliver": 1, "dv_tad_measure": 1})
	GameState.set_flag("tad_measured", true)
	GameState.set_flag("tad_garage", true)
	GameState.towns = heard
	load("res://scripts/towns/tidesend.gd").set("start_district", "divide")
	SaveGame.place_at(j["scene"], Vector3(88, 0.0, 204), 0.0)
	tree.change_scene_to_file(j["scene"])
	var town: Node = null
	while town == null or town.get("pip") == null:
		await tree.process_frame
		town = tree.current_scene.get("here") if tree.current_scene != null and tree.current_scene.get("here") != null else null
		if tree.current_scene != null and tree.current_scene.get("pip") != null:
			town = tree.current_scene
	await wait(8.0)
	for at: Vector2 in [Vector2(88, 204), Vector2(26, 224), Vector2(56, 200)]:
		for box in tree.get_nodes_in_group(&"dialogue_box"):
			box.queue_free()
		town.call("put_pip", at)
		town.call("_follow", 1.0, true)
		await wait(2.0)
		for box in tree.get_nodes_in_group(&"dialogue_box"):
			box.queue_free()
		await wait(0.2)
		await snap("place_%d_%d" % [int(at.x), int(at.y)])
		var kept := _layers(false, [])
		await snap("place_%d_%d_clean" % [int(at.x), int(at.y)])
		_layers(true, kept)
	tree.quit()


func _cutouts() -> void:
	for clip: String in ["", "firefly"]:
		GameState.set_flag(FireflyFollower.FLAG, clip == "firefly")
		var p := MenuPip.new()
		add_child(p)
		p._view.size = MenuPip.PICTURE * 2
		await wait(1.6)
		if clip == "firefly":
			p._pip.visible = false
			for n: Node in p._firefly.find_children("*", "", true, false):
				if n is Light3D or n is GPUParticles3D or n is CPUParticles3D or n is Sprite3D:
					(n as Node3D).visible = false
				elif n is MeshInstance3D and (n as MeshInstance3D).mesh is QuadMesh:
					(n as Node3D).visible = false
		else:
			print("CLIPS ", p._anim.get_animation_list())
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		p._view.get_texture().get_image().save_png(dir.path_join("cut_%s.png" % ("pip" if clip == "" else clip)))
		RenderingServer.render_loop_enabled = false
		p.queue_free()
