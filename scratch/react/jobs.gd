extends "res://scripts/lantern_market_3d.gd"
## Scratch (THE-311): every job and every parcel, photographed close to in Market Square, then a street scene of whoever is at work.
## xvfb-run godot --rendering-method gl_compatibility --fixed-fps 20 --path . res://scratch/react/jobs.tscn -- --out=/tmp/j [--only=sweep,fish]
var _out := "/tmp/j"
var _only: PackedStringArray = []
var _kinds: Array[String] = ["frog", "squirrel"]

func _run_flags(args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--out="): _out = a.substr(6)
		if a.begins_with("--only="): _only = a.substr(7).split(",")
	_go.call_deferred()

func _snap(n: String) -> void:
	RenderingServer.force_draw(false)
	var im := get_viewport().get_texture().get_image()
	im.resize(im.get_width() / 3, im.get_height() / 3, Image.INTERPOLATE_BILINEAR)
	im.save_png("%s/%s.png" % [_out, n])

func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _see(at: Vector2, yaw: float, away: float, up: float) -> void:
	var from := at + Vector2(sin(yaw), cos(yaw)) * away
	_cam.position = Vector3(from.x, _ground_y(at.x, at.y) + up, from.y)
	_cam.look_at(Vector3(at.x, _ground_y(at.x, at.y) + 0.6, at.y))

func _go() -> void:
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(_out)
	await get_tree().process_frame
	_skip_story_triggers()
	print("READY ", await _wait_ready(["A"], 200.0))
	for c in get_children():
		if c is CanvasLayer: c.visible = false
	_cam_follow = false
	_cam.fov = 38
	_pip.position = Vector3(2, 0, 6)
	_blockers = []
	for it in [["bush", Vector2(4, 11)], ["bench", Vector2(-6, 9)], ["fence", Vector2(8, 12)], ["barrel", Vector2(7, 7)]]:
		_prop_word(it[0], it[1], Vector2(0, 0), 30.0, 5)
	_place({"t": "pond", "at": [0.0, 15.0], "r": 2.2}, Vector2.ZERO, 5)
	for b: Dictionary in _blockers: standing_blockers.append(b)
	_refresh_active()
	_routines._pip_seen = Vector2(2, 6)
	_routines._bind()
	var seen := {}
	for th in _routines.things: seen["house" if th.has("house") else th["word"]] = seen.get("house" if th.has("house") else th["word"], 0) + 1
	_routines.things.reverse()   # the ones put here first
	print("THINGS ", seen)
	var who: Array[Dictionary] = []
	for s: Dictionary in _routines.states:
		if NpcJobs.able(s) and not s["inside"] and not s["story"]: who.append(s)
	print("WHO ", who.size(), " size ", NpcJobs._size(who[0]))
	var i := 0
	for job: String in ["sweep", "hoe", "water", "mend", "polish", "count", "fish", "haul", "bench", "bench"]:
		if not _only.is_empty() and not _only.has(job): continue
		var s: Dictionary = who[(i + 1) % who.size()]; i += 1
		var from: Vector2 = s["pos"]
		var ok := false
		for o: Dictionary in _routines.states:
			if not is_same(o, s): NpcJobs.stop(o); _routines._leave_attraction(o); o["phase"] = "wait"; o["t"] = 999.0
		_routines._refresh_blockers(); _routines.things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["c"] as Vector2).distance_to(Vector2(2, 11)) < (b["c"] as Vector2).distance_to(Vector2(2, 11)))
		for th: Dictionary in _routines.things:   # put them beside something of the kind
			var word: String = "house" if th.has("house") else th["word"]
			if not (NpcJobs.AT[word] as Array).has(job) or (th["c"] as Vector2).distance_to(Vector2(2, 6)) > 40.0: continue
			for k in 16:
				var p: Vector2 = th["c"] + Vector2.from_angle(k * 0.4) * (float(th.get("r", th.get("hx", 1.0))) + 1.2)
				if _routines.free_at(p):
					NpcJobs.stop(s)
					s["pos"] = p
					if NpcJobs.begin(_routines, s, job, Vector2(20, 20)): ok = true; break
			if ok: break
		print("JOB ", job, " ", ok, " ", s["pos"], " who ", (s["node"] as Node).scene_file_path.get_file())
		if not ok: s["pos"] = from; continue
		s["phase"] = "work"
		_pip.position = Vector3(s["pos"].x + 7.0, _ground_y(s["pos"].x, s["pos"].y), s["pos"].y + 3.0)
		_routines._refresh_blockers()
		var t := 0.0
		while s.has("job") and s["job"]["stage"] == "go" and t < 30.0:
			await get_tree().process_frame; t += 0.05
		for k in 6:
			await _secs(0.25 if job == "haul" else 0.2 if job == "mend" else 0.8)
			var yaw := (s["node"] as Node3D).rotation.y
			var at := Vector2(s["node"].position.x, s["node"].position.z)
			_see(at, yaw + (-1.5 if job in ["mend", "count"] else 0.9), 2.6 if job in ["mend", "count"] else 4.2, 1.5)
			await _snap("%s%d_%d" % [job, i, k])
			if k == 3 and job == "haul":
				while s.has("job") and s["job"]["stage"] == "do": await get_tree().process_frame
				await _secs(0.4)
		if s["phase"] == "work": NpcJobs.stop(s); s["phase"] = "wait"; s["t"] = 200.0
	if _only.is_empty() or _only.has("bought"):
		var kinds := ["berries", "carver", "cloth", "pots", "rope", "any"]
		for k in kinds.size():
			var s: Dictionary = who[k % who.size()]
			s["phase"] = "wait"; s["t"] = 999.0
			NpcJobs.buy(_routines, s, kinds[k])
			_pip.position = Vector3(s["pos"].x + 7.0, 0, s["pos"].y + 3.0)
			await _secs(0.3)
			_see(s["pos"], (s["node"] as Node3D).rotation.y + 0.5, 3.4, 1.4)
			await _snap("bought_%d" % k)
	print("DONE")
	get_tree().quit()
