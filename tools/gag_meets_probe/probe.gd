extends "res://scripts/wickwater_3d.gd"
## The running gags meeting (THE-308), in the town itself: walk up to each, talk, and see that it's the meeting they say.
##   godot --headless --fixed-fps 30 --path . res://tools/gag_meets_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/gag_meets_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


## Talks to `id`, with a picture of line `at_line`, and checks that it is `conv`.
func _meets(id: String, conv: String, at_line: int) -> void:
	var stand := npc_stand(id)
	_check(stand != Vector3.INF, "%s is there" % id)
	if stand == Vector3.INF:
		return
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	await _secs(1.2)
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
		if n == 0:
			said = box.text_at(1)   # the bin always starts the same way
		if n == at_line and _out != "":
			await _secs(1.8)
			_snap(conv)
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		box._next()
	await _secs(0.2)
	_check(said == DialogueBox.load_conversation(conv, GagMeets.FILE)[1]["text"], conv)


func _go_to(square: String) -> void:
	var c: Vector2 = squares[square]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_check(await _wait_ready([square] as Array[String], 100.0), "%s is built" % square)


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	clock.set_process(false)
	for flag: String in ["lm_welcomed", "goslings_mother_met", "statue_met"]:
		GameState.set_flag(flag)
	for flag: String in ["parcel_talks", "clock_jigs", "statue_after", "bin_home_sits"]:
		GameState.set_flag(flag, 1)
	GameState.set_flag("parcel_seen", ParcelSnail.place_now())
	GameState.set_flag("well_talks", 3)
	GameState.set_flag("goslings", 2)
	GameState.set_flag("dustin", 5)
	await _go_to("RR.c")
	await _meets("well:RR.c", "meet_well_parcel", 1)
	await _go_to("OC.c")
	await _meets(ParcelSnail.ID, "meet_snail_well", 5)
	await _meets(ParcelSnail.ID, "meet_snail_goslings", 3)
	await _go_to("OC.e1")
	await _meets(GoslingNest.ID, "meet_goose_bath", 1)
	await _go_to("CH.c")
	await _meets(ShyStatue.ID, "meet_statue_knees", 4)
	await _meets(ShyStatue.ID, "meet_statue_dance", 1)
	var bins := _active_npcs.filter(func(n: Dictionary) -> bool: return BinSearch.is_bin(String(n.get("story", ""))))
	_check(not bins.is_empty(), "there's a bin")
	if not bins.is_empty():
		GameState.set_flag(BinDweller.HOME, bins[0]["story"])
		GameState.set_flag(BinDweller.FLAG + ":" + String(bins[0]["story"]), 6)
		await _meets(bins[0]["story"], "meet_bin_goslings", 2)
	get_tree().quit()
