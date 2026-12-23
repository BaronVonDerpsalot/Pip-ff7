extends "res://scripts/wickwater_3d.gd"
## The prompts out in the world, with the button drawn in them (THE-283): a talk, a minigame's host, a door and the race's
## Run, on the pad and on the keyboard, and what they cost to draw.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 10 --resolution 1920x1080 --path . res://tools/ui/world_prompt_probe/probe.tscn -- --out=<dir>

const SQUARE := "BG.f2"   # Lantern Launch: a story spot and a minigame's host in one square
var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _draws() -> int:
	RenderingServer.force_draw(false)
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _show(what: String, prompt: WorldPrompt) -> void:
	for on_pad: bool in [true, false]:
		ButtonHints._known = true
		ButtonHints.on_pad = on_pad
		for i in 4:
			await get_tree().process_frame
		var held := "pad" if on_pad else "keys"
		var caps := prompt._row.get_children().filter(func(c: Node) -> bool: return c is ButtonHints.Cap)
		_check(prompt.is_visible_in_tree() and caps.size() == 1, "%s, %s: '%s'" % [what, held, prompt.text])
		if _out == "":
			continue
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, what, held], 0.92)
		if on_pad:
			var on := _draws()
			prompt.modulate.a = 0.0
			print("COST %s: draws %d with the prompt, %d without" % [what, on, _draws()])
			prompt.modulate.a = 1.0


func _stand(p: Vector2, look: Vector2) -> void:
	_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
	var way := look - p
	_pip.rotation.y = atan2(way.x, way.y)
	_cam_yaw = atan2(-way.x, -way.y)
	await get_tree().create_timer(1.5).timeout


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	clock.set_process(false)
	_shot_dir = ""
	var s := lanterns.stand
	_pip.position = Vector3(s.x, _ground_y(s.x, s.y), s.y)
	_update_stream(true)
	_check(await _wait_ready([SQUARE] as Array[String], 240.0), "%s is built" % SQUARE)
	await _stand(s, lanterns.launch)
	await _show("talk", _hint_label)
	for sp: Dictionary in _active_spots:
		var at := Vector2(sp["pos"].x, sp["pos"].z)
		await _stand(at + (squares[SQUARE]["c"] as Vector2 - at).normalized() * 1.8, at)
		if not _spot_near().is_empty() and _story_npc_near() == "":
			await _show("host", _spot_label)
			_check(_hint_label.text == "", "only one prompt at a time")
			break
	_spot_label.say("")
	_run = false
	set_physics_process(false)   # with no race on, the story would put it away again
	_update_race_label(true, 2)
	await _show("race", _race_run)
	_run = true
	_update_race_label(true, 2)
	_check(not _race_run.visible, "Run! goes once he runs")
	_update_race_label(false)
	set_physics_process(true)
	# a door: the first way in that is built round here, or the way out by the gate
	for m: Dictionary in _active_markers:
		if m["interior"] != "" or String(m.get("exit_to", "")) != "":
			var at := Vector2(m["pos"].x, m["pos"].z)
			await _stand(at + Vector2(0, 1.0), at)
			if _story_npc_near() == "":
				await _show("door", _hint_label)
				break
	get_tree().quit()
