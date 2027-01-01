extends Node
## The wild's growth: how much, how long it took, and pictures with `-- --pics=<dir>` under xvfb (THE-439).
##   godot --headless --fixed-fps 60 --path . res://scratch/ny_review/wild.tscn

var wild: Node3D


func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	SaveGame.autosave_enabled = false
	wild = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(wild)
	while not wild.has_node("SwampWood"):
		await get_tree().process_frame
	var g: WildGrowth = wild.get_node("Growth")
	var from := Time.get_ticks_msec()
	var ground: WildGround = wild.ground
	WildGrowth.work_out(ground, SwampWood.BOUNDS, Vector2.ZERO)
	print("%d things grow, in %d squares, worked out in %d ms" % [g.planted, g.get_child_count(), Time.get_ticks_msec() - from])
	if dir != "":
		var spots := {"wood_edge": Vector2(648, 590), "wood_north": Vector2(500, 556), "open": Vector2(330, 420), "road": ground.ways[3]["line"][20]}
		for name_: String in spots:
			wild.put_pip(spots[name_])
			wild.pip.look.rotation.y = -PI * 0.5
			wild._yaw = 0.0 if name_ != "wood_edge" else PI * 0.5
			wild._follow(1.0, true)
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name_])
	get_tree().quit()
