extends "res://scripts/towns/the_divide.gd"
## Plays the little scenes for real and takes a picture on every line.  --fixed-fps 60 ... -- --out=<dir> arrive|bribe|duke|duchess|fish|bench|door|talk:<who>
var _out := "/tmp/sc"
func _ready() -> void:
	super()
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(800, 450)
	var todo := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
		else: todo.append(a)
	DirAccess.make_dir_recursive_absolute(_out)
	folk.hurry()
	folk._arrived = true
	folk.heard["dv_tolliver_bribe"] = 1
	for i in 20: await get_tree().physics_frame
	for what: String in todo:
		match what.get_slice(":", 0):
			"arrive": put_pip(Vector2(24, 226)); folk._arrived = false
			"bribe": folk.heard.erase("dv_tolliver_bribe"); put_pip(Vector2(folk._counter.x, folk._counter.z) + Vector2(folk._counter_way.x, folk._counter_way.z) * 5.0); folk._clock = 50.0; folk.who("tolliver")
			"duke", "duchess":
				var n: Dictionary = folk.who("archduke" if what == "duke" else "duchess")
				var p: Vector3 = n["pos"]
				put_pip(Vector2(p.x, p.z) + Vector2(sin(n["body"].rotation.y), cos(n["body"].rotation.y)) * 2.2)
				_follow(1.0, true)
				for i in 5: await get_tree().process_frame
				folk.let_fart()
			"fish": put_pip(Vector2(folk._rod.global_position.x, folk._rod.global_position.z) + Vector2(folk._rod.global_basis.z.x, folk._rod.global_basis.z.z) * 3.0); quest.be_a_fish()
			"bench": var b: Vector3 = dressing.benches[0]; put_pip(Vector2(b.x + 1.0, b.z + 1.0), b.y + 1.0); _follow(1.0, true); _sit()
			"door":
				var d: Dictionary = _houses.doors[int(what.get_slice(":", 1))]
				put_pip(Vector2(d["at"].x, d["at"].z) + (d["out"] as Vector2) * 1.0, d["at"].y); folk.knock(d)
			"talk":
				var n: Dictionary = folk.who(what.get_slice(":", 1))
				var p: Vector3 = n["pos"]; var t: float = n["body"].rotation.y
				pip.put(p + Vector3(sin(t), 0.1, cos(t)) * 1.0 if n["id"] in ["dilly","cuthbert"] else (p + folk._blocks["tenement"]["node"].basis.x * (1.3 if n["id"] != "maudie" else -1.0) + (Vector3.DOWN * 2.0 if n["id"] == "pell" else Vector3.ZERO) if p.y > 3.0 else p + Vector3(sin(t), 0.1, cos(t)) * 1.5))
				_follow(1.0, true); folk.talk(n)
		var k := 0
		for i in 60 * 40:
			await get_tree().process_frame
			var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
			if box == null or box.is_queued_for_deletion():
				if k > 0 and not folk.talking: break
				if i > 900: break
				continue
			for j in (170 if what == "bribe" else 85): await get_tree().process_frame
			await _shot("%s_%02d" % [what.replace(":", "_"), k]); k += 1
			if what.begins_with("talk") or what.begins_with("door"): box.finished.emit(); box.queue_free(); break
			if folk._swirl.visible:
				for j in 20: await get_tree().process_frame
				await _shot("%s_%02db" % [what, k])
			if not is_instance_valid(box): continue
			box._shown = 9999; box._text.visible_characters = -1; box._next()
			if folk._swirl.visible:
				for j in [40, 28]:
					for jj in j: await get_tree().process_frame
					await _shot("%s_%02dx%d" % [what, k, j])
	get_tree().quit()
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out + "/" + n + ".jpg", 0.88)
	RenderingServer.render_loop_enabled = false
