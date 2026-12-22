extends "res://scripts/wickwater_3d.gd"
## Looks at the murk fight: xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility
##   --audio-driver Dummy --fixed-fps 20 res://scratch/murk_fight/shot.tscn -- --murk --shot=<dir> [--every=6]
## `--murk` alone, headless, only plays it through.


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--murk"):
		_murk.call_deferred()
	else:
		super(args)


func _murk() -> void:
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_murk")
	GameState.set_flag("murk_arrived")
	GameState.set_flag("cutscene:murk_arrives")
	QuestLog.refresh(true)
	QuestLog.start("murk_push")
	StorySpine.mark_linked()   # no link talks over the pictures
	var where := _story_squares()
	print("GO ", await _go_to_npc("organ_1", where["organ_1"]))
	_sync_story_light()
	if _shot_dir != "":
		DirAccess.make_dir_recursive_absolute(_shot_dir)
		_snap()
	for b: Dictionary in _active_blockers:
		if (b["c"] as Vector2).distance_to(Vector2(-7.9, 185.4)) < float(b.get("r", 3.0)) + 1.5:
			print("NEAR ", b)
	if args_has("--stop"):
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()
		return
	await _murk_fight_through()
	await get_tree().create_timer(1.0).timeout
	print("DONE woken ", VillagerTracker.woken_count("Organ"), " busy ", _story.busy, " fails ", _fails)
	get_tree().quit()


func _snap() -> void:
	var every := float(_arg_value("--every=")) if _arg_value("--every=") != "" else 6.0
	var n := 0
	while is_inside_tree():
		RenderingServer.render_loop_enabled = false
		await get_tree().create_timer(every).timeout
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if not args_has("--full"):
			img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		print("PIP ", _pip.visible, _pip.position, _pip.scale, _pip_anim.current_animation, " song ", murk_fight.rules.song if murk_fight.rules != null else -1.0, " ", murk_fight.rules.awake() if murk_fight.rules != null else 0)
		img.save_jpg("%s/m_%03d.jpg" % [_shot_dir, n], 0.85)
		n += 1


func args_has(a: String) -> bool:
	return OS.get_cmdline_user_args().has(a)
