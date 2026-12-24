extends "res://tools/playthrough_bot/bot.gd"
## The Prologue's marsh, played badly on purpose (THE-241): running for the way out the moment it opens, turning back at
## once, holding the fart button into a scene, opening the menu in the middle of one, and loading halfway. Each case sets
## up its own screen, then uses buttons only.
##   godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/bot.tscn -- --bot --stress [--case=<name>]
## Run it under xvfb-run too when the picture matters. Read the `BOT ... FAIL` lines and `BOT RESULT`.

const S := "res://scenes/screens/m1_%s_morning_01.tscn"
const CASES: Array[String] = ["rush", "turn_back", "hold_fart", "menu_mid", "load_mid", "load_before_firefly", "mash", "credits", "minigames"]
## Each painted screen, the entry Pip comes in by, and what must have played when he leaves it.
const MARSH: Array[Array] = [["arrival", &"", ["pr_first_puddle"]], ["sign", &"bottom", ["pr_first_tub"]],
		["lilypad_pool", &"bottom_25", ["pr_fairy_and_frog", "pr_firefly_arrives", "pr_spread_the_light"]],
		["light_in_mist", &"bottom", ["pr_whos_her", "pr_squirrels_run", "pr_after_the_squirrel"]]]


func _play() -> void:
	get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	await _wait(2.0)
	for name_ in CASES:
		if _arg("--case=") in ["", name_]:
			_say("--- " + name_)
			await call("_case_" + name_)
	_finish()


## A run that has got as far as the marsh screen numbered `upto`, with Pip just coming onto it.
func _start_at(upto: int) -> void:
	_stick(Vector2.ZERO)
	while ScreenChanger.busy:
		await get_tree().process_frame
	SaveGame.clear_all()
	SaveGame.new_game()
	Inventory.ensure_started()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag("beat:pr_first_land")
	for i in upto:
		for beat: String in MARSH[i][2]:
			GameState.set_flag("beat:" + beat)
	if upto >= 1:
		GameState.set_flag("beat:pr_first_puddle")
	if upto >= 2:
		GameState.add_item("ice_cream_tub")
	if upto >= 3:
		_frog_awake()
	ScreenChanger.go(S % MARSH[upto][0], MARSH[upto][1])
	await ScreenChanger.arrived


func _frog_awake() -> void:
	GameState.set_flag(FireflyFollower.FLAG)
	GameState.set_npc_flag("frog_drummer", "woken")
	Villager._woken[S % "lilypad_pool" + ":FrogDrummer"] = true


func _played(upto: int) -> bool:
	return (MARSH[upto][2] as Array).all(func(b: String) -> bool: return Prologue.done(b))


func _until(done: Callable, limit := 120.0, mash := true) -> bool:
	var t := 0.0
	while t < limit and not done.call():
		if mash and DialogueBox.is_open(get_tree()):
			await _press("talk")
		elif mash and _asked_for_a_fart():
			await _press("fart", 0.05)
		await get_tree().physics_frame
		t += 1.0 / 30.0
	return done.call()


## Out of every scene, nothing may still have hold of Pip.
func _free(where: String) -> void:
	await _wait(0.6)
	var pip: Pip = (_scene() as Screen).pip
	_check(not pip.scripted and not pip.talking and not Cutscene.running and not pip.fart_power.charging,
			"%s: Pip is free again (scripted %s, talking %s, charging %s)" % [where, pip.scripted, pip.talking, pip.fart_power.charging])
	var from := pip.position
	var moved := false
	for push: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_stick(push)
		await _wait(0.4)
		moved = moved or pip.position != from  # looked at after each push: there and back can end exactly where it began
	_stick(Vector2.ZERO)
	_check(pip.gait != "creep" and moved, "%s: he walks (gait %s)" % [where, pip.gait])


func _wake() -> void:
	var screen := _scene() as Screen
	await _until(func() -> bool: return Prologue.done("pr_fairy_and_frog") and not Cutscene.running and not DialogueBox.is_open(get_tree()))
	await _walk_screen_to((screen.get_node("World/FrogDrummer") as Villager).position + Vector2(-90, 30), 60.0)
	await _press("fart", 0.05)
	await _until(func() -> bool: return GameState.get_npc_flag("frog_drummer", "woken") == true, 5.0)


## Runs for the way out as soon as the frog is awake, before Firefly is there.
func _case_rush() -> void:
	await _start_at(2)
	await _wake()
	var screen := _scene() as Screen
	await _until(func() -> bool: return not screen.pip.talking and not DialogueBox.is_open(get_tree()) and screen.get_node("World/FrogDrummer").is_walking(), 40.0)
	_say("free at %s, the frog still walking" % screen.pip.position)
	await _press("run_toggle")
	var exit := screen.get_node("Exits/top_85") as ScreenExit
	var c := Vector2.ZERO
	for p in exit.polygon:
		c += p / exit.polygon.size()
	await _walk_screen_to(c, 1.0, screen)
	await _wait(1.0)
	_say("then on %s, Firefly joined %s" % [_scene().name, GameState.get_flag(FireflyFollower.FLAG)])
	await _until(func() -> bool: return is_instance_valid(_scene()) and (_scene() != screen or _played(2)), 60.0)
	_check(_played(2) and GameState.get_flag(FireflyFollower.FLAG) == true, "rush: Firefly's scenes play before Pip can leave the pool")


