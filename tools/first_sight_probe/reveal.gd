extends Node
## Walks Pip out of the Prologue into Wickwater and checks the first sight of it (scripts/first_sight.gd, THE-247).
## Logic, no display: `godot --headless --fixed-fps 20 --path . res://tools/first_sight_probe/reveal.tscn -- --case=full`
## (cases: full, skip, early = skipped while the cover is up, load = save, load and walk in again).
## `--few` with --shots takes four pictures instead of a strip.
## Pictures: `xvfb-run -a godot --fixed-fps 10 --resolution 960x540 ... -- --case=full --shots=<dir>`.
## `--low` runs it on the Low graphics tier.
## Set XDG_DATA_HOME to a scratch folder: it writes a save.

const WICKWATER := "res://scenes/wickwater_3d.tscn"

var _fails := 0
var _shots := ""


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	get_tree().current_scene = null
	_shots = _arg("--shots=", "")
	var how := _arg("--case=", "full")
	if OS.get_cmdline_user_args().has("--low"):
		Quality.set_tier(Quality.Tier.LOW)
	GameState.reset()
	QuestLog.refresh(true)
	await _walk_in()
	var fs := _first_sight()
	_check(fs != null, "walking in from the Prologue starts the first sight")
	if fs != null:
		await _watch(fs, how)
		if how == "load":
			await _load_again()
	print("PROBE RESULT ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails, " ", how)
	get_tree().quit(mini(_fails, 1))


func _walk_in() -> void:
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != FirstSight.FROM:
		get_tree().change_scene_to_file(FirstSight.FROM)
		await get_tree().scene_changed
		await get_tree().process_frame
	ScreenChanger.go(WICKWATER, &"")
	await get_tree().scene_changed
	await get_tree().process_frame


func _first_sight() -> FirstSight:
	return get_tree().current_scene.get_node_or_null("FirstSight") as FirstSight


func _watch(fs: FirstSight, how: String) -> void:
	var w := get_tree().current_scene
	var story: Story3D = w.get("_story")
	var cam: Camera3D = w.get("_cam")
	_check(fs.revealed, "it is the full reveal")
	_check((w.call("save_spot") as Dictionary).is_empty(), "nothing can save while it plays")
	var frames := 0
	var flight := 0
	var worst_step := 0.0
	var draws := 0.0
	var lowest := INF
	var last := Vector3.INF
	while is_instance_valid(fs) and story.busy and not DialogueBox.is_open(get_tree()) and frames < 3000:
		frames += 1
		if how == "early" and frames == 20:   # past the last of the Prologue's fade, when a press starts to count
			_press("cancel")
		if not w.get("_cam_follow"):
			flight += 1
			if flight == 1:
				print("  covered for %.1f s, still missing: %s" % [fs.covered_s, fs.missing])
				_check(fs.missing.is_empty(), "every street in view was built before the cover lifted")
			if last != Vector3.INF:
				worst_step = maxf(worst_step, last.distance_to(cam.position))
			last = cam.position
			lowest = minf(lowest, cam.position.y - float(w.call("_ground_y", cam.position.x, cam.position.z)))
			draws = maxf(draws, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if how == "skip" and flight == 40:
				_press("talk")
			if _shots != "" and (flight in [18, 40, 76, 100] if OS.get_cmdline_user_args().has("--few") else flight % 11 == 3):
				await _shot("f%03d" % flight)
		elif _shots != "" and flight == 0 and frames == 25:
			await _shot("card")
		await get_tree().process_frame
	_check(frames < 3000, "it ends (%d frames, %d of them flying)" % [frames, flight])
	if flight > 0:
		_check(worst_step < 4.5, "the camera never jumps (longest step %.1f m)" % worst_step)
		_check(lowest > 2.0, "the camera stays clear of the ground (lowest %.1f m)" % lowest)
		print("  most draw calls in a frame: %d" % int(draws))
	_check(fs.skipped == (how in ["skip", "early"]), "skipped only when asked")
	var pip: Node3D = w.get("_pip")
	var at := Vector2(pip.position.x, pip.position.z)
	_check(at.distance_to(FirstSight.WALK_TO) < 1.0, "Pip stands inside the gate (%.1f, %.1f)" % [at.x, at.y])
	_check(w.get("_cam_follow"), "the camera is back on Pip")
	_check(get_viewport().disable_3d == false, "the picture is drawn again")
	# her lines, then Pip is free
	for i in 600:
		if DialogueBox.is_open(get_tree()):
			break
		await get_tree().process_frame
	_check(DialogueBox.is_open(get_tree()), "Firefly speaks")
	if _shots != "":
		await _shot("talk")
	for i in 1500:
		if not story.busy and not DialogueBox.is_open(get_tree()):
			break
		if i % 6 == 0:
			_press("talk")
		await get_tree().process_frame
	for i in 1200:   # Firefly lingers before she tucks herself in, and only then is it over
		if not story.busy and _first_sight() == null:
			break
		await get_tree().process_frame
	_check(not story.busy and _first_sight() == null, "Pip is free and nothing is left behind")
	_check((w.get("_map_hud") as CanvasLayer).visible, "the map is back")
	_check(not (w.call("save_spot") as Dictionary).is_empty(), "he can save")
	if _shots != "":
		await _shot("free")
	print("  draw calls once he is walking: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var from := pip.position
	Input.action_press("move_up")
	for i in 15:
		await get_tree().process_frame
	Input.action_release("move_up")
	var went := pip.position - from
	var way := FirstSight.WALK_TO - FirstSight.WALK_FROM
	_check(Vector2(went.x, went.z).normalized().dot(way.normalized()) > 0.8, "up on the stick walks him into the village (%.1f m)" % went.length())


## Saves in the village, loads it, then goes back to the Prologue's road and in again: neither plays it twice.
func _load_again() -> void:
	SaveGame.autosave(get_tree().current_scene)
	for i in 30:
		await get_tree().process_frame
	var kept := GameState.to_dict()
	_check(kept["flags"].has(FirstSight.FLAG), "the save remembers it")
	GameState.reset()
	GameState.from_dict(kept)
	get_tree().change_scene_to_file(FirstSight.FROM)
	await get_tree().scene_changed
	await get_tree().process_frame
	await _walk_in()
	var fs := _first_sight()
	_check(fs == null or not fs.revealed, "walking in a second time doesn't play it")


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_shots)
	get_viewport().get_texture().get_image().save_jpg(_shots.path_join(shot_name + ".jpg"), 0.88)


func _check(ok: bool, what: String) -> void:
	print("PASS  " if ok else "FAIL  ", what)
	if not ok:
		_fails += 1
