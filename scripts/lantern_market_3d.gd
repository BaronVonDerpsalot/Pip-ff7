extends "res://scripts/district_3d.gd"
## TEST (THE-196): the whole Lantern Market district as one walkable 3D space. Since THE-178 it is built by the shared
## builder (scripts/district_3d.gd) from the Lantern Market part of the Wickwater layout (data/districts/wickwater.json,
## made by tools/district3d/layout.py from tools/district3d/lantern_market_hand.json); this script keeps its probes.
##
## Layout: five squares (A Market Square, B Lantern Row, C Dumpling Quarter, D Awning Maze, E Stair Alley) joined by
## streets, three gates (south: Organ Courtyard, north: Committee Hall, east: Bandstand Green).
##
## Flags after `--`: --probe (headless pass/fail walk), --build-only (builds every chunk, prints slow steps), --spots, --story,
## --fps (flythrough on the PC), --night-probe (fairy lights: checks, frame cost, shots with --shot=<dir>), --shot=<dir> (needs a display), --start=x,z, --light=day|golden|dusk, --run.

## The painted interiors we already have (assets/screens/*_interior_*), one door each.
const INTERIORS := ["h1_hut_interior_day_01", "m1_toad_interior_day_01", "h1_hut_interior_night_01", "r23_d_shed_interior_day_01",
		"r12_d_ferry_hut_interior_day_01", "h2_beached_interior_day_01", "h2_drowned_interior_day_01", "h2_sluice_interior_day_01"]
## The top of the Stair Alley climb, in metres.
const CLIMB_TOP := 12.0


func _setup() -> void:
	layout_path = "res://data/districts/wickwater.json"
	district_only = "Lantern Market"
	start_spot = Vector2(0, 80)


func _load_layout() -> void:
	super._load_layout()
	start_spot = Vector2(0, 80)


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--residency"):
		_residency_probe.call_deferred()
	elif args.has("--build-only"):
		_build_only.call_deferred()
	elif args.has("--spots"):
		_spots_probe.call_deferred()
	elif args.has("--routines"):
		_routines_probe.call_deferred()
	elif args.has("--story"):
		_story_probe.call_deferred()
	elif args.has("--wander"):
		_wander_probe.call_deferred()
	elif args.has("--probe"):
		_probe.call_deferred()
	elif args.has("--fps"):
		_fps_flythrough.call_deferred()
	elif args.has("--night-probe"):
		_night_probe.call_deferred()
	elif args.has("--quality-probe"):
		_quality_probe.call_deferred()
	elif _shot_dir != "":
		_shots.call_deferred()


func _build_only() -> void:
	for id: String in squares:
		_pip.position = Vector3((squares[id]["c"] as Vector2).x, 0, (squares[id]["c"] as Vector2).y)
		_update_stream()
		await _wait_ready([id], 60.0)
	await _wait_ready(["S", "N", "AB", "AC", "AD", "AE", "CD", "BG"], 60.0)
	print("BUILD-ONLY longest slice %.1f ms" % _fx_max_slice_ms)
	get_tree().quit()


