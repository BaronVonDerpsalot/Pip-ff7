extends "res://scripts/lantern_market_3d.gd"
## Scratch (THE-249/250/251): in Market Square, a line at a stall, a shop window, hellos and a fart, photographed as played.
## xvfb-run godot --rendering-method gl_compatibility --fixed-fps 20 --path . res://scratch/react/town.tscn -- --out=/tmp/t
var _out := "/tmp/t"

func _run_flags(args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--out="): _out = a.substr(6)
	_go.call_deferred()

func _snap(n: String) -> void:
	RenderingServer.force_draw(false)   # nothing else is drawn: software GL takes a second a frame here
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, n]); print("SHOT ", n)

func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _stand(at: Vector2, look: Vector2) -> void:
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	var f := look - at
	_pip.rotation.y = atan2(f.x, f.y)
	_cam_yaw = atan2(-f.x, -f.y) + 0.55
	_cam_pitch = deg_to_rad(20.0)
	_cam_focus = Vector3.INF

func _go() -> void:
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(_out)
	await get_tree().process_frame
	_skip_story_triggers()
	print("READY ", await _wait_ready(["A"], 200.0))
	_stand(Vector2(0, 6), Vector2.ZERO)
	var t := 0.0
	var pipxz := Vector2(0, 6)
	while t < 60.0:
		_routines.tick(0.1, pipxz, false); t += 0.1
	var best: Dictionary = {}
	for i in 4000:
		for q: Dictionary in _routines._queues.values():
			if (q["line"] as Array).size() >= 3 and float(q["line"][0]["serve"]) > 0.0: best = q
		if not best.is_empty(): break
		_routines.tick(0.1, pipxz, false)
	print("QUEUE ", (best.get("line", []) as Array).size(), " said ", _routines.stats)
	for c in get_children():
		if c is CanvasLayer: c.visible = false
	_cam_follow = false
	_cam.fov = 38
	var f: Vector2 = best["front"]; var d: Vector2 = best["dir"]
	var side := Vector2(-d.y, d.x)
	var mid := f + d * 1.4
	_stand(f + d * 5.5 - side * 1.0, mid)
	_see(mid + side * 7.5 + d * 2.0, mid, 2.6)
	for i in 4:
		await _secs(2.0); await _snap("queue_%d" % i)
	var n: Dictionary = {}
	var pp := Vector2(_pip.position.x, _pip.position.z)
	for m: Dictionary in _active_npcs:
		if m.has("wander") and m.get("story", "") == "" and NpcReact.body_of(m) != null and NpcReact._anim(NpcReact.body_of(m)) != null and String(m["node"].scene_file_path).contains("frog") and not m.has("in_line"):
			if n.is_empty() or pp.distance_to(Vector2(m["pos"].x, m["pos"].z)) < pp.distance_to(Vector2(n["pos"].x, n["pos"].z)): n = m
	var at := Vector2(n["pos"].x, n["pos"].z)
	_stand(at + Vector2(1.5, 0), at)
	_see(at + Vector2(0.7, 6.0), at + Vector2(0.7, 0), 2.0)
	await _secs(0.3)
	for lv in [1, 2, 3]:
		while n.has("reacting"): await get_tree().process_frame
		n["hello"] = lv
		_react.rng.seed = 3 + lv
		if lv == 3:   # a seed that falls: the gasp comes off the same dice first
			while true:
				var s0 := _react.rng.seed
				_react.rng.randi(); _react.rng.randi()
				var falls := _react.rng.randf() < NpcReact.FALL_CHANCE
				_react.rng.seed = s0 if falls else s0 + 1
				if falls: break
		at = Vector2(n["pos"].x, n["pos"].z)
		_stand(at + Vector2(1.5, 0), at)
		_see(at + Vector2(0.7, 6.0), at + Vector2(0.7, 0), 2.0)
		_react.hello(n)
		for k in 9 if lv < 3 else 18:
			await _secs(0.45); await _snap("hello%d_%d" % [lv, k])
	while n.has("reacting"): await get_tree().process_frame
	at = Vector2(n["pos"].x, n["pos"].z)
	var g := 0
	for m: Dictionary in _active_npcs:
		if m.has("routine") and m.has("node") and not m.has("in_line") and m != n and g < 3 and not m.has("inside"):
			for st: Dictionary in _routines.states:
				if is_same(st["n"], m):
					st["pos"] = at + Vector2(-1.2 - g * 0.9, 0.9 - g * 0.8); st["phase"] = "wait"; st["t"] = 60.0; g += 1; _routines._apply(st)
	_stand(at + Vector2(1.6, 0.4), at + Vector2(9, 0))
	_see(at + Vector2(-0.6, 7.5), at + Vector2(-0.6, 0), 2.4)
	await _secs(0.4)
	let_fart()
	for k in 10:
		await _secs(0.5); await _snap("fart_%d" % k)
	print("SICK ", _react.sick)
	for m: Dictionary in _active_npcs:
		if int(m.get("stall", -1)) >= 100:
			var p := Vector2(m["pos"].x, m["pos"].z); var s2 := Vector2(m["stand"].x, m["stand"].z)
			_stand(s2 + (s2 - p).normalized() * 6.0, p); _see(s2 + (s2 - p).normalized() * 3.6, p, 2.6)
			for k in 4: await _secs(1.3); await _snap("shop_%d" % k)
			print("SHOP ", NpcReact._anim(m["node"]).current_animation); break
	get_tree().quit()

func _see(from: Vector2, at: Vector2, up: float) -> void:
	_cam.position = Vector3(from.x, _ground_y(from.x, from.y) + up, from.y)
	_cam.look_at(Vector3(at.x, _ground_y(at.x, at.y) + 0.8, at.y))
