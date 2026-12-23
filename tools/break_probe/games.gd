extends "res://tools/break_probe/monkey.gd"
## The same monkey let loose in the minigames (THE-264), each started from a painted screen as the world does it. In every
## game: the pad comes out and an alt-tab must each pause it; a second of nothing while paused must not move it on; then
## mashing, a three-second hitch, and leaving must put Pip back with nothing left running.
##   godot --headless --path . res://tools/break_probe/games.tscn -- --bot --as-gift [--game=frog_duet|murk] [--seed=1]
## The murk fight is lost by time too, so `murk` checks that an alt-tab and a pulled pad pause it, and that walking about
## doesn't stop for an alt-tab.

const HOME := "res://scenes/screens/marsh.tscn"


func _paused_by(what: String) -> void:
	await _wait(0.15)
	if not (get_tree().paused and MinigameAssist.is_open()):
		_fail("%s doesn't pause the game" % what)
		return
	await _tap(KEY_ESCAPE)
	await _wait(0.2)
	if get_tree().paused or MinigameAssist.is_open():
		_fail("Esc doesn't carry on after %s" % what)


func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--game="):
			only = a.trim_prefix("--game=")
	SaveGame.new_game()
	for id: String in MinigameSpots.minigames():
		if only != "" and id != only:
			continue
		var failed_before := _fails
		get_tree().change_scene_to_file(HOME)
		await _wait(1.0)
		for box in get_tree().get_nodes_in_group(&"dialogue_box"):
			box.free()
		var on_root := get_tree().root.get_child_count()
		await MinigameLink.start_game(get_tree(), id, HOME, Vector2(960, 800), Vector2.DOWN)
		if not MinigameLink.active():
			_fail("%s doesn't start" % id)
			continue
		await _wait(0.4)
		ButtonHints.on_pad = true
		ButtonHints._known = true
		Input.joy_connection_changed.emit(0, false)
		await _paused_by("pulling the pad out of " + id)
		await _tap(KEY_SPACE)
		await _wait(2.0)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		await _paused_by("an alt-tab in " + id)
		var until := _t + 14.0
		while _t < until and MinigameLink.active():
			await _mischief()
		OS.delay_msec(3000)
		await _wait(1.0)
		_hands_off()
		for tries in 12:
			if not MinigameLink.active() and not ScreenChanger.busy and not get_tree().paused:
				break   # paused: he left early, and the monkey opened the quest log or the like back in the world
			await _tap(KEY_ESCAPE, 0.1 if get_tree().paused else 1.0)
			await _wait(0.3)
		await _wait(1.0)
		if MinigameLink.active() or get_tree().paused or absf(Engine.time_scale - 1.0) > 0.01 \
				or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != HOME:
			_fail("%s doesn't let go; showing: %s" % [id, get_tree().root.find_children("*", "CanvasLayer", true, false).filter(
					func(c: CanvasLayer) -> bool: return c.visible).map(func(c: CanvasLayer) -> String: return String(c.get_path()))])
			break
		print("GAMES %s: %s, %d extra on the root" % [id, "ok" if _fails == failed_before else "FAIL", get_tree().root.get_child_count() - on_root])
	if only == "" or only == "murk":
		await _murk()
	print("GAMES RESULT ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _menu_after(what: String, wanted: bool) -> void:
	await _wait(0.5)
	if PauseMenu.is_open != wanted or get_tree().paused != wanted:
		_fail("%s: the pause menu is %s" % [what, "open" if PauseMenu.is_open else "shut"])
	if PauseMenu.is_open:
		PauseMenu.close()
		await _wait(0.8)


func _murk() -> void:
	var failed_before := _fails
	StorySpine.jump("wk_murk")
	GameState.set_flag("cutscene:general_glimpse")
	ScreenChanger.go(WORLD, &"")
	await _wait(3.0)
	await _settle()
	var town := _world()
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _menu_after("an alt-tab while walking", false)
	GameState.set_flag("murk_arrived")
	town._pip.position = Vector3(Cinema3D.MURK_AT.x + 9.5, 0.0, Cinema3D.MURK_AT.y + 2.5)
	var until := _t + 20.0
	while _t < until and not (town.murk_fight.fighting and PauseMenu.can_open()):
		await _wait(0.2)
	if not town.murk_fight.fighting:
		_fail("the murk fight doesn't start")
		return
	await _wait(2.0)
	await _settle()   # the murk's arrival plays first
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _menu_after("an alt-tab in the murk fight", true)
	ButtonHints.on_pad = true
	ButtonHints._known = true
	Input.joy_connection_changed.emit(0, false)
	await _menu_after("pulling the pad out in the murk fight", true)
	print("GAMES murk: ", "ok" if _fails == failed_before else "FAIL")
