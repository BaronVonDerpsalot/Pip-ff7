extends Node
## Stills for the proposal on fights in full 3D (THE-151): the real Strand road seen by a fixed battle camera, empty (to
## stand behind today's fight), and with the town's own Pip and foes standing on it. Changes nothing in the game.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/in3d.tscn -- --pics=/tmp/in3d


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var pics := "/tmp/in3d"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
	DirAccess.make_dir_recursive_absolute(pics)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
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
	road.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 38.0
	tree.root.add_child(cam)
	for i: int in [1]:
		var f: Dictionary = road.foes[i]
		var home: Vector2 = f["home"]
		town.call("put_pip", home)
		town.call("_follow", 1.0, true)
		for k in 40:
			await tree.physics_frame
		town.process_mode = Node.PROCESS_MODE_DISABLED
		var pip := town.get("pip") as Node3D
		for turn: int in [0]:
			var right := Vector2.RIGHT.rotated(turn * PI)
			var back := right.rotated(-PI / 2)   # away from the camera
			var ground := func(p: Vector2) -> Vector3: return Vector3(p.x, town.get("ground").stand(p), p.y)
			var mid: Vector3 = ground.call(home)
			var eye := home - back * 5.0 + right * 1.0
			cam.position = Vector3(eye.x, mid.y + 1.75, eye.y)
			cam.look_at(mid + Vector3(0, 0.12, 0))
			cam.make_current()
			for layer: CanvasLayer in tree.root.find_children("*", "CanvasLayer", true, false):
				layer.visible = false
			for full in [false, true]:
				pip.visible = full
				(f["body"] as Node3D).visible = full
				pip.position = ground.call(home + right * 1.45)
				pip.rotation.y = atan2(-right.x, -right.y)
				(f["body"] as Node3D).position = ground.call(home - right * 1.1)
				(f["shape"] as Node3D).rotation.y = atan2(right.x, right.y)
				(f["words"] as Node3D).visible = false
				for k in 4:
					await tree.process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%d_%d_%s.png" % [pics, i, turn, "full" if full else "empty"])
			# The fight's own windows on top, with only Firefly left of its flat fighters.
			GameState.set_flag("battle_told", {"time": true})
			Combat.group = f["group"]
			Combat.lab = false
			var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
			tree.root.add_child(fight)
			for thing: CanvasItem in fight._world.get_children():
				thing.visible = false
			fight._ff_sprite.visible = true
			while fight.menu == TurnFight.Menu.NONE:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%d_mock.png" % [pics, i])
			fight.free()
		town.process_mode = Node.PROCESS_MODE_INHERIT
	SaveGame.clear_all()
	tree.quit()