## Turns round on each screen the moment he can move, goes back, and comes in again.
func _case_turn_back() -> void:
	for i in [1, 2, 3]:
		await _start_at(i)
		var here := S % MARSH[i][0]
		await _walk_screen(S % MARSH[i - 1][0])
		await _wait(1.5)
		var left := _scene().scene_file_path != here
		if left:
			await _until(func() -> bool: return not Cutscene.running and not DialogueBox.is_open(get_tree()))
			await _wait(1.0)
			await _walk_screen(here)
			await _wait_scene(here)
		if i == 2:
			await _wake()
		var ok := await _until(_played.bind(i))
		_check(ok, "turn_back: %s plays its scenes (he got out first: %s)" % [MARSH[i][0], left])
		await _free("turn_back " + String(MARSH[i][0]))


## Holds the fart button as a scene starts and lets go in the middle of it.
func _case_hold_fart() -> void:
	for i in [0, 1, 2, 3]:
		await _start_at(i)
		Input.parse_input_event(_fart(true))
		await _until(func() -> bool: return Cutscene.running, 10.0, false)
		await _wait(0.4)
		Input.parse_input_event(_fart(false))
		if i == 2:
			await _until(func() -> bool: return Prologue.done("pr_fairy_and_frog") and not Cutscene.running)
		else:
			await _until(_played.bind(i))
		await _until(func() -> bool: return not Cutscene.running)
		await _free("hold_fart " + String(MARSH[i][0]))


func _fart(down: bool) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = "fart"
	ev.pressed = down
	ev.strength = 1.0 if down else 0.0
	return ev


## Opens the menu whenever a scene leaves room for it, and lets a toot off from its Farts page.
func _case_menu_mid() -> void:
	for i in [0, 1, 2, 3]:
		await _start_at(i)
		if i == 2:
			await _wake()
		var opened := 0
		var t := 0.0
		while t < 150.0 and not _played(i):
			if DialogueBox.is_open(get_tree()):
				await _press("talk")
			elif opened >= 6 and _asked_for_a_fart():
				await _press("fart", 0.05)
			elif Cutscene.running and opened < 6 and PauseMenu.can_open():
				await _press("menu")
				await _wait(0.3)
				if PauseMenu.is_open:
					opened += 1
					await _press("move_down")
					await _press("talk")  # Farts
					await _press("talk")  # Toot
					await _wait(0.2)
					if PauseMenu.is_open:
						await _press("menu")
			await _wait(0.1)
			t += 0.1
		_check(_played(i), "menu_mid: %s plays through with the menu opened %d times in it" % [MARSH[i][0], opened])
		await _until(func() -> bool: return not Cutscene.running)
		await _free("menu_mid " + String(MARSH[i][0]))


## Loads the autosave from the middle of a scene: it must play again, from the start, once.
func _case_load_mid() -> void:
	for i in [1, 2, 3]:
		await _start_at(i)
		await _until(func() -> bool: return DialogueBox.is_open(get_tree()), 20.0, false)
		_check(SaveGame.has_save(SaveGame.AUTOSAVE), "load_mid: coming onto %s autosaves" % MARSH[i][0])
		SaveGame.load_slot(SaveGame.AUTOSAVE)
		await ScreenChanger.arrived
		_check(not Cutscene.running, "load_mid: nothing still thinks a scene plays")
		if i == 2:
			await _wake()
		_check(await _until(_played.bind(i)), "load_mid: %s plays again after loading" % MARSH[i][0])
		_check(GameState.item_count("ice_cream_tub") == 1, "load_mid: one tub of ice cream, not %d" % GameState.item_count("ice_cream_tub"))
		await _free("load_mid " + String(MARSH[i][0]))


## Saves with the frog awake and Firefly not yet there, and loads that.
func _case_load_before_firefly() -> void:
	await _start_at(2)
	await _wake()
	var frog := _scene().get_node("World/FrogDrummer") as Villager
	await _until(frog.is_walking, 40.0)
	_check(SaveGame.save(1, _scene()), "load_before_firefly: saved")
	SaveGame.load_slot(1)
	await ScreenChanger.arrived
	_check(await _until(_played.bind(2)), "load_before_firefly: Firefly still comes")
	await _free("load_before_firefly")


