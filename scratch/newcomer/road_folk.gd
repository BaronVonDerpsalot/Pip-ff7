extends Node
## Walks Pip up to everybody on the roads, talks to them three times and takes a picture: -- --pics=<dir> (needs a display for pictures)
func _ready() -> void:
	_go.call_deferred()
func _tap(a: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = down
		Input.parse_input_event(e)
		for i in 2: await get_tree().physics_frame
func _go() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="): dir = a.trim_prefix("--pics=")
	RenderingServer.render_loop_enabled = dir == ""
	GameState.reset()
	GameState.set_flag("firefly_joined", true)
	var t: Node3D = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(t)
	while not bool(t.get("built")):
		await get_tree().process_frame
	var f: RoadPeople = t.get("folk_about")
	for w in RoadPeople.WHO:
		var s := RoadPeople.spot(t.get("ground"), w)
		var along: Vector2 = s["along"]
		t.call("put_pip", (s["mid"] as Vector2) - along * 8.0)
		t.set("_yaw", atan2(-along.x, -along.y))
		for i in 50: await get_tree().physics_frame
		var at: Vector2 = s["at"]
		print("row ", w["id"], " at ", at, " calls ", f.people.filter(func(p: Dictionary) -> bool: return p["id"] == w["id"])[0]["label"].visible)
		if dir != "": await _snap(dir + "/%s_1.png" % w["id"])
		var pip: Node3D = t.get("pip")
		for i in 400:   # straight at them, till something stops him
			var to := at - Vector2(pip.position.x, pip.position.z)
			if to.length() < 2.2: break
			t.call("step", to.normalized(), 1.0 / 60.0)
			await get_tree().physics_frame
		print("row near ", t.call("_near"), " ", at.distance_to(Vector2(pip.position.x, pip.position.z)), " hint ", t.call("_hint_words"))
		for go in (3 if dir == "" else 1):
			await _tap("talk")
			for i in 20: await get_tree().physics_frame
			var box: DialogueBox = get_tree().get_first_node_in_group(&"dialogue_box")
			print("row talk ", box != null and true, " ", box.text_at(0) if box != null else "")
			if dir != "" and go == 0: await _snap(dir + "/%s_2.png" % w["id"])
			for i in 30:
				if not f.talking: break
				await _tap("talk")
			for i in 30: await get_tree().physics_frame
		print("row still talking ", f.talking)
	get_tree().quit()
func _snap(to: String) -> void:
	RenderingServer.render_loop_enabled = true   # off the rest of the time, which needs --fixed-fps
	for i in 5: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(to)
	RenderingServer.render_loop_enabled = false
