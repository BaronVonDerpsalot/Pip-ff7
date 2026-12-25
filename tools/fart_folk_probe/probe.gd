extends "res://scripts/wickwater_3d.gd"
## Farting on people who are down (THE-333), in the real square: does a passer-by with a day of their own go down, never get up, get
## forgotten by their routine, and still be lying there with a sign when Pip comes back?
##   godot --headless --fixed-fps 30 --path . res://tools/fart_folk_probe/probe.tscn
##   xvfb-run -a godot --fixed-fps 10 --resolution 960x540 --path . res://tools/fart_folk_probe/probe.tscn -- --out=<dir>    (pictures)

var _out := ""


func _run_flags(_args: PackedStringArray) -> void:
	_go.call_deferred()


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _snap(name_: String) -> void:
	if _out != "":
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])


func _stand(at: Vector2, from: Vector2) -> void:
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_pip.rotation.y = atan2(from.x - at.x, from.y - at.y)


func _see(at: Vector2) -> void:
	if _out == "":
		return
	_cam_follow = false
	_cam.fov = 36
	_cam.position = Vector3(at.x + 0.4, _ground_y(at.x, at.y) + 2.6, at.y + 6.2)
	_cam.look_at(Vector3(at.x, _ground_y(at.x, at.y) + 0.75, at.y))


## A passer-by out in the open, with room round them.
func _someone(skip: Array) -> Dictionary:
	var best := {}
	var bd := INF
	for n: Dictionary in _active_npcs:
		var body := NpcReact.body_of(n)
		if body == null or not FartFolk._can_stay(n) or n.has("reacting") or n.has("in_line") or not _react._is_biped(body) \
				or skip.any(func(o: Dictionary) -> bool: return is_same(o, n)):
			continue
		var at := Vector2(n["pos"].x, n["pos"].z)
		var clear := 0
		for k in 8:
			clear += int(_npc_free(at + Vector2.from_angle(k * PI / 4.0) * 1.5, n.get("blk", {})))
		var d := at.length() - clear * 6.0
		if d < bd:
			bd = d
			best = n
	return best


func _go() -> void:
	_out = _arg_value("--out=")
	if _out != "":
		RenderingServer.render_loop_enabled = false
		DirAccess.make_dir_recursive_absolute(_out)
	_skip_story_triggers()
	GameState.set_flag("lm_welcomed")
	GameState.clear_flag(FartFolk.NEVER)
	clock.set_process(false)
	_stand(Vector2(0, 6), Vector2.ZERO)
	_check(await _wait_ready(["C"] as Array[String], 100.0), "the square is built")
	for i in 150:
		_routines.tick(0.1, Vector2(0, 6), false)
	for c in get_children():
		if c is CanvasLayer and _out != "":
			c.visible = false
	var n := _someone([])
	_check(not n.is_empty(), "somebody is out walking")
	var had := n.has("routine")
	var at := Vector2(n["pos"].x, n["pos"].z)
	_stand(at + Vector2(1.5, 0.2), at)
	_see(at + Vector2(0.5, 0))
	n["node"].rotation.y = PI / 2.0
	_react.folk.fall(n, n["node"], _react._begin(n, "hello"))
	await _secs(2.6)
	_snap("1_down")
	for i in 3:
		_pip.rotation.y = PI / 2.0   # his back to them
		let_fart()
		await _secs(1.6)
		_snap("2_fart_%d" % i)
		_check(n.has("stays") if i == 2 else n.has("floor") and int(n["floor"]["hits"]) == i + 1, "fart %d lands on them" % (i + 1))
		await _secs(1.2)
		_snap("2_fart_%d_later" % i)
	_check(had and not n.has("routine") and not _routines.states.any(func(s: Dictionary) -> bool: return is_same(s["n"], n)), "and their day is off")
	await _secs(4.0)
	_check(_react.hello_near(Vector2(_pip.position.x, _pip.position.z)), "he can still talk to them")
	await _secs(2.6)
	_snap("3_talk")
	var id := FartFolk.key(n)
	# a few of the other ways
	if _out != "":
		var used := [n]
		for how: String in ["back", "blame"]:
			var o := _someone(used)
			used.append(o)
			at = Vector2(o["pos"].x, o["pos"].z)
			_stand(at + Vector2(1.6, 0.3), at)
			_see(at + Vector2(0.5, 0))
			if how == "blame":   # somebody to blame
				var b := _someone(used)
				used.append(b)
				_routines.retire(b)
				b["routine"] = "probe"   # nobody gives them another
				b["pos"] = Vector3(at.x - 0.3, o["pos"].y, at.y - 1.3)
				b["node"].position = Vector3(at.x - 0.3, b["node"].position.y, at.y - 1.3)
			_react.folk.force = how
			let_fart()
			for k in 5:
				await _secs(1.0)
				_snap("4_%s_%d" % [how, k])
			await _secs(3.0)
		_react.folk.force = ""
		_town_fart.set_process(false)
		var o2 := _someone(used)
		at = Vector2(o2["pos"].x, o2["pos"].z)
		_stand(at + Vector2(1.6, 0.3), at)
		_see(at + Vector2(0.5, 0))
		_react.folk._brace(false)
		await _secs(0.5)
		_snap("5_dread")
		await _secs(2.0)
		let_fart(2.2)
		for k in 4:
			await _secs(0.9)
			_snap("6_mega_%d" % k)
	# away, and back
	var far: Vector2 = squares["BG.c"]["c"]
	_stand(far, far + Vector2.DOWN)
	_check(await _wait_ready(["BG.c"] as Array[String], 100.0), "another square is built")
	await _secs(3.0)
	at = Vector2(n["pos"].x, n["pos"].z)
	_stand(at + Vector2(1.7, 0.8), at)
	_check(await _wait_ready(["C"] as Array[String], 100.0), "and he comes back")
	await _secs(2.0)
	var found := {}
	for m: Dictionary in _active_npcs:
		if FartFolk._can_stay(m) and FartFolk.key(m) == id:
			found = m
	_check(found.has("stays") and not found.has("routine"), "they are still down")
	_check(found.has("stays") and found["stays"].has("sign"), "with a sign")
	at = Vector2(found["pos"].x, found["pos"].z)
	_stand(at + Vector2(1.9, 0.8), at)
	_see(at + Vector2(0.4, 0))
	await _secs(1.0)
	_snap("7_sign")
	get_tree().quit()