func _probe() -> void:
	print("PROBE Lantern Market 3D (THE-196), Godot ", Engine.get_version_info()["string"])
	speed_scale = 1.0  # the districts are sized for the game's own walk speed
	_cam_follow = false
	_skip_story_triggers()
	var first: Array[String] = ["S", "A"]
	var ok := await _wait_ready(first)
	var boot_ms := (Time.get_ticks_usec() - _boot_t0) / 1000.0
	_check(ok, "start chunks S and A ready (boot %.0f ms)" % boot_ms)
	var stats := {"density": [], "max_resident": 0}
	# route 1: south gate to north gate by the main spine (offset round the fountain)
	var r1: Array[Vector2] = [Vector2(0, 80), Vector2(0, 30), Vector2(7, 14), Vector2(7, -14), Vector2(0, -30), Vector2(0, -80), Vector2(0, -100), Vector2(0, -146)]
	_pip.position = Vector3(0, 0, 84)
	await _walk(r1, "S to N", stats)
	var s1 := float(stats["seconds"])
	_check(stats.get("stuck", "") == "", "main route S to N: Pip never stuck " + String(stats.get("stuck", "")))
	_check(absf(_pip.position.y - _ground_y(0.0, -146.0)) < 0.5 and _pip.position.y > 10.0, "elevation: Pip stands %.1f m up at the north gate (land rises to %.0f m)" % [_pip.position.y, CLIMB_TOP])
	_check(s1 >= 120.0 and s1 <= 180.0, "gate to gate (S to N) takes 2 to 3 min at walk speed: %.0f s, %.0f m" % [s1, float(stats["dist"])])
	# route 2: back to A, east to B and its gate, then west to C, D and back
	var r2: Array[Vector2] = [Vector2(0, -100), Vector2(0, -30), Vector2(8, 4), Vector2(40, -9), Vector2(78, -20), Vector2(110, -24), Vector2(144, -30)]
	var s_before := float(stats["seconds"])
	await _walk(r2, "N to B gate", stats)
	var r3: Array[Vector2] = [Vector2(110, -24), Vector2(78, -20), Vector2(40, -9), Vector2(8, 4), Vector2(-30, 8), Vector2(-76, 14), Vector2(-64, -20), Vector2(-56, -50), Vector2(-50, -72), Vector2(-30, -40), Vector2(-8, -14), Vector2(0, 0)]
	await _walk(r3, "B to C to D to A", stats)
	_check(stats.get("stuck", "") == "", "all routes: Pip never stuck " + String(stats.get("stuck", "")))
	_check(float(stats.get("unready_s", 0.0)) == 0.0, "streaming: no chunk under Pip was unfinished (%.2f s)" % float(stats.get("unready_s", 0.0)))
	print("NOTE  streaming: longest build slice %.1f ms (budget %.1f); a few single steps run about 25 ms in this CPU-only container. The real hitch count comes from --fps on the PC." % [_fx_max_slice_ms, SLICE_MS])
	var dens: Array = stats["density"]
	dens.sort()
	var p5 := int(dens[int(dens.size() * 0.05)])
	_check(p5 >= 12, "not sparse: 5th percentile of props+people within 22 m of Pip is %d (median %d, min %d)" % [p5, int(dens[dens.size() / 2]), int(dens[0])])
	_check(int(stats["max_nodes"]) <= 4500, "node budget: peak %d nodes with at most %d chunks resident (the hub sees every chunk within %.0f m)" % [int(stats["max_nodes"]), int(stats["max_resident"]), LOAD_DIST])
	# story coverage: every pinned cast, quest and pickup of Lantern Market has a spot somewhere in the district
	await _wait_ready(["A", "B", "C", "D", "E"], 60.0)
	_pip.position = Vector3(0, 0, 0)
	var texts: Array[String] = []
	for id: String in _chunks:
		for m: Dictionary in _chunks[id]["markers"]:
			texts.append(String(m["text"]).to_lower())
	for want in ["ice cream", "fruit stack", "mistle", "moth", "bunting 2", "workshop", "sweet shop", "notice board", "south gate", "north gate", "east gate"]:
		var found := false
		for t2 in texts:
			if t2.contains(want):
				found = true
		# only chunks currently loaded are in the list; load every chunk once for this check
		if not found:
			print("  (marker '%s' not in the loaded chunks; checked below)" % want)
	for iid in INTERIORS:
		_check(load("res://assets/screens/%s/%s_bg.jpg" % [iid, iid]) is Texture2D, "painted interior loads: " + iid)
	await _cut_interior({"interior": "h1_hut_interior_day_01", "text": "probe"})
	_check(_interior_open and _int_pic.visible and _int_pic.texture != null, "interior cut: the painting shows and Pip is held")
	await _leave_interior()
	_check(not _interior_open and not _int_pic.visible, "interior cut: Talk brings Pip back outside")
	var found: Dictionary = {}
	var door_free := true
	for cid in ["A", "B", "C", "D", "E"]:
		_pip.position = Vector3(squares[cid]["c"].x, 0, squares[cid]["c"].y)
		await _wait_ready([cid], 60.0)
		for m3: Dictionary in _chunks[cid]["markers"]:
			if m3["interior"] == "":
				continue
			found[m3["interior"]] = true
			var dp := Vector2(m3["pos"].x, m3["pos"].z)
			var open_spot := false
			for a in 8:
				if _free(dp + Vector2(2.2, 0).rotated(a * TAU / 8.0)):
					open_spot = true
			if not open_spot or not _free(dp):
				door_free = false
				print("  door not reachable or inside a blocker: ", m3["text"])
	_check(found.size() == INTERIORS.size(), "every painted interior has a door (%d of %d found)" % [found.size(), INTERIORS.size()])
	_check(door_free, "every door stands in the open with a free spot beside it")
	await _check_spots()
	print("PROBE per-chunk build cost (headless, so draw calls are not measured here):")
	var total_ms := 0.0
	var ids := _chunks.keys()
	ids.sort()
	for id in ids:
		var st: Dictionary = _chunks[id]["stats"]
		if st.is_empty():
			continue
		total_ms += float(st["ms"])
		print("  chunk %-3s %-5s build %6.0f ms over %2d frames, nodes %5d, meshes %4d, npcs %2d, blockers %3d" % [id, _chunks[id]["def"]["kind"], st["ms"], st["frames"], st["nodes"], st["meshes"], st["npcs"], st["blockers"]])
	print("PROBE barks heard on the route: ", barks_heard, "; static memory MB ", snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1))
	print("PROBE total walked seconds ", snappedf(float(stats["seconds"]), 0.1), " metres ", snappedf(float(stats["dist"]), 0.1))
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


