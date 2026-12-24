extends "res://scripts/wickwater_3d.gd"
## Plays the canon questions (lines/canon.txt) as the game opens them, and pictures each one as its answers come up:
## xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy
##   --fixed-fps 20 res://scratch/canon/shot.tscn -- --canon --shot=<dir>     (headless without --shot: only plays them)

var _shots := 0


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--canon"):
		_canon.call_deferred()
	else:
		super(args)


func _canon() -> void:
	Canon.minutes = "user://canon_probe.txt"
	DirAccess.remove_absolute(Canon.minutes)
	RenderingServer.render_loop_enabled = false
	_story.links_on = false
	await _at_chapter("wk_tutorial")
	GameState.set_flag("firefly_joined")
	var where := _story_squares()
	_check(await _go_to_npc("ondine_twitch", where["ondine_twitch"]), "at Twitch")
	await _story_click()
	await _play("twitch", 1)
	_check(Canon.holds("business") and Canon.holds("crate=none"), "her form is filled in")
	await _story_click()
	await _play("back", 0)
	_check(GameState.get_flag("form_read_back") == true, "she read it back")
	for q: Array in [["wk_tutorial", "canon_warm", "she"], ["wk_festival_prep", "canon_first", "first"], ["wk_road", "canon_looking", "looking"]]:
		if q[0] != "wk_tutorial":
			await _at_chapter(q[0])
		_story.links_on = true
		while StorySpine.pending_link() != "":
			StorySpine.mark_linked()
		_check(not _story.busy and not GameState.get_flag("cutscene:" + q[1]), "%s waits" % q[1])
		_story._free_s = 60.0
		var t := 0.0
		while not _story.busy and t < 20.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		_check(GameState.get_flag("cutscene:" + q[1]) == true, "%s comes by itself" % q[1])
		_story.links_on = false
		await _play(q[1], 2)
		_check(Canon.holds(q[2]) and _cam_follow, "%s is answered, and the camera is back" % q[1])
	print(FileAccess.get_file_as_string(Canon.minutes))
	DirAccess.remove_absolute(Canon.minutes)
	print("CANON ", "PASS" if _fails.is_empty() else "FAIL %s" % [_fails])
	get_tree().quit()


## Opens a chapter but keeps what has been picked so far.
func _at_chapter(id: String) -> void:
	var kept := GameState.flags.duplicate()
	StorySpine.jump(id)
	for f: String in kept:
		if f.begins_with("canon:") or f.begins_with("cutscene:canon") or f == "firefly_joined":
			GameState.flags[f] = kept[f]
	for t: Dictionary in _story.read_triggers():   # nothing else's scene in the middle of these
		if not String(t.get("cutscene", "")).begins_with("canon_"):
			GameState.flags["cutscene:" + String(t.get("cutscene", ""))] = true
	_sync_story_light()
	await get_tree().process_frame


## Presses on through whatever is being said, taking answer `pick` every time.
func _play(id: String, pick: int) -> void:
	var t := 0.0
	while (_story.busy or _greeting or t < 1.0) and t < 150.0:
		for box: DialogueBox in get_tree().current_scene.find_children("*", "DialogueBox", true, false):
			if box._choices.is_empty() or box._revealing():
				if box._revealing():
					print("  ", box._lines[box._at].speaker, ": ", box._lines[box._at].text)
				continue
			await get_tree().create_timer(0.6).timeout
			box._choice = pick
			box._show_choices()
			await _snap(id)
		await _story_click()
		t += 0.25


func _snap(id: String) -> void:
	if _shot_dir == "":
		return
	_shots += 1
	if id == "twitch" and _shots != 3:
		return
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/%s_%d.jpg" % [_shot_dir, id, _shots], 0.85)
	RenderingServer.render_loop_enabled = false
