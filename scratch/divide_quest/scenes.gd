extends "res://scripts/towns/the_divide.gd"
## Plays the quest's scenes for real, start to end, with a picture on every line.  --fixed-fps 60 ... -- --out=<dir> [part ...]
## Parts: washing rod ferry winch flood gate morning game. Each can run alone: what comes before it is taken as done.
var _out := "/tmp/dq"
func _ready() -> void:
	DivideQuest.path = "user://dq_%d.json" % OS.get_process_id()
	super()
	RenderingServer.render_loop_enabled = false
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(640, 360)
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
