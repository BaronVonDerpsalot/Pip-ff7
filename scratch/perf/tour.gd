extends Node
## Puts Pip in every square in turn (or those of --at=BG.h1,CH.c), so every piece of the town is built once: the steps over 12 ms are
## printed as "slow step in chunk ..." (THE-314). About 40 s:
##   godot --headless --path . res://scratch/perf/tour.tscn -- --nocap --no-crash-log

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	w.set("slice_ms", 60.0)
	while not w.get("_preloaded"):
		await get_tree().process_frame
	var squares: Dictionary = w.get("squares")
	var ids := PackedStringArray(squares.keys())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			ids = a.get_slice("=", 1).split(",")
	var pip: Node3D = w.get("_pip")
	for id in ids:
		var c: Vector2 = squares[id]["c"]
		pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
		w.call("_update_stream", true)
		for i in 5:
			await get_tree().process_frame
		while w.get("_building") or not (w.get("_queue") as Array).is_empty():
			await get_tree().process_frame
	print("TOUR done after %d ms" % Time.get_ticks_msec())
	get_tree().quit()