## Every button at once, all the way through.
func _case_mash() -> void:
	seed(7)
	for i in [0, 1, 2, 3]:
		await _start_at(i)
		if i == 2:
			await _wake()
		var here := _scene()
		var t := 0.0
		while t < 150.0 and not _played(i) and _scene() == here:
			await _press(["talk", "talk", "talk", "fart", "run_toggle", "creep", "move_up", "move_left", "cancel"][randi() % 9])
			await get_tree().process_frame
			t += 0.05
		_check(_played(i), "mash: %s plays through" % MARSH[i][0])
		if _scene() == here:
			await _until(func() -> bool: return not Cutscene.running)
			await _free("mash " + String(MARSH[i][0]))


## Options > Credits from the middle of the game: Pip comes back to where he stood, with the run as it was.
func _case_credits() -> void:
	for path: String in [S % "sign", "res://scenes/marsh_arrival_3d.tscn", "res://scenes/prologue_overworld.tscn", WICKWATER]:
		await _start_at(1)
		GameState.set_flag("beat:pr_first_tub")
		GameState.set_flag("beat:pr_overworld")
		if path != _scene().scene_file_path:
			ScreenChanger.go(path, &"")
			await ScreenChanger.arrived
			if path == WICKWATER:
				await _world_ready()
			await _click_through(2.0)
		_stick(Vector2(0.4, -1.0).normalized())
		await _wait(2.5)
		_stick(Vector2.ZERO)
		await _wait(0.3)
		var was := SaveGame.spot_of(_scene())
		var flags := GameState.flags.duplicate(true)
		var menu := OptionsMenu.open(get_tree())
		await _wait(0.3)
		for row: Dictionary in menu.call("_main_rows"):
			if row["name"] == "Credits":
				(row["press"] as Callable).call()
		await _wait_scene("res://scenes/credits.tscn")
		Input.action_press("talk")
		var t := 0.0
		while t < 200.0 and not (_scene() as Credits).is_on_dedication():
			await _wait(0.5)
			t += 0.5
		Input.action_release("talk")
		await _wait(6.0)
		await _press("talk")
		await _wait_scene(path, 90.0)
		if path == WICKWATER:
			await _world_ready()
		await _wait(0.5)
		var now := SaveGame.spot_of(_scene())
		var far: float = now["position"].distance_to(was["position"]) if not now.is_empty() and not was.is_empty() else INF
		_check(far < (5.0 if path.contains("screens") else 1.0), "credits: back on %s, %.1f from where he was (was %s, now %s)" % [path.get_file(), far, was.get("position"), now.get("position")])
		_check(GameState.flags == flags, "credits: the run is as it was")


## Into the minigame each later screen offers once its scenes are over, out again, then on to the next screen.
func _case_minigames() -> void:
	for i in [2, 3]:
		await _start_at(i)
		for beat: String in MARSH[i][2]:
			GameState.set_flag("beat:" + beat)
		_frog_awake()
		var here := S % MARSH[i][0]
		await _walk_screen(S % MARSH[i - 1][0])
		await _wait_scene(S % MARSH[i - 1][0])
		await _wait(1.0)
		await _walk_screen(here)
		await _wait_scene(here)
		await _wait(1.0)
		var screen := _scene() as Screen
		var hosts := get_tree().get_nodes_in_group(&"minigame_spots")
		_check(hosts.size() == 1, "minigames: %s has its host" % MARSH[i][0])
		if hosts.is_empty():
			continue
		await _walk_screen_to((hosts[0] as Node2D).position + Vector2(0, 40), 30.0)
		OS.delay_msec(700)  # a host ignores Talk for its first 0.6 s by the real clock, and this run goes faster than that
		var was := screen.pip.position
		var host_at := (hosts[0] as Node2D).position
		await _press("talk")
		for k in 60:   # the host has something to say first, then it opens
			await _wait(0.4)
			if _scene() != null and _scene().scene_file_path != here:
				break
			if DialogueBox.is_open(get_tree()):
				await _press("talk")
		await _wait(3.0)
		var game := _scene().scene_file_path
		_check(game != here, "minigames: Talk opens it (%s; Pip at %s, host at %s)" % [game.get_file(), was, host_at])
		Input.action_press("ui_cancel")
		await _wait(1.2)
		Input.action_release("ui_cancel")
		if not await _wait_scene(here, 10.0):
			continue
		_check((_scene() as Screen).pip.position.distance_to(was) < 5.0, "minigames: back where he stood")
		_check(not OptionsMenu.is_open() and not get_tree().paused, "minigames: the button that left it opened nothing")
		OS.delay_msec(700)   # by the real clock again
		await _wait(1.0)
		await _click_through(2.0)   # and something to say about how it went
		await _free("minigames " + String(MARSH[i][0]))
		var on := "res://scenes/prologue_overworld.tscn" if i == 3 else S % MARSH[i + 1][0]
		await _walk_screen(on)
		_check(await _wait_scene(on), "minigames: and on past the host")
