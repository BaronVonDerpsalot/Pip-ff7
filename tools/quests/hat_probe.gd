extends "res://scripts/wickwater_3d.gd"
## Plays Tamsin's yarn quest (hat_yarn) in the real 3D Wickwater: the ask, the three balls, the hat, then taking it off
## and a save and load.
##   godot --headless --fixed-fps 60 --path . res://tools/quests/hat_probe.tscn -- --hat
## Under a display, `-- --hat --shot=<dir>` also saves pictures of the yarn, the giver and Pip in the hat.


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--hat"):
		_hat_probe.call_deferred()
	else:
		super(args)


func _hat_probe() -> void:
	var where := _story_squares()
	GameState.reset()
	QuestLog.refresh(true)
	Inventory.ensure_started()
	_skip_story_triggers()
	StorySpine.jump("wk_tutorial")
	get_viewport().disable_3d = true
	for beat: Array in [["tamsin_plume", "yarn_asked"], ["yarn_1", "yarn_1_found"], ["tamsin_plume", ""], ["yarn_2", "yarn_2_found"], ["yarn_3", "yarn_3_found"], ["tamsin_plume", "hat_given"]]:
		var id: String = beat[0]
		var ok: bool = await _go_to_npc(id, where.get(id, ""))
		_check(ok and _story_npc_near() == id and _free(Vector2(_pip.position.x, _pip.position.z)), "%s: Pip can stand by it, clear of everything" % id)
		_check(not PipHat.worn(), "%s: no hat before the reward" % id)
		if id == "yarn_2":
			await _shot("yarn", npc_position(id), 3.5)
		var spec := Story3D.pick_talk(_story.npc_def(id))
		_check(await _talk_through(id), "%s: talked (%s)" % [id, spec[0]])
		if beat[1] != "":
			_check(GameState.get_flag(beat[1]) == true, "%s: sets %s" % [id, beat[1]])
	_check(QuestLog.is_done("hat_yarn"), "the quest is done")
	_check(GameState.item_count("funky_hat") == 1 and PipHat.worn(), "Pip has the hat and is wearing it")
	_check(_pip.find_child("PipHat", true, false) != null and (_pip.find_child("PipHat", true, false) as Node3D).visible, "the town's Pip shows it")
	for yaw: float in [0.0, 1.6, 3.14]:
		_pip.rotation.y = yaw
		await _shot("hat_%d" % int(yaw * 10), _pip.position, 3.2)
	_check(Inventory.use_item("funky_hat") == "Hat off." and not PipHat.worn(), "it comes off from Items")
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.from_dict(saved)
	_check(GameState.item_count("funky_hat") == 1 and not PipHat.worn(), "a save keeps it, and keeps it off")
	_check(Inventory.use_item("funky_hat") == "Hat on." and PipHat.worn(), "and it goes back on")
	_check(String(Story3D.pick_talk(_story.npc_def("tamsin_plume"))[0]).begins_with("wk_tamsin_hat_after"), "Tamsin's after line")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _shot(label: String, at: Vector3, dist: float) -> void:
	if _shot_dir == "":
		return
	get_viewport().disable_3d = false
	cam_scene = {"at": at + Vector3(0, 0.8, 0), "yaw": 0.0, "pitch": 0.3, "dist": dist}
	_cam_focus = cam_scene["at"]
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, label])
	cam_scene = {}
	get_viewport().disable_3d = true
