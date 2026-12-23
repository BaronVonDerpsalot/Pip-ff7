extends "res://scripts/wickwater_3d.gd"
## The market clock (THE-308): does it strike by itself, does everybody dance and go back, do they deny it?
##   godot --headless --fixed-fps 30 --path . res://tools/clock_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/clock_probe/probe.tscn -- --out=<dir>    (pictures)


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(out: String, name_: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("SHOT ", name_, " ", clock.state, " %.1f" % clock._t)


func _go() -> void:
	var out := _arg_value("--out=")
	if out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.set_flag("firefly_joined")
	var c: Vector2 = squares["A"]["c"]
	var at := c + Vector2(4.0, 9.0)
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_check(await _wait_ready(["A"] as Array[String], 200.0), "the market is built")
	await _secs(3.0)
	_cam_yaw = 0.35
	var t0 := 0.0
	if out != "":
		clock.begin()
	while clock.state == "idle" and t0 < 60.0:
		await _secs(0.5)
		t0 += 0.5
	_check(clock.state == "striking", "it strikes by itself after %.0f s, %d to dance" % [t0, clock.dancers.size()])
	var who := clock.dancers.duplicate()
	if out != "":
		await _secs(3.0)
		_snap(out, "strike")
		print("ROWS ", clock.dancers.filter(func(d: Dictionary) -> bool: return d.has("to")).size())
	while clock.state == "striking":
		await get_tree().process_frame
	var legs := 0
	await _secs(1.0)
	for d: Dictionary in who:
		legs += int(d["legs"])
	_check(legs >= 5, "%d of %d dance, the rest hop" % [legs, who.size()])
	if out != "":
		for i in 9:
			_snap(out, "dance_%d" % i)
			await _secs(2.2)
	while clock.state == "dancing":
		await get_tree().process_frame
	await _secs(0.7)
	if out != "":
		_snap(out, "held")
	while clock.state == "held":
		await get_tree().process_frame
	_check(_firefly.chat.talking(), "Pip and Firefly remark on it")
	if out != "":
		await _secs(1.5)
		_snap(out, "after")
	var stuck := 0
	var denied := 0
	for d: Dictionary in who:
		if not is_instance_valid(d["body"]):
			continue
		denied += int(ClockStrikes.denial(d["n"]) != "")
		var a: AnimationPlayer = d["anim"]
		stuck += int(d["n"].has("reacting") or (a != null and (a.has_meta("dancing") or a.has_meta("acting"))))
	_check(stuck == 0 and denied == who.size(), "all let go (%d stuck), %d deny it" % [stuck, denied])
	_check(int(GameState.get_flag("clock_jigs", 0)) == 1 and not district_music.held, "counted, and the music is the district's again")
	var before: Array[Vector3] = []
	for d: Dictionary in who:
		before.append(d["n"]["pos"])
	await _secs(12.0)
	var moved := 0
	for i in who.size():
		moved += int(before[i].distance_to(who[i]["n"]["pos"]) > 0.3)
	_check(moved > 0, "%d of them have walked on" % moved)
	clock.begin()
	await _secs(5.5)
	_story.busy = true if out == "" else false
	await _secs(0.3)
	_check(clock.state == "idle" or out != "", "a talk stops it")
	get_tree().quit()
