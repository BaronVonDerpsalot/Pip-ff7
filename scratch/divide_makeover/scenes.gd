extends "res://scripts/towns/the_divide.gd"
## Plays the makeover's talks for real, a picture a line.  --fixed-fps 60 ... -- --out=<dir> <talk id>...   ("toast", "ferry", "mimes" and "tea" too)
var _out := "/tmp/mk"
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
	for id in ["dv_arrive_sight", "dv_arrive", "dv_tolliver", "dv_tolliver_gate", "dv_tolliver_bribe", "dv_row_west", "dv_row_east", "dv_dilly", "dv_dilly_susan"]: folk.heard[id] = 1
	await _wait_n(20)
	for what: String in todo:
		if what == "mimes":
			var all := folk.folk.filter(func(f: Dictionary) -> bool: return f.has("mime"))
			print("MIMES ", all.size(), " of ", folk._west, " ", all.map(func(f: Dictionary) -> Vector3: return f["pos"].round()))
			put_pip(Vector2(78, 196)); _yaw = 1.2; _follow(1.0, true); await _wait_n(60); await _shot("mimes"); continue
		if what == "toast":
			folk.heard["dv_anatole"] = 1
			put_pip(Vector2(60, 230)); await _wait_n(5); folk.ways._goes_home(true)
			var w: Dictionary = folk.to_read[-1]
			var out: Vector2 = folk.ways._toast_at["out"]
			put_pip(Vector2(w["at"].x, w["at"].z) + out * 5.0, w["at"].y); _yaw = atan2(-out.x, -out.y) + PI; _follow(1.0, true); await _wait_n(40); await _shot("toast_door")
			put_pip(Vector2(w["at"].x, w["at"].z), w["at"].y); await _wait_n(5); print("NEAR ", _near()); folk.read_out(w)
		elif what.begins_with("ferry"):
			folk.heard["dv_bastien"] = 1; folk.heard["dv_kamala"] = 1
			if what == "ferry2": folk.heard["dv_friends"] = 1
			put_pip(ground.way("ferry")["line"][0]); _ride()
		else:
			var who_ := what.get_slice("_", 1)
			folk.heard.erase(what)
			if what.count("_") > 1: folk.heard["dv_" + who_] = 1; folk._turns["dv_" + who_] = int(what.get_slice("_", 2)) - 2
			var n: Dictionary = folk.who(who_)
			var t: float = n["body"].rotation.y
			pip.put(folk._on(Vector2(n["pos"].x + sin(t) * (1.9 if who_ in ["anatole", "kamala"] else 1.4), n["pos"].z + cos(t) * (1.9 if who_ in ["anatole", "kamala"] else 1.4))))
			_follow(1.0, true); await _wait_n(3); print("NEAR ", _near(), " ", folk.near(pip.position, true).get("id", "")); folk.talk(n)
		var k := 0
		for i in 60 * 30:
			await get_tree().process_frame
			var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
			if box == null or box.is_queued_for_deletion():
				if k > 0 and not folk.talking: break
				if i > 900: print("NOTHING ", what); break
				continue
			for j in 105: await get_tree().process_frame
			await _shot("%s_%d" % [what, k]); k += 1
			if not is_instance_valid(box): continue
			box._shown = 9999; box._text.visible_characters = -1; box._next()
		if what.begins_with("ferry"):
			for i in 1200:
				await get_tree().process_frame
				if not _riding: break
			await _wait_n(20); await _shot(what + "_landed"); print("RIDING STILL ", folk.ways.riding())
	get_tree().quit()
func _wait_n(n: int) -> void:
	for i in n: await get_tree().process_frame
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out + "/" + n + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false
