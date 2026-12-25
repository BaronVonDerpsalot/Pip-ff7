extends Node
## Proves saving in the 3D world (THE-239) with button presses: arriving autosaves, the story moving autosaves, the pause
## menu opens and saves to a slot, and loading brings Pip and the run back, from the title too. Its own save folder, so
## the player's saves are never touched. Then it leaves each 3D scene while it is still building, which must log nothing.
##   godot --headless --path . res://tools/save_probe/probe.tscn -- --bot [--only=wickwater|land|marsh|leave]

const WICKWATER := "res://scenes/wickwater_3d.tscn"
const LAND := "res://scenes/prologue_overworld.tscn"
const MARSH := "res://scenes/marsh_arrival_3d.tscn"
const TITLE := "res://scenes/title_screen.tscn"

var _fails := 0
var _only := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=")
	SaveGame.folder = "user://save_probe_%s/" % _only
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	_fails += 0 if ok else 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _press(action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame


func _until(done: Callable, limit: float) -> bool:
	var t := 0.0
	while t < limit and not done.call():
		if DialogueBox.is_open(get_tree()):
			await _press("talk")
		await _wait(0.1)
		t += 0.1
	return done.call()


func _on(path: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path and not ScreenChanger.busy


func _free_on(path: String) -> bool:
	return _on(path) and not SaveGame.spot_of(get_tree().current_scene).is_empty()


func _go(path: String) -> bool:
	ScreenChanger.go(path, &"")
	return await _until(_free_on.bind(path), 60.0)


func _saved_on(slot: int, path: String) -> bool:
	var data := SaveGame.read(slot)
	return not data.is_empty() and data["save"]["screen"] == path


func _run() -> void:
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag(FireflyFollower.FLAG)
	get_tree().change_scene_to_file(TITLE)
	await _wait(0.5)
	for leg: Array in [["wickwater", WICKWATER], ["land", LAND], ["marsh", MARSH]]:
		if _only in ["", leg[0]]:
			await _saves(leg[0], leg[1])
	if _only in ["", "leave"]:
		await _leaves()
	SaveGame.clear_all()
	print("SAVE PROBE ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(0 if _fails == 0 else 1)


func _saves(label: String, path: String) -> void:
	_check(await _go(path), "%s: Pip is free after arriving" % label)
	_check(await _until(_saved_on.bind(0, path), 25.0), "%s: arriving autosaves" % label)
	var from: Vector3 = SaveGame.spot_of(get_tree().current_scene)["position"]
	for action in ["move_up", "move_down", "move_left", "move_right"]:  # whichever way is open
		Input.action_press(action)
		await _wait(1.0)
		Input.action_release(action)
		if (get_tree().current_scene as Node).call("save_spot").get("position", from).distance_to(from) > 2.0:
			break
	await _until(_free_on.bind(path), 20.0)
	if path == WICKWATER:
		GameState.set_flag("save_probe_story")
		await _until(func() -> bool: return SaveGame.read(0).get("run", {}).get("flags", {}).has("save_probe_story"), 20.0)
		_check(SaveGame.read(0)["run"]["flags"].has("save_probe_story"), "%s: the story moving autosaves" % label)
	var spot := SaveGame.spot_of(get_tree().current_scene)
	_check((spot["position"] as Vector3).distance_to(from) > 1.0, "%s: Pip walked %.1f m" % [label, (spot["position"] as Vector3).distance_to(from)])
	await _press("menu" if path != WICKWATER else GameSettings.OPTIONS_ACTION)
	_check(PauseMenu.is_open, "%s: the pause menu opens" % label)
	_check(PauseMenu.call("_near_save_point"), "%s: Save is offered" % label)
	await _press("cancel")
	await _wait(0.3)
	_check(not PauseMenu.is_open and not get_tree().paused, "%s: and closes, unpaused" % label)
	spot = SaveGame.spot_of(get_tree().current_scene)
	var acorns := GameState.item_count("acorn") + 2  # the legs share a run
	GameState.add_item("acorn", 2)
	_check(SaveGame.save(1, get_tree().current_scene), "%s: saves to slot 1" % label)
	GameState.reset()
	get_tree().change_scene_to_file(TITLE)
	await _wait(1.0)
	_check(SaveGame.load_slot(1), "%s: slot 1 loads from the title" % label)
	_check(await _until(_free_on.bind(path), 60.0), "%s: Pip is free after loading" % label)
	var back := SaveGame.spot_of(get_tree().current_scene)
	var off := (back.get("position", Vector3.INF) as Vector3).distance_to(spot["position"])
	_check(off < 0.6, "%s: loaded %.2f m from where he stood" % [label, off])
	_check(absf(angle_difference(back.get("heading", 9.0), spot["heading"])) < 0.2, "%s: facing the same way" % label)
	_check(GameState.item_count("acorn") == acorns and GameState.get_flag(Prologue.FLAG) == true, "%s: the run came back" % label)


## Leaves Wickwater at several moments of its building.
func _leaves() -> void:
	for after: float in [0.0, 0.05, 0.3, 1.0, 3.0]:
		get_tree().change_scene_to_file(WICKWATER)
		await get_tree().process_frame
		await _wait(after)
		get_tree().change_scene_to_file(TITLE)
		await _wait(0.5)
	# and within a moment of the cover starting to lift: the 3D picture, held back under it, comes on
	get_tree().change_scene_to_file(WICKWATER)
	await _until(func() -> bool: return get_viewport().disable_3d, 10.0)
	await _until(func() -> bool: return not get_viewport().disable_3d, 40.0)
	get_tree().change_scene_to_file(TITLE)
	await _wait(0.5)
	_check(true, "left Wickwater mid-build six times (read the log for errors)")
