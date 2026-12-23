extends Node
## What see-through things cost to draw: the frame is drawn again and again with one of them hidden, and the times compared (THE-314).
## In software the time goes with the pixels painted, so read the shares, not the milliseconds. Needs a real renderer:
##   xvfb-run -a godot --path . --rendering-method forward_plus --resolution 640x360 res://scratch/perf/fill.tscn -- --nocap --no-crash-log --at=SB.c --light=night [--shots=<dir>]

func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return other


func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	_run.call_deferred(w)


func _run(w: Node) -> void:
	RenderingServer.render_loop_enabled = false
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	w.set("slice_ms", 200.0)
	w.call("_apply_light", _arg("light", "day"))
	var id := _arg("at", "SB.c")
	var sq: Dictionary = w.get("squares")[id]
	var pip: Node3D = w.get("_pip")
	var c: Vector2 = sq["c"] + Vector2(0, float(sq["r"]) * 0.55)
	pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
	w.set("_cam_focus", Vector3.INF)
	w.set("_cam_yaw", 0.0)
	w.call("_update_stream", true)
	var quiet := 0
	while quiet < 60:
		await get_tree().process_frame
		quiet = 0 if w.get("_building") or not (w.get("_queue") as Array).is_empty() or not w.call("ground_cover_ready", c) or not w.get("_preloaded") else quiet + 1
	await get_tree().create_timer(9.0).timeout   # the windows come on over 7 s
	Engine.time_scale = 0.0
	w.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 3:
		RenderingServer.force_draw(false)
	if _arg("shots", "") != "":
		get_viewport().get_texture().get_image().save_png(_arg("shots", "").path_join("%s_%s.png" % [id, _arg("light", "day")]))
	var parts := {"nothing": []}
	for n: String in ["TownSteam", "NightLook", "SmallWildlife", "LakeLanterns"]:
		var node := w.get_node_or_null(n)
		if node != null:
			parts[n] = [node]
	parts["ground cover"] = w.find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.has_meta("noshift"))
	var least := {}
	for turn in 6:   # round and round, so a busy machine is unfair to all of them alike
		for what: String in parts:
			for n: Node3D in parts[what]:
				n.set_meta(&"was", n.visible)
				n.visible = false
			RenderingServer.force_draw(false)
			var t := Time.get_ticks_usec()
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image()   # waits until it is drawn
			least[what] = minf(least.get(what, INF), (Time.get_ticks_usec() - t) / 1000.0)
			for n: Node3D in parts[what]:
				n.visible = n.get_meta(&"was")
	for what: String in parts:
		print("FILL %s %s: %.0f ms without %s (%+.1f%%)" % [id, _arg("light", "day"), least[what], what, (least[what] / least["nothing"] - 1.0) * 100.0])
	get_tree().quit()
