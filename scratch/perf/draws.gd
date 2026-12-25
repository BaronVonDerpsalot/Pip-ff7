extends Node
## What the graphics card is asked to draw at a few spots, with pictures to compare (THE-314). Needs a real renderer:
##   xvfb-run -a godot --path . --rendering-method forward_plus --resolution 960x540 res://scratch/perf/draws.tscn -- --nocap --no-crash-log --at=OC.c,C --shots=/tmp/a [--hide=<class>]

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	_run.call_deferred(w)


func _arg(key: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return other


func _run(w: Node) -> void:
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	w.set("slice_ms", 200.0)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var pip: Node3D = w.get("_pip")
	for id in _arg("at", "OC.c,C").split(","):
		var sq: Dictionary = w.get("squares")[id]
		var c: Vector2 = sq["c"] + Vector2(0, float(sq["r"]) * 0.55)
		pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
		w.set("_cam_focus", Vector3.INF)
		w.set("_cam_yaw", 0.0)
		(w.get("_cam") as Camera3D).position = Vector3.ZERO
		w.call("_update_stream", true)
		get_viewport().disable_3d = true   # nothing drawn while the streets go up: minutes less in the cloud
		var quiet := 0
		while quiet < 6:
			await get_tree().process_frame
			(w.get("_cam") as Camera3D).position = Vector3.ZERO
			quiet = 0 if w.get("_building") or not (w.get("_queue") as Array).is_empty() or not w.call("ground_cover_ready", c) or not w.get("_preloaded") else quiet + 1
		get_viewport().disable_3d = false
		await _count(id, "all")
		if _arg("shots", "") != "":
			get_viewport().get_texture().get_image().save_png(_arg("shots", "").path_join("%s.png" % id))
		if OS.get_cmdline_user_args().has("--parts"):
			var inks := get_tree().get_nodes_in_group(Quality.GROUP_INK)
			await _without(id, "ink lines", inks)
			await _without(id, "ground cover", w.find_children("*", "MultiMeshInstance3D", true, false))
			var folk: Array[Node] = []
			for k: Node in w.find_children("*", "Skeleton3D", true, false):
				folk.append(k)
			await _without(id, "creatures", folk)
			var sun: DirectionalLight3D = w.get("_sun")
			sun.shadow_enabled = false
			await _count(id, "no shadows")
			sun.shadow_enabled = true
	get_tree().quit()


func _without(id: String, what: String, nodes: Array) -> void:
	var was: Array = []
	for n: Node3D in nodes:
		was.append(n.visible)
		n.visible = false
	await _count(id, "no " + what)
	for i in nodes.size():
		if is_instance_valid(nodes[i]):
			(nodes[i] as Node3D).visible = was[i]


func _count(id: String, what: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	var line := ""
	for t: int in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		line += "  %s: objects %d, calls %d, ktris %d" % [["seen", "shadow"][t],
				RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				RenderingServer.viewport_get_render_info(vp, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]
	print("DRAWS %-5s %-16s%s" % [id, what, line])
