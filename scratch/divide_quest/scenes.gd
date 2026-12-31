extends "res://scripts/towns/the_divide.gd"
## Plays the quest's scenes for real, start to end, with a picture on every line.  --fixed-fps 60 ... -- --out=<dir> [part ...]
## Parts: washing rod ferry winch flood gate morning game. Each can run alone: what comes before it is taken as done.
var _out := "/tmp/dq"
func _ready() -> void:
	super()
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(640, 360)
	var todo := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): _out = a.trim_prefix("--out=")
		elif not a.begins_with("--"): todo.append(a)
	DirAccess.make_dir_recursive_absolute(_out)
	folk.hurry()
	folk._arrived = true
	folk.heard["dv_tolliver_bribe"] = 1
	for i in 20: await get_tree().physics_frame
	for what: String in todo:
		await call(what)
		quest._show()
	quest.forget()
	get_tree().quit()
func _have(all: Array) -> void:
	for k: String in all: quest.set(k, true)
	if quest.tide() != "": set_tide(quest.tide(), true)
	quest._show()
func washing() -> void:
	var n: Dictionary = folk.who("nettle")
	pip.put(n["pos"] + folk._blocks["tenement"]["node"].basis.x * 1.2)
	_follow(1.0, true)
	await _wait_frames(5); await _shot("washing_before")
	folk.let_fart()
	await _play("washing")
	await _wait_frames(10); await _shot("washing_after")
	quest.watch(pip.position)
	pip.put(quest._stair_foot() + Vector3(0, 0.1, 0) + folk._blocks["tenement"]["node"].basis.z * 3.0)
	_follow(1.0, true); await _wait_frames(10)
	await _play("washing_duke")
func rod() -> void:
	folk.heard["dv_mudges"] = 1
	pip.put(folk._rod.global_transform * Vector3(0.5, 0.2, 1.4))
	_follow(1.0, true); await _wait_frames(10)
	folk.talk(folk.who("mudges"))
	await _play("rod")
	await _wait_frames(30); await _shot("rod_after")
func ferry() -> void:
	_have(["has_drain", "has_flood"])
	put_pip(ground.way("ferry")["line"][0]); _follow(1.0, true); await _wait_frames(5)
	_ride()
	await _play("ferry")
	await _wait_frames(60); await _shot("ferry_after")
func mudride() -> void:   # at low tide, over the mud
	folk.heard["dv_dilly_susan"] = 1
	set_tide("low", true)
	put_pip(ground.way("ferry")["line"][0]); _follow(1.0, true); await _wait_frames(5)
	_ride()
	for i in 24:
		await _wait_frames(24); await _shot("mud_%02d" % i)
func winch() -> void:
	folk.heard.erase("dv_winch_empty")
	_have(["has_drain", "has_flood"])
	put_pip(Vector2(107.6, 197.1)); pip.look.rotation.y = PI * 0.5; _yaw = -PI * 0.5; _follow(1.0, true); await _wait_frames(5)
	await _shot("winch_there")
	quest.use("levers"); await _play("winch_look")
	quest.owned_up = true
	quest.use("levers"); await _play("winch_drain")
	put_pip(DivideQuest.MUD_SPOT + Vector2(-1.6, 0)); _follow(1.0, true); await _wait_frames(10); await _shot("mud_there")
	quest.use("handle"); await _play("mud")
func flood() -> void:
	_have(["has_drain", "has_flood", "owned_up", "drained", "has_hold"])
	put_pip(Vector2(107.6, 197.1)); _follow(1.0, true); await _wait_frames(5)
	quest.use("levers"); await _play("flood")
	quest.use("levers"); await _play("hold")
	await _wait_frames(5); await _shot("hold_after")
func gate() -> void:
	_have(["has_drain", "has_flood", "owned_up", "drained", "has_hold", "flooded", "held"])
	put_pip(Vector2(88, 199)); _follow(1.0, true); await _wait_frames(5)
	quest.free_it(); await _play("gate")
	await _wait_frames(60); await _shot("gate_after")
	folk.talk(folk.who("nettle"))
	await _play("nettle_after", 3)
func morning() -> void:
	quest.done = true; quest._old = true
	ground.freed = true; _set_gate(1.0); folk.bridge_moved(); set_tide("mid", true); quest._show()
	put_pip(Vector2(86, 197)); _follow(1.0, true); await _wait_frames(5)
	quest.watch(pip.position); await _play("morning")
	await _wait_frames(60); await _shot("morning_after")
func game() -> void:
	quest.done = true; ground.freed = true; _set_gate(1.0); folk.bridge_moved()
	pip.put(folk.who("nettle")["pos"] + folk._blocks["tenement"]["node"].basis.x * 1.2)
	quest.get_the_washing_in()
	await _play("game_bell")
	await _wait_frames(4)
	var g := quest.game
	var k := 0
	var i := 0
	while quest.game != null and is_instance_valid(g) and i < 4000:
		var s := quest._bot(g, "slow") if g.going and not g.washing.is_empty() else Vector2.ZERO
		for a: Array in [["move_left", -s.x], ["move_right", s.x], ["move_up", -s.y], ["move_down", s.y]]:
			if a[1] > 0: Input.action_press(a[0])
			else: Input.action_release(a[0])
		if i % 260 == 60: await _shot("game_%02d" % k); k += 1
		if i % 260 == 200: Input.action_press("fart"); 
		if i % 260 == 202: Input.action_release("fart")
		await get_tree().physics_frame
		i += 1
	for a in ["move_left", "move_right", "move_up", "move_down"]: Input.action_release(a)
	await _play("game_end")
	await _wait_frames(10); await _shot("game_after")