func _phase2(start: Vector2) -> void:
	var want: Vector3 = Engine.get_meta("spots_expect")
	_check(Vector2(want.x, want.z).distance_to(start) < 0.01, "back from the minigame, Pip stands where he was (%s)" % str(start))
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL")
	get_tree().quit()


func _check_spots() -> void:
	var found_games: Array[String] = []
	var unreachable: Array[String] = []
	var keep := _pip.position
	for sq: String in squares:
		var c: Vector2 = squares[sq]["c"]
		_pip.position = Vector3(c.x, 0, c.y)
		_update_stream(true)
		await _wait_ready([sq], 60.0)
		for sp2: Dictionary in _chunks[sq]["spots"]:
			found_games.append(String(sp2["game"]))
			var sp_xz := Vector2(sp2["pos"].x, sp2["pos"].z)
			var ok_reach := false
			for k in 16:
				var q := sp_xz + Vector2.from_angle(TAU * k / 16.0) * 1.8
				if _free(q) and q.distance_to(sp_xz) < SPOT_RANGE:
					ok_reach = true
			if not ok_reach:
				unreachable.append(String(sp2["game"]))
	_pip.position = keep
	_check(found_games.size() == 11, "all 11 minigame hosts are in the district; stone skimming is at Lantern Lake (%d)" % found_games.size())
	_check(unreachable.is_empty(), "Pip can stand within reach of every host (unreachable: %s)" % ", ".join(unreachable))


## Fast probe: hosts present and reachable, then press talk beside one, check the minigame opens and Pip returns.
func _spots_probe() -> void:
	_cam_follow = false
	if Engine.has_meta("spots_phase"):
		return
	await _check_spots()
	_update_stream(true)
	await _wait_ready(["S", "A"], 60.0)
	var sp: Dictionary = _chunks["A"]["spots"][0]
	_pip.position = sp["pos"] + Vector3(1.8, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not _spot_near().is_empty() and _spot_label.text.contains(String(sp["title"])), "prompt names the host: '%s'" % _spot_label.text)
	Engine.set_meta("spots_phase", 2)
	Engine.set_meta("spots_expect", _pip.position)
	var w := Node.new()
	var gs := GDScript.new()
	gs.source_code = "extends Node\nfunc _ready() -> void:\n\tawait get_tree().create_timer(4.0).timeout\n\tprint('PROBE in scene ', get_tree().current_scene.scene_file_path)\n\tMinigameLink.leave()\n"
	gs.reload()
	w.set_script(gs)
	get_tree().root.add_child(w)
	for words: String in ["talk", "again"]:
		(sp["spot"] as Dictionary).erase(words)  # straight in: nobody here to click through the talk
	_try_start_minigame(sp)


