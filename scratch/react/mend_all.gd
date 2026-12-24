extends "res://scripts/lantern_market_3d.gd"
## Scratch (THE-311): one of each body mends the same fence, photographed from the side and behind at the top of the swing and on the hit; prints how far the mallet is from their head and from the post.
## xvfb-run godot --rendering-method gl_compatibility --fixed-fps 20 --path . res://scratch/react/mend_all.tscn -- --out=/tmp/j2
var _out := "/tmp/j"

func _run_flags(args: PackedStringArray) -> void:
	for a in args:
		if a.begins_with("--out="): _out = a.substr(6)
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
	var fence: Dictionary = {}
	for th: Dictionary in _routines.things:
		if th.get("word", "") == "fence": fence = th
	for o: Dictionary in _routines.states: _routines._leave_attraction(o); NpcJobs.stop(o); o["phase"] = "wait"; o["t"] = 9999.0
	var done := {}
	for s: Dictionary in who:
		var f: String = (s["node"] as Node).scene_file_path.get_file()
		if done.has(f): continue
		done[f] = true
		var home: Vector2 = s["pos"]
		_routines.things = [fence]
		var ok := false
		for k in 16:
			s["pos"] = (fence["c"] as Vector2) + Vector2.from_angle(k * 0.4) * 2.6
			if _routines.free_at(s["pos"]) and NpcJobs.begin(_routines, s, "mend", Vector2(60, 60)): ok = true; break
		print("TRY ", f, " ", ok, " size ", NpcJobs._size(s), " scale ", s["scale"])
		if not ok: s["pos"] = home; continue
		s["phase"] = "work"
		s["pos"] = s["goal"]
		_pip.position = Vector3(s["pos"].x + 7.0, 0, s["pos"].y + 3.0)
		for w in 25: await get_tree().process_frame
		var skel := SharedClips._skeleton(s["node"])
		for m in 2:
			for w in 5:
				if s.has("job"): s["job"]["t"] = 0.4 if m == 0 else 0.57
				await get_tree().process_frame
			var main: Node3D = s["held"]["main"]
			var head_at := main.to_global(Vector3(0, 0.3, 0))
			var hb := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Head")).origin
			var y3: float = deg_to_rad(float(fence["front"]))
			var ends := [(fence["c"] as Vector2) + Vector2(sin(y3), cos(y3)) * 1.62, (fence["c"] as Vector2) - Vector2(sin(y3), cos(y3)) * 1.62]
			var gap := minf(Vector2(head_at.x, head_at.z).distance_to(ends[0]), Vector2(head_at.x, head_at.z).distance_to(ends[1]))
			print("  ", "UP" if m == 0 else "HIT", " mallet y %.2f, to head bone %.2f, to post middle %.2f" % [head_at.y, head_at.distance_to(hb), gap])
			var yaw := (s["node"] as Node3D).rotation.y
			_see(Vector2(s["node"].position.x, s["node"].position.z), yaw - 1.5, 2.6, 1.2)
			await _snap("%s_%d_side" % [f.get_basename(), m])
			_see(Vector2(s["node"].position.x, s["node"].position.z), yaw - 2.7, 2.6, 1.6)
			await _snap("%s_%d_back" % [f.get_basename(), m])
		NpcJobs.stop(s); s["phase"] = "wait"; s["t"] = 9999.0; s["pos"] = home; _routines._apply(s)
	print("DONE")
	get_tree().quit()
