extends "res://scripts/wickwater_3d.gd"
## The goslings (THE-308): do they hatch, follow in a line, copy a fart one by one, and can Pip give them back and keep one?
##   godot --headless --fixed-fps 30 --path . res://tools/gosling_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/gosling_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _to_nest() -> void:
	var stand := npc_stand(GoslingNest.ID)
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	await _secs(0.6)


## Talks to the nest, taking choice `pick`. Pictures of the lines in `shots`.
func _through(label: String, pick := 0, shots: Array = []) -> String:
	while not _story.can_talk():
		await _secs(0.1)
	_story.talk(GoslingNest.ID)
	var n := 0
	var said := ""
	while _story.busy and n < 40:
		await _secs(0.4)
		var found := get_tree().root.find_children("*", "DialogueBox", true, false)
		if found.is_empty():
			continue
		var box := found[0] as DialogueBox
		if n == 0:
			said = box.text_at(0)
		if n in shots:
			await _secs(1.2)
			_snap("%s_%02d" % [label, n])
		n += 1
		box._shown = 9999.0
		box._text.visible_characters = -1
		if box._choices.is_empty():
			box._next()
		else:
			box._choice = pick
			box._take_choice()
	await _secs(0.3)
	return said


func _is(said: String, conv: String) -> bool:
	return said == DialogueBox.load_conversation(conv, GoslingNest.FILE)[0]["text"]


## Walks him along the street in steps short enough that nobody thinks he jumped.
func _stroll_on(way: Vector2, metres: float, pace: float) -> void:
	var gone := 0.0
	_pip.rotation.y = atan2(way.x, way.y)
	while gone < metres:
		await get_tree().process_frame
		var step := pace * get_process_delta_time()
		gone += step
		var p := Vector2(_pip.position.x, _pip.position.z) + way * step
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	var c: Vector2 = squares["OC.e1"]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	_check(await _wait_ready(["OC.e1"] as Array[String], 100.0), "the Market Steps are built")
	_check(npc_stand(GoslingNest.ID) != Vector3.INF, "with a nest")
	await _to_nest()
	_check(_fixed_in_way(Vector2(_pip.position.x, _pip.position.z)) == "" and _story_npc_near() == GoslingNest.ID, "Pip can stand at it and Talk is for it (%s)" % _story_npc_near())
	_check(_is(await _through("hatch", 0, [0, 6, 9]), "goslings_hatch"), "five eggs")
	_check(Goslings.state() == 1 and goslings.out.size() == 5, "five goslings")
	_check(npc_entry(GoslingNest.ID)["talker"]._mother == null and not _story.busy, "nobody else at the nest yet")
	_pip.position = Vector3(c.x + 2.4, 0.0, c.y + 6.0)
	_cam_yaw = 0.9
	await _secs(0.5)
	await _stroll_on(Vector2(0.0, -1.0), 7.0, 2.4)
	_snap("walk")
	var worst := 0.0
	for i in goslings.out.size():
		worst = maxf(worst, (goslings.out[i]["at"] as Vector2).distance_to(goslings._spot(i)))
	_check(worst < 1.2, "all in line behind him (%.2f m out)" % worst)
	await _stroll_on(Vector2(0.0, -1.0), 10.0, 6.0)
	await _secs(2.5)
	var before := goslings.farted
	let_fart()
	await _secs(2.15)
	_snap("copy")
	await _secs(2.5)
	_check(goslings.farted - before == 5, "and all five copy a fart (%d)" % (goslings.farted - before))
	# away, and back
	_pip.position = Vector3(2.4, 0.0, 60.0)
	await _secs(2.0)
	var where: Vector2 = goslings.out[4]["at"]
	_check(where.distance_to(Vector2(_pip.position.x, _pip.position.z)) < 6.0, "they are never left behind (%.1f m)" % where.distance_to(Vector2(_pip.position.x, _pip.position.z)))
	_check(await _wait_ready(["OC.e1"] as Array[String], 100.0), "back to the nest")
	await _to_nest()
	_check(_is(await _through("mother", 1, [0]), "goslings_mother") and goslings.out.size() == 5, "their mother says to keep them")
	_check(_is(await _through("again", 0, [5]), "goslings_mother_again"), "then has them back")
	await _secs(0.5)
	_check(Goslings.state() == 2 and goslings.out.size() == 1 and goslings.out[0]["who"] == 4, "all but Five")
	_check(_is(await _through("after", 0, [0]), "goslings_after_1"), "and asks after him")
	await _secs(2.0)
	_snap("five")
	before = goslings.farted
	let_fart()
	await _secs(4.0)
	_check(goslings.farted - before == 1, "Five still copies him")
	# a loaded game
	goslings.out[0]["body"].queue_free()
	goslings.out.clear()
	await _secs(0.5)
	_check(goslings.out.size() == 1 and goslings.out[0]["who"] == 4, "a loaded game has him still")
	get_tree().quit()
