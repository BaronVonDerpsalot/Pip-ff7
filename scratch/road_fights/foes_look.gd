extends Node
## Pictures of each group standing on the Strand road before the fight, asleep or not. `--only=1,3` picks clearings.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/foes_look.tscn -- --pics=/tmp/foes

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := "/tmp/foes"
	var only: Array = [0, 1, 2, 3]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		elif a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(",")).map(func(s: String) -> int: return int(s))
	DirAccess.make_dir_recursive_absolute(dir)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	load("res://scripts/towns/tidesend.gd").set("start_district", "strand_road")
	SaveGame.place_at("res://scenes/grey/tidesend.tscn", Vector3(56, 0, 38), 1.91)
	tree.change_scene_to_file("res://scenes/grey/tidesend.tscn")
	RenderingServer.render_loop_enabled = false   # drawn only for the pictures: needs --fixed-fps
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	road._fighting = true   # they stay as they are
	await _look(road, only, dir)
	SaveGame.clear_all()
	await preload("res://scratch/road_fights/in3d.gd").stop(int(get("bad") if get("bad") != null else 0))


func _look(road: RoadFoes, only: Array, dir: String) -> void:
	var town := road.town
	for i: int in only:
		var f: Dictionary = road.foes[i]
		var from := (Vector2(town.chest) - (f["home"] as Vector2)).normalized() if i == 3 else Vector2(-1, 0.3).normalized()
		town.call("put_pip", (f["home"] as Vector2) - from * 5.0)
		town.set("_yaw", atan2(-from.x, -from.y))
		(town.get("pip").look as Node3D).rotation.y = atan2(from.x, from.y)
		f["facing"] = -from.rotated(0.5)
		town.call("_follow", 1.0, true)
		for k in 30:
			await get_tree().physics_frame
		await shot(dir, "%d_%s" % [i, f["group"]])


func shot(dir: String, named: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_png(dir.path_join(named + ".png"))