func _wait_frames(n: int) -> void:
	for i in n: await get_tree().process_frame
## Reads whatever is said, with a picture on each line, until nobody is talking.
func _play(what: String, most := 99) -> void:
	var k := 0
	var idle := 0
	while idle < 150 and not (k > 0 and idle > 20 and not folk.talking and not _riding):
		await get_tree().process_frame
		var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
		if box == null or box.is_queued_for_deletion() or not box.is_inside_tree():
			idle += 0 if folk.talking or _riding else 1
			continue
		idle = 0
		if what == "gate" and k == 0:
			await _wait_frames(45); await _shot("early")
			await _wait_frames(25); await _shot("early2")
		await _wait_frames(110)
		if not is_instance_valid(box): continue
		await _shot("%s_%02d" % [what, k]); k += 1
		box._shown = 9999; box._text.visible_characters = -1
		if not box._choices.is_empty() and box._choice_labels.is_empty(): box._line_done()
		if not box._choices.is_empty(): box._take_choice()
		else: box._next()
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out + "/" + n + ".jpg", 0.88)
	RenderingServer.render_loop_enabled = false
func toll() -> void:   # what Tolliver does, and his tin
	for id in ["dv_tolliver_gate", "dv_row_west", "dv_row_east"]: folk.heard[id] = 1
	folk.heard.erase("dv_tolliver_bribe"); folk.heard["dv_tolliver"] = 1
	put_pip(Vector2(folk._counter.x, folk._counter.z) + Vector2(folk._counter_way.x, folk._counter_way.z) * 3.0); _follow(1.0, true); await _wait_frames(5)
	folk.talking = true; folk._finish(folk.bribe); await _play("toll")
func sign() -> void:   # Cuthbert with his blank board, and Dilly's boards
	for id in ["dv_tolliver_gate", "dv_row_west", "dv_row_east"]: folk.heard[id] = 1
	for i in 2:
		await _board_shot(folk.get_children().filter(func(c: Node) -> bool: return c.get_child_count() > 3 and c.get_child(3) is Label3D and (c.get_child(3) as Label3D).text.begins_with("DILLY"))[i], "dally_%d" % i)
	folk.heard["dv_tad_bed"] = 1; quest.done = true; ground.freed = true; _set_gate(1.0); folk.bridge_moved(); quest._show()
	var c: Vector3 = folk.who("cuthbert")["pos"]
	print("CUTHBERT ", c, " walkable ", ground.can_walk(Vector2(c.x, c.z)), " board ", folk._sign_spot())
	put_pip(_freed_way()["line"][-1]); _turn_to(c); await _wait_frames(90); await _shot("sign_there")
	put_pip(Vector2(c.x + 1.4, c.z + 0.6)); await _wait_frames(5)
	for n: Dictionary in folk.folk:
		if (n["pos"] as Vector3).distance_to(c) < 6.0: print("NEAR ", n.get("name", n.get("id", "?")), " ", n["pos"], " ", n.has("faces"))
	folk.talk(folk.who("cuthbert")); await _play("sign"); await _wait_frames(20); await _board_shot(folk._sign, "sign_after")
func _board_shot(b: Node3D, what: String) -> void:
	var c := Camera3D.new(); add_child(c); c.fov = 50
	c.look_at_from_position(b.global_transform * Vector3(1.6, 1.9, 5.0), b.global_transform * Vector3(0, 1.1, 0)); c.make_current()
	await _wait_frames(4); await _shot(what); c.queue_free(); cam.make_current()
func mimes() -> void:
	for id in ["dv_tolliver_gate", "dv_row_west", "dv_row_east"]: folk.heard[id] = 1
	var all := folk.folk.filter(func(f: Dictionary) -> bool: return f.has("mime"))
	print("MIMES ", all.size(), " of ", folk._east)
	put_pip(Vector2(146, 192)); _turn_to(Vector3(165, 1, 190)); await _wait_frames(60); await _shot("mime_wide")
	var close := all.filter(func(f: Dictionary) -> bool: return f.has("again"))
	for i in mini(3, close.size()):
		var f: Dictionary = close[i]
		put_pip(Vector2(f["pos"].x + 1.3 * sin(f["turn"]), f["pos"].z + 1.3 * cos(f["turn"]))); await _wait_frames(4)
		var said := "dv_mime_%d" % [1, 3, 5][i]
		for k in range(1, 6): folk.heard["dv_mime_%d" % k] = 0 if said == "dv_mime_%d" % k else 9
		f.erase("told"); folk.talk(f); await _play("mime_%d" % i)
func _turn_to(at: Vector3) -> void:
	_yaw = atan2(-(pip.position.z - at.z), pip.position.x - at.x) ; _follow(1.0, true)
func spots() -> void:   # what is under foot round the bridge's east end, and who stands there
	ground.freed = true; _set_gate(1.0); folk.bridge_moved(); set_tide("mid", true); quest._show()
	await _wait_frames(5)
	print("END ", _freed_way()["line"][-1])
	for z in range(192, 222, 2):
		var row := ""
		for x in range(140, 168, 2):
			var p := Vector2(x, z)
			var busy := folk.folk.any(func(n: Dictionary) -> bool: return Vector2(n["pos"].x, n["pos"].z).distance_to(p) < 2.2)
			var q := PhysicsShapeQueryParameters3D.new(); var b := SphereShape3D.new(); b.radius = 0.9; q.shape = b; q.collision_mask = 1
			var h: float = ground.stand(p, -INF); q.transform.origin = Vector3(x, h + 1.3, z)
			row += "%5.1f%s%s" % [h, "p" if busy else " ", "#" if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() else " "]
		print("Z%d %s" % [z, row])