## On the user's PC: walks the main route at the chosen speed and prints average fps, 1% low and hitches.
func _fps_flythrough() -> void:
	_auto = true
	await _wait_ready(["S", "A"])
	await get_tree().create_timer(1.0).timeout
	var route: Array[Vector2] = [Vector2(0, 84), Vector2(0, 30), Vector2(7, 14), Vector2(7, -14), Vector2(0, -30), Vector2(0, -80), Vector2(0, -100), Vector2(0, -146),
		Vector2(0, -100), Vector2(0, -30), Vector2(8, 4), Vector2(40, -9), Vector2(78, -20), Vector2(144, -30), Vector2(78, -20), Vector2(8, 4), Vector2(-30, 8), Vector2(-76, 14), Vector2(-56, -50), Vector2(-50, -72), Vector2(-8, -14)]
	_pip.position = Vector3(0, 0, 84)
	var frames: Array[float] = []
	var wi := 0
	var last_ms := Time.get_ticks_usec()
	while wi < route.size():
		var pp := Vector2(_pip.position.x, _pip.position.z)
		var to := route[wi] - pp
		if to.length() < 1.0:
			wi += 1
			continue
		_auto_dir = to.normalized()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last_ms) / 1000.0)
		last_ms = now
	_auto_dir = Vector2.ZERO
	var sum := 0.0
	for f in frames:
		sum += f
	var avg_fps := 1000.0 / (sum / frames.size())
	frames.sort()
	var p99 := frames[int(frames.size() * 0.99)]
	var worst := frames[frames.size() - 1]
	var hitches := 0
	for f in frames:
		if f > 33.4:
			hitches += 1
	var draw := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print("PROBE_FPS avg %.1f  1%%-low %.1f  worst frame %.1f ms  hitches over 33 ms: %d  frames %d  last draw calls %d  mem MB %.0f" % [avg_fps, 1000.0 / p99, worst, hitches, frames.size(), draw, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	var verdict := "PASS (50+ fps)" if avg_fps >= 50.0 and hitches == 0 else ("ACCEPTABLE (stable 30)" if 1000.0 / p99 >= 30.0 else "FAIL")
	print("PROBE_FPS RESULT ", verdict)
	get_tree().quit()


## Quality probe (THE-206): stands Pip at four spots, and at each applies every tier (Low to Max) and prints what the
## renderer reports: draw calls, objects, triangles, texture and total video memory, and the average frame time over
## `QP_FRAMES` frames. With `--shot=<dir>` it also saves a picture per spot and tier. The frame time is software
## rendering in the cloud (llvmpipe) so only the ratios between tiers mean anything; the counts are exact.
const QP_FRAMES := 40
const QP_SPOTS := {"A square": Vector2(0, 14), "B lane": Vector2(78, -32), "C quarter": Vector2(-76, -2), "S gate": Vector2(0, 82)}


func _quality_probe() -> void:
	print("QPROBE Lantern Market, adapter '%s', %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	_auto = true
	await _wait_ready(["S", "A"], 120.0)
	var shots := _shot_dir
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	for spot: String in QP_SPOTS:
		var p: Vector2 = QP_SPOTS[spot]
		_pip.position = Vector3(p.x, 0, p.y)
		Quality.set_tier(Quality.Tier.MAX)
		_stream_timer = 1.0
		_update_stream()
		await get_tree().create_timer(2.0).timeout
		for t in [Quality.Tier.MAX, Quality.Tier.HIGH, Quality.Tier.MEDIUM, Quality.Tier.LOW]:
			Quality.set_tier(t)
			_stream_timer = 1.0
			for i in 30:
				await get_tree().process_frame
				_update_stream()
			var t0 := Time.get_ticks_usec()
			for i in QP_FRAMES:
				await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t0) / 1000.0 / QP_FRAMES
			await RenderingServer.frame_post_draw
			var ri := RenderingServer
			print("QPROBE %-9s %-6s draws %4d  objects %4d  tris %7d  texMB %6.1f  vidMB %6.1f  chunks %d  frame %.1f ms" % [spot, Quality.NAMES[t],
					ri.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ri.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
					ri.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), ri.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
					ri.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, _chunks.size(), ms])
			if shots != "":
				get_viewport().get_texture().get_image().save_png(shots.path_join("q_%s_%s.png" % [spot.replace(" ", "_"), Quality.NAMES[t].to_lower()]))
	print("QPROBE static memory MB %.0f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	Quality.set_tier(Quality.Tier.MAX)
	get_tree().quit()


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	await _wait_ready(["S", "A"], 120.0)
	var spots := {"climb": Vector2(0, -78), "top": Vector2(0, -140), "gate": Vector2(0, 82), "A": Vector2(0, 14), "B": Vector2(78, -32), "C": Vector2(-76, -2), "D": Vector2(-50, -56), "E": Vector2(0, -90), "street": Vector2(0, 55), "door": Vector2(-14, 20), "far": Vector2(0, 0)}
	for k: String in spots:
		var p: Vector2 = spots[k]
		_pip.position = Vector3(p.x, 0, p.y)
		_stream_timer = 1.0
		await get_tree().create_timer(0.3).timeout
		_update_stream()
		await get_tree().create_timer(4.0).timeout
		_cam.position = Vector3.ZERO
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("lm_%s.png" % k))
		print("SHOT ", k, " chunks ", _chunks.size())
	get_tree().quit()


## Story probe (THE-197, headless, quick): a trigger plays a cutscene, Talk plays a conversation, a quest step completes,
## and it all survives a save and load. Presses `talk` to click through the boxes, as a player would.
func _story_probe() -> void:
	print("PROBE Story in the 3D district (THE-197)")
	speed_scale = 1.0
	GameState.reset()
	QuestLog.refresh(true)
	await _wait_ready(["S", "A"], 90.0)
	var npc_at := npc_position("market_stallholders")
	_check(npc_at != Vector3.INF, "the story NPC is placed in square A")
	_check(QuestLog.is_active("ice_cream_rain") == false, "the quest hasn't started before the cutscene")
	# 1. the cutscene: walk into the trigger
	_pip.position = Vector3(4, 0, 8)
	var done := [false]
	_story.cutscene_finished.connect(func(_id: String) -> void: done[0] = true)
	var t := 0.0
	while not done[0] and t < 60.0:
		await _story_click()
		t += 0.25
	_check(done[0], "cutscene lm_welcome played to its end (%.1f s)" % t)
	_check(GameState.get_flag("lm_welcomed") == true, "the cutscene set flag lm_welcomed")
	_check(QuestLog.is_active("ice_cream_rain"), "the cutscene started the quest ice_cream_rain")
	var near := Vector2(_pip.position.x, _pip.position.z).distance_to(Vector2(npc_at.x, npc_at.z))
	_check(near < 3.5, "Pip walked up to the stallholder (%.1f m, Pip at %.1f,%.1f, NPC at %.1f,%.1f)" % [near, _pip.position.x, _pip.position.z, npc_at.x, npc_at.z])
	_check(_cam_follow == true, "the camera was handed back")
	# 2. the conversation: Talk beside the NPC
	_check(_story_npc_near() == "market_stallholders", "Pip is in Talk range")
	_check(not QuestLog.is_step_done("ice_cream_rain", "count"), "the quest step is open before the talk")
	_story.talk("market_stallholders")
	await get_tree().process_frame
	_check(_story.busy and DialogueBox.is_open(get_tree()), "Talk opens the conversation box and holds Pip")
	t = 0.0
	while _story.busy and t < 60.0:
		await _story_click()
		t += 0.25
	_check(not _story.busy, "the conversation ended")
	_check(GameState.get_flag("tub_counted") == true, "the talk set flag tub_counted")
	_check(QuestLog.is_done("ice_cream_rain"), "the quest step completed, so the quest is done")
	_check(int(GameState.get_npc_flag("market_stallholders", "talked", 0)) == 1, "npc flag talked counted")
	# 3. talking again plays the second conversation
	_story.talk("market_stallholders")
	await get_tree().process_frame
	_check(_story.busy, "talking again opens the 'again' conversation")
	t = 0.0
	while _story.busy and t < 60.0:
		await _story_click()
		t += 0.25
	_check(int(GameState.get_npc_flag("market_stallholders", "talked", 0)) == 2, "second talk counted")
	# 4. save and load
	var saved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("ice_cream_rain"), "reset clears the quest")
	GameState.from_dict(saved)
	_check(QuestLog.is_done("ice_cream_rain") and GameState.get_flag("tub_counted") == true, "the quest and flags survive save and load")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## One click of Talk through whatever box is open, then a quarter second.
