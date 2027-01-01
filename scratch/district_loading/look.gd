extends Node
## Pictures towards The Divide from some way off, with it standing and (as it was until 1 Jan 2027) with its plain boxes, and the full map.
##   LIMIT=... xvfb-run ... --fixed-fps 60 --rendering-method forward_plus res://scratch/district_loading/look.tscn -- --out=<dir>

const FROM: Array[Vector2] = [Vector2(95, -190), Vector2(400, 128), Vector2(60, -75)]   ## the world's metres


func _ready() -> void:
	get_tree().current_scene = null
	GameSettings.ensure()
	var dir := "/tmp/look"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			dir = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(dir)
	load("res://scripts/towns/tidesend.gd").set("start_district", "wild")
	RenderingServer.render_loop_enabled = false
	var whole: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(whole)
	var wild: Node3D = whole.get("here")
	while not bool(wild.get("built")):
		await get_tree().process_frame
	wild.call("put_pip", FROM[2] - WildGround.corner("wild"))
	while not (whole.get("others") as Dictionary).has("divide"):
		await get_tree().process_frame
	whole.set_physics_process(false)
	var town: Node3D = whole.get("others")["divide"]
	for i in FROM.size():
		wild.call("put_pip", FROM[i] - WildGround.corner("wild"))
		var to := Vector2(115, 120) - FROM[i]
		wild.set("_yaw", atan2(to.x, to.y) + PI)
		(wild.get("pip") as TownWalker).look.rotation.y = atan2(to.x, to.y)
		wild.call("_follow", 1.0, true)
		for on: bool in [true, false]:
			town.visible = on
			whole.call("_cut_holes")
			for k in 3:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%d_%s.jpg" % [dir, i, "after" if on else "before"], 0.9)
			RenderingServer.render_loop_enabled = false
		print("taken %d" % i)
	get_tree().quit()
