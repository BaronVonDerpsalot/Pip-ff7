extends Node
## The foes on the real Strand road, from the review item's own jump.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/strand.tscn -- --pics=/tmp/strand


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var pics := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(pics)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json"))
	var j: Dictionary = item["jump"]
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	SaveGame.place_at(j["scene"], Vector3(j["at"][0], 0.0, j["at"][1]), j["heading"])
	tree.change_scene_to_file(j["scene"])
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	var town: Node3D = road.town
	for i in 40:
		await tree.physics_frame
	var pip: Vector3 = (town.get("pip") as Node3D).position
	print("here %s, Pip at %.0f %.0f" % [tree.current_scene.get("here_id"), pip.x, pip.z])
	for f in road.foes:
		print("  %s at %s radius %.1f, ground %.2f" % [f["group"], f["home"], f["radius"], town.get("ground").stand(f["home"])])
	await _snap(pics, "1_start")
	Combat.autopilot = true
	Engine.time_scale = 4.0
	var bad := 0
	for i in 3:
		var f: Dictionary = road.foes[i]
		var home: Vector2 = f["home"]
		var back := Vector2(1, -0.3).normalized() * (float(f["radius"]) - 4.0)
		town.call("put_pip", home - back)
		town.call("_follow", 1.0, true)
		for k in 6:
			await tree.physics_frame
		await _snap(pics, "%d_clearing" % (i + 2))
		var t := 0
		while not tree.paused and t < 600:
			await tree.physics_frame
			if not tree.paused:
				town.call("step", (f["at"] as Vector2) - Vector2((town.get("pip") as Node3D).position.x, (town.get("pip") as Node3D).position.z), 1.0 / 60.0)
			t += 1
		while tree.paused or ScreenChanger.busy:
			await tree.process_frame
		var won: bool = f["state"] == RoadFoes.State.GONE
		bad += 0 if won else 1
		print(("PASS " if won else "FAIL ") + "%s fought and cleared, health %d" % [f["group"], int(GameState.get_flag("battle_hp", -1))])
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await preload("res://scratch/road_fights/in3d.gd").stop(1 if bad > 0 else 0)


func _snap(dir: String, named: String) -> void:
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(640, 360)
	img.save_png(dir.path_join(named + ".png"))
