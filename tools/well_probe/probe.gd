extends "res://scripts/wickwater_3d.gd"
## The wells (THE-308): are there four, can Pip get to them, does the conversation go on from one to the next, does honesty get
## the golden spoon, and do they answer a fart?
##   godot --headless --fixed-fps 30 --path . res://tools/well_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/well_probe/probe.tscn -- --out=<dir>    (pictures, one well)

const SQUARES: Array[String] = ["C", "RR.c", "BG.c", "CH.c"]

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _go_to(square: String) -> String:
	var c: Vector2 = squares[square]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_check(await _wait_ready([square] as Array[String], 100.0), "%s is built" % square)
	var id := WishingWell.PREFIX + square
	var stand := npc_stand(id)
	_check(stand != Vector3.INF, "%s has a well" % square)
	if stand == Vector3.INF:
		return ""
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	await _secs(0.5)
	_check(_fixed_in_way(Vector2(stand.x, stand.z)) == "" and _story_npc_near() == id, "%s: Pip can stand there and Talk is for the well (%s)" % [square, _story_npc_near()])
	return id


## Talks, taking choice `pick` when there is one. Returns the conversation's first two lines.
func _through(id: String, pick := 0, shot := "", at_line := 1) -> String:
	while not _story.can_talk():
		await _secs(0.1)
	_story.talk(id)
	var n := 0
	var said := ""
	while _story.busy and n < 40:
		await _secs(0.3)
		var found := get_tree().root.find_children("*", "DialogueBox", true, false)
		if found.is_empty():
			continue
		var box := found[0] as DialogueBox
		if n < 2:
			said += box.text_at(box.at_line()) + "|"
		if n == at_line and shot != "" and _out != "":
			await _secs(1.8)
			_snap(shot)
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		if box._choices.is_empty():
			box._next()
		else:
			box._choice = pick
			box._take_choice()
	await _secs(0.2)
	return said


func _first(conv: String) -> String:
	var l := DialogueBox.load_conversation(conv, WishingWell.FILE)
	return "%s|%s|" % [l[0]["text"], l[1]["text"]]


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	clock.set_process(false)
	Inventory.ensure_started()
	var a := await _go_to("C")
	_check(await _through(a, 0, "talk", 3) == _first("well_1"), "first an echo")
	_check(await _through(a) == _first("well_2"), "then it's on its break")
	_check(await _through(a) == _first("well_wait"), "and wants him to try another")
	# farts
	var pebbles := GameState.pebbles
	for i in 3:
		let_fart()
		await _secs(3.0)
		if i < 2:
			_check(npc_entry(a)["talker"]._label.visible and npc_entry(a)["talker"]._label.text == WishingWell.REPLIES[i], "it answers fart %d" % (i + 1))
			_snap("fart_%d" % i)
			await _secs(3.0)
		elif _out != "":
			_cam_yaw = npc_entry(a)["talker"].rotation.y + 0.5
			for k in 4:
				_snap("spout_%d" % k)
				await _secs(0.5)
				_cam_dist = 5.0
	_check(GameState.pebbles == pebbles + WishingWell.PEBBLES, "the third pays out")
	await _secs(6.0)
	_check(npc_entry(a)["talker"].find_children("*", "KitCreature", true, false).is_empty() and not npc_entry(a)["talker"].busy, "and the frog has gone back in")
	if _out != "":
		get_tree().quit()
		return
	var b := await _go_to("RR.c")
	_check(await _through(b) == _first("well_3"), "the other well is the same well")
	var spoon := _first("well_spoon")
	_check(await _through(b, 0) == spoon and GameState.item_count("wooden_spoon") == 1 and GameState.item_count("golden_spoon") == 0, "a fib gets the wooden spoon")
	GameState.set_flag("well_talks", 3)
	var c := await _go_to("BG.c")
	_check(await _through(c, 2) == spoon and GameState.item_count("golden_spoon") == 1, "honesty gets the golden one")
	_check(await _through(c) == _first("well_5"), "then it has a go")
	var d := await _go_to("CH.c")
	for i in 4:
		_check(await _through(d) == _first("well_after_%d" % (i % 3 + 1)), "after that it goes round (%d)" % i)
	_check(cam_scene.is_empty(), "the camera is Pip's again")
	get_tree().quit()