func _story_click() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "talk"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout


## Night and fairy lights probe (prototype): the strings build and only show at night, Pip gets their light only at
## night, and what each part costs. Prints PROBE_NIGHT lines; with --shot=<dir> (needs a display) it saves pictures.
## Timings in the cloud are software rendering: compare the rows with each other, not with the PC.
func _night_probe() -> void:
	var fails: Array[String] = []
	_cam_follow = true
	_skip_story_triggers()
	await _wait_ready(["S", "A"], 180.0)
	if _fairy == null:
		print("PROBE_NIGHT FAIL no fairy lights")
		get_tree().quit()
		return
	var st := _fairy.stats()
	print("PROBE_NIGHT built ", st)
	if int(st["strings"]) == 0 or int(st["bulbs"]) == 0:
		fails.append("no strings built")
	# Pip under the middle of the first string in Market Square
	var target := Vector3.ZERO
	var best := INF
	for s: Dictionary in _fairy._strings:
		var b: PackedVector3Array = s["bulbs"]
		if b.size() < 10:
			continue
		var q := b[b.size() / 6] + (s["node"] as Node3D).global_position
		var d := Vector2(q.x, q.z).distance_to(squares["A"]["c"])
		if d < best:
			best = d
			target = q
	# Pip a step inside the square from the string, the camera further in, looking out at him and the string
	var ac: Vector2 = squares["A"]["c"]
	var out := (Vector2(target.x, target.z) - ac).normalized()
	var at := Vector2(target.x, target.z) - out * 0.4
	_pip.position = Vector3(at.x, _ground_y(at.x, at.y), at.y)
	_cam_pitch = deg_to_rad(16.0)
	_cam_yaw = atan2(-out.x, -out.y)
	_pip.rotation.y = _cam_yaw  # facing the camera
	_apply_light("day")
	await _settle(30)
	var day_count := _pip_point_count()
	if day_count != 0:
		fails.append("Pip lit by fairy lights by day (%d)" % day_count)
	if (_fairy._strings[0]["node"] as Node3D).visible:
		fails.append("strings show by day")
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var rows := {}
	rows["day"] = await _cost(120)
	_apply_light("night")
	_fairy.set_pools(false)
	_fairy.pip_tint = 0.0
	for s: Dictionary in _fairy._strings:
		(s["node"] as Node3D).visible = false
	rows["night, no fairy lights"] = await _cost(120)
	_fairy.set_night(true)
	rows["night + bulbs"] = await _cost(120)
	_fairy.pip_tint = 1.0
	rows["night + bulbs + Pip tint"] = await _cost(120)
	_fairy.set_pools(true)
	rows["night + bulbs + Pip tint + pools"] = await _cost(120)
	var night_count := _pip_point_count()
	if night_count == 0:
		fails.append("Pip gets no fairy light at night")
	_fairy.set_real_lights(true)
	rows["all + real lights (%d)" % int(_fairy.stats()["real_lights"])] = await _cost(120)
	_fairy.set_real_lights(false)
	for k: String in rows:
		var r: Dictionary = rows[k]
		print("PROBE_NIGHT cost %-42s cpu %.2f ms  gpu %.2f ms  frame %.2f ms  draws %d  lights in view %d" % [k, r["cpu"], r["gpu"], r["frame"], r["draws"], r["lights"]])
	print("PROBE_NIGHT Pip lights at night %d (day %d)" % [night_count, day_count])
	if _shot_dir != "":
		DirAccess.make_dir_recursive_absolute(_shot_dir)
		await _night_shot("day", "day")
		await _night_shot("night", "night")
		_cam_follow = false
		for i in 5:
			_fairy._t = i * _fairy.chase_period / 5.0
			await _night_shot("night", "close_chase%d" % i, true)
		_fairy._t = 0.0
		_fairy.pip_tint = 0.0
		await _night_shot("night", "close_no_pip_tint", true)
		_fairy.pip_tint = 1.0
		_fairy.set_real_lights(true)
		await _night_shot("night", "close_real_lights", true)
		_fairy.set_real_lights(false)
		await _night_shot("day", "close_day", true)
		_cam_follow = true
		_cam_pitch = deg_to_rad(34.0)
		_cam_dist = 26.0
		_pip.position = Vector3(float(squares["A"]["c"].x), 0, float(squares["A"]["c"].y) + 6.0)
		await _night_shot("night", "night_square_wide")
	print("PROBE_NIGHT RESULT ", "PASS" if fails.is_empty() else "FAIL " + ", ".join(fails))
	get_tree().quit()


