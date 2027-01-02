extends Node
## Item 337 as the user gets it: a save that has beaten the old one jumps to it in Tidesend and walks in, and the entrance plays.
##   xvfb-run -a godot --path . --fixed-fps 60 res://scratch/swamp_wood/jump.tscn -- --pics=<dir>     (headless: no pictures)

var _dir := ""
var which := "old_one"


func _ready() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print(("PASS  " if good else "FAIL  ") + what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(named: String) -> void:
	if _dir == "":
		return
	RenderingServer.render_loop_enabled = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])
	RenderingServer.render_loop_enabled = false


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			_dir = a.trim_prefix("--pics=")
		if a.begins_with("--item="):   # arms, jar_arm, way_out: a picture of where the jump lands
			which = a.trim_prefix("--item=")
	var stand_in := Node.new()   # a jump frees the current scene, and this has to outlive it
	get_tree().root.add_child(stand_in)
	get_tree().current_scene = stand_in
	SaveGame.autosave_enabled = false
	ReviewList.store = ProjectSettings.globalize_path("user://jump_old_one/")
	for flag: String in ["wood_free", "wood_old", "wood_posts", "wood_stump", "wood_camp1", "wood_camp2"]:
		GameState.set_flag(flag)
	await _frames(3)
	ReviewList.install(get_tree())
	await _frames(3)
	RenderingServer.render_loop_enabled = false
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/swamp_wood_%s.json" % which))
	item["id"] = "swamp_wood_" + which
	await ReviewList._current.jump(item)
	if which != "old_one":   # only where it lands
		await _frames(60)
		await _shot("jump_" + which)
		get_tree().quit()
		return
	var wild: Node3D
	for i in 1500:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s != null and s.get("here") is Node3D and bool(s.get("here").get("built")) and not ScreenChanger.busy and s.get("here").has_node("SwampWood"):
			wild = s.get("here")
			break
	_ok(wild != null, "it lands in the wild")
	if wild == null:
		get_tree().quit()
		return
	var wood: SwampWood = wild.get_node("SwampWood")
	await _frames(90)
	_ok(not wood._busy and not GameState.get_flag("wood_old") and wood.old_hurt == 0, "outside his clearing, with him unbeaten, at %s" % wood._pip())
	await _shot("jump_1")
	Input.action_press("move_up")
	for i in 600:
		await _frames(1)
		if wood._busy:
			break
	Input.action_release("move_up")
	_ok(wood._busy, "walking straight on starts it")
	await _frames(240)
	_ok(wood.finale.playing, "and it plays")
	await _shot("jump_2")
	get_tree().quit()