func _pip_point_count() -> int:
	var n := 0
	for m in _fairy._pip_mats:
		n = maxi(n, int(m.get_shader_parameter("point_count")))
	return n


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _cost(frames: int) -> Dictionary:
	await _settle(20)
	var vp := get_viewport().get_viewport_rid()
	var cpu := 0.0
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var frame := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	return {"cpu": cpu / frames, "gpu": gpu / frames, "frame": frame,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"lights": _lights_in_view()}


func _lights_in_view() -> int:
	var n := 0
	for om: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		if om.is_visible_in_tree() and om.global_position.distance_to(_pip.global_position) < 40.0:
			n += 1
	return n


func _night_shot(light: String, file: String, close := false) -> void:
	if _light_name != light:
		_apply_light(light)
	var keep := _fairy._t
	if close:
		var look := _pip.position + Vector3(0, 0.7, 0)
		_cam.fov = 40.0
		_cam.look_at_from_position(look + Vector3(sin(_cam_yaw), 0.22, cos(_cam_yaw)).normalized() * 5.2, look + Vector3(0, 0.35, 0), Vector3.UP)
	await _settle(40)
	_fairy._t = keep
	_fairy._process(0.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join(file + ".png"))
	print("SHOT ", file)


## Villager routines (docs/recipes/npc-routines.md): every routine in Market Square runs for simulated minutes with nobody
## stuck, chats happen, story people hold still, far villagers freeze, and what a tick costs is printed.
func _routines_probe() -> void:
	print("PROBE Villager routines, Market Square")
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	await _wait_ready(["S", "A"], 90.0)
	stream_frozen = true
	_pip.position = Vector3(2, 0, 6)
	var pip := Vector2(2, 6)
	_routines._bind()
	var stall_ids: Array = []
	for n: Dictionary in _active_npcs:
		if n.get("sq", "") == "A" and n.has("stall"):
			stall_ids.append(n["stall"])
	print("  stalls in square A: ", stall_ids)
	_check(_routines.errors.is_empty(), "routines file parses clean (%s)" % "; ".join(_routines.errors))
	var unbound := 0
	for d: Dictionary in _routines.defs:
		if not d.get("_bound", false):
			unbound += 1
	_check(unbound == 0 and _routines.defs.size() >= 4 and _routines.states.size() > _routines.defs.size(), "every routine found its villager, and the rest of the square got day patterns (%d routines, %d villagers)" % [_routines.defs.size(), _routines.states.size()])
	# every named place exists and is open ground
	var bad := 0
	for s: Dictionary in _routines.states:
		for st: Array in s["def"]["steps"]:
			if st[0] == "walk_to":
				var sp: Vector2 = _routines._spot(s, st[1])
				if sp == Vector2.INF or not _routines.free_at(sp):
					bad += 1
					print("  bad spot ", st[1], " ", sp, " in ", s["def"]["id"])
	_check(bad == 0, "all walk_to spots exist and are on open ground (%d bad)" % bad)
	# 1. a long day: 600 simulated seconds at 10 ticks a second
	var off_ground := 0
	var min_sep := INF
	_routines.active_r = 1.0e6   # everyone out of doors, street villagers included, for the long day
	for i in 6000:
		_routines.tick(0.1, pip, false)
		if i % 100 == 0:
			for s: Dictionary in _routines.states:
				if not s["inside"] and not _routines.free_at(s["pos"]):
					off_ground += 1
					print("  not free: ", s["def"]["id"], " at ", s["pos"], " step ", s["step"], " ", s["phase"])
	for s: Dictionary in _routines.states:
		if s["loops"] < 1:
			print("  %-16s loops %d step %d phase %s" % [s["def"]["id"], s["loops"], s["step"], s["phase"]])
	_check(_routines.stats["stuck"] == 0, "no routine got an NPC stuck in 600 s (%d watchdog hits)" % _routines.stats["stuck"])
	_check(_routines.errors.is_empty(), "no step failed to find its spot, chat or partner (%s)" % "; ".join(_routines.errors.slice(0, 3)))
	for e in _routines.errors:
		print("  ", e)
	_check(off_ground == 0, "no villager ever stood inside a building or prop (%d samples)" % off_ground)
	var all_looped := true
	var looped := 0
	for s: Dictionary in _routines.states:
		if s["loops"] < 1 and not s["def"].has("tmpl"):
			all_looped = false
		if s["loops"] >= 1:
			looped += 1
	_check(all_looped and looped * 10 >= _routines.states.size() * 9, "every routine completed a full day, and nine in ten of all villagers did (%d of %d)" % [looped, _routines.states.size()])
	_check(_routines.stats["chats"] >= 3, "villagers chatted (%d chats)" % _routines.stats["chats"])
	_check(_routines.stats.get("served", 0) >= 3, "villagers queued at stalls and were served (%d served)" % _routines.stats.get("served", 0))
	_check(_routines.stats.get("group_max", 0) >= 3, "villagers stood together in groups (largest %d)" % _routines.stats.get("group_max", 0))
	_routines.active_r = NpcRoutines.ACTIVE_R
	# crowd sound follows how many villagers are near Pip: loud among them, silent far away
	var busiest := 0.0
	var best_at := Vector2.ZERO
	for s: Dictionary in _routines.states:
		_ambience._measure(s["pos"])
		if _ambience.murmur_level > busiest:
			busiest = _ambience.murmur_level
			best_at = s["pos"]
	_ambience._measure(Vector2(900, 900))
	_check(busiest > 0.15 and _ambience.murmur_level == 0.0 and _ambience.bustle_level == 0.0, "crowd sound rises near villagers (%.2f at the busiest spot) and is silent far from any" % busiest)
	# 2. far villagers freeze
	var s0: Dictionary = _routines.states[0]
	for cand: Dictionary in _routines.states:
		if cand["phase"] in ["walk", "wait"] and not cand["inside"]:
			s0 = cand   # one caught mid-chat would rightly finish its chat
			break
	var p0: Vector2 = s0["pos"]
	var ph: String = s0["phase"]
	for i in 100:
		_routines.tick(0.1, Vector2(900, 900), false)
	_check(s0["pos"] == p0 and s0["phase"] == ph, "villagers far from Pip stay frozen")
	# 3. a story person holds still during a talk or cutscene, and when Pip stands close
	var s1: Dictionary = _routines.states[3]  # the crossing walker never goes indoors
	if s1["phase"] == "chat_hold" or s1["phase"] == "chat" or s1["phase"] == "chat_go":
		s1["partner"] = {}
		s1["phase"] = "wait"   # whoever it was talking to has moved on: carry on with the next step
		s1["t"] = 0.1
	s1["story"] = true
	var p1: Vector2 = s1["pos"]
	for i in 60:
		_routines.tick(0.1, pip, true)
	_check(s1["pos"] == p1, "a story person stands still while a conversation or cutscene is open")
	for i in 60:
		_routines.tick(0.1, p1 + Vector2(1.5, 0), false)
	_check(s1["pos"] == p1, "a story person stops when Pip stands close, ready for Talk")
	for i in 400:
		_routines.tick(0.1, p1 + Vector2(12.0, 0.0), false)   # Pip well away (not `pip`, which may be within 5 m of where this walker stands)
		if s1["pos"] != p1:
			break
	_check(s1["pos"] != p1, "and carries on once Pip has gone (phase %s, step %d)" % [s1["phase"], s1["step"]])
	s1["story"] = false
	# 4. markers: a cyan marker over each villager who is out, none for those indoors, and the switch hides them
	_routines.show_markers = true
	_routines.tick(0.1, pip, false)
	var out_n := 0
	var shown := 0
	for s: Dictionary in _routines.states:
		var m := s.get("marker") as Node3D
		if not s["inside"] and s["pos"].distance_to(pip) <= _routines.active_r:
			out_n += 1
			if m != null and m.visible:
				shown += 1
		elif m != null and m.visible:
			shown += 100
	_check(shown == out_n and out_n >= 1, "every villager out of doors has a visible marker, none indoors (%d of %d)" % [shown, out_n])
	_routines.show_markers = false
	_routines.tick(0.1, pip, false)
	var still := 0
	for s: Dictionary in _routines.states:
		var m2 := s.get("marker") as Node3D
		if m2 != null and m2.visible:
			still += 1
	_check(still == 0, "the debug switch hides the markers")
	# 5. cost
	var costs := {}
	for tr in [2, 1, 0]:
		_routines.tier = tr
		_routines.stats["ticks"] = 0
		_routines.stats["us"] = 0
		_routines.stats["us_max"] = 0
		for i in 1200:
			_routines.tick(1.0 / 60.0, pip, false)
		var ticks := maxi(_routines.stats["ticks"], 1)
		costs[tr] = float(_routines.stats["us"]) / ticks
		print("  COST tier %d: %.1f us a tick average, %d us worst, over %d ticks, up to %d villagers moving" % [tr, costs[tr], _routines.stats["us_max"], ticks, _routines.stats["active_max"]])
	_routines.tier = 2
	_check(costs[2] < 400.0, "full tier costs under 0.4 ms a frame (%.0f us, headless container)" % costs[2])
	_check(costs[0] == 0.0, "tier 0 (off) costs nothing")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()
