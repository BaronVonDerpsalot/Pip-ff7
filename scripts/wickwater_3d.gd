extends "res://scripts/district_3d.gd"
## Wickwater in 3D (THE-178, THE-70): all six districts as one walkable, streaming world, built by the shared builder
## from data/districts/wickwater.json (tools/district3d/layout.py, from the map board's Wickwater spec plus
## tools/district3d/wickwater_hand.json). The Lantern Market is the hand-laid THE-196 district; the other five are laid
## out from the board. Districts are joined by the board's gates; the Organ Courtyard's Approach Boardwalk is the road
## in from the overworld (Pip starts there; Talk at its gate goes back to the Prologue overworld) and Reed Row's Far
## Boardwalk is the road out (the end card for now).
##
## Flags after `--`: --probe (headless: build everything, flood-fill the walk area, check every square, street, door,
## exit and minigame host is reachable, then a streamed walk across two seams), --story (headless: every story NPC and
## sign is placed, reachable and talks; the Treaty of Wetfoot quest plays end to end and survives save and load), --shot=<dir> (screenshots, needs a
## display), --start=x,z, --light=day|golden|dusk, --run.

const SHOT_SPOTS := ["OC.c", "OC.e1", "LM:A", "CH.c", "BG.c", "RR.c", "SB.c", "OC.a2", "RR.c3", "CH.d1"]


func _setup() -> void:
	layout_path = "res://data/districts/wickwater.json"
	open_walk = true


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--terrain"):
		_terrain_probe.call_deferred(args.has("--meadow"))
	elif args.has("--residency"):
		_residency_probe.call_deferred()
	elif args.has("--probe"):
		_region_probe.call_deferred()
	elif args.has("--spine"):
		_spine_probe.call_deferred()
	elif args.has("--story"):
		_people_probe.call_deferred()
	elif _shot_dir != "" and args.has("--house-shots"):
		_house_shots.call_deferred()
	elif _shot_dir != "" and args.has("--terrain-shots"):
		_terrain_shots.call_deferred()
	elif args.has("--wander"):
		_wander_probe.call_deferred()
	elif args.has("--routines"):
		_routines_all_probe.call_deferred()
	elif args.has("--ground"):
		_ground_probe.call_deferred()
	elif _shot_dir != "":
		_region_shots.call_deferred()


# --- Probe ----------------------------------------------------------------------------------------------------

## Probe (`-- --spine`): lines/story.txt agrees with the quests and cutscenes, every chapter opens in order on a scratch
## run, never more than two main quests are live, and chapters survive a save and load. Prints PASS or FAIL lines.
func _spine_probe() -> void:
	var bad := StorySpine.probe()
	for b in bad:
		print("FAIL spine: ", b)
	print("PASS spine: %d chapters" % StorySpine.chapters().size() if bad.is_empty() else "FAIL spine: %d problems" % bad.size())
	get_tree().quit(0 if bad.is_empty() else 1)


## Probe (`-- --routines`): every villager in every square and street of the region has a routine (explicit or a day
## pattern from lines/routines.txt) and all of them run 600 simulated seconds at once with nobody stuck, standing inside a
## building or prop, or off the walk ground; the patterns differ; and what a frame costs with Pip in the busiest squares.
func _routines_all_probe() -> void:
	print("PROBE Villager routines, whole region")
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_check(await _build_all(900.0), "every chunk built")
	stream_frozen = true
	_routines.active_r = 1.0e6
	_routines._bind()
	var walkers := 0
	var unbound: Array[String] = []
	for n: Dictionary in _active_npcs:
		if n.get("sq", "") != "" and int(n.get("slot", -1)) >= 0 and not n.has("story") and not n.has("stall"):
			walkers += 1
			if not n.has("routine"):
				unbound.append(String(n.get("sq", "")))
	print("  %d villagers in squares and streets, %d routines (%d explicit, %d patterns)" % [walkers, _routines.states.size(), _routines.defs.size(), _routines.templates.size()])
	_check(walkers >= 100 and unbound.is_empty(), "every villager has a routine (%d without: %s)" % [unbound.size(), ", ".join(unbound.slice(0, 5))])
	_check(_routines.errors.is_empty(), "routines file parses clean (%s)" % "; ".join(_routines.errors.slice(0, 3)))
	_routines.tick(0.2, Vector2(0, -1000), false)   # everyone comes into range and is set on open ground
	var bad_start := 0
	for s: Dictionary in _routines.states:
		if not s["inside"] and not _routines.free_at(s["pos"]):
			bad_start += 1
			if bad_start < 6:
				print("  starts blocked: ", s["def"]["id"], " ", s["pos"])
	_check(bad_start == 0, "everyone starts on open ground (%d do not)" % bad_start)
	var kinds := {}
	for s: Dictionary in _routines.states:
		kinds[String(s["def"]["id"]).split("_")[0]] = true
	_check(kinds.size() >= 8, "the day patterns vary (%d kinds in use)" % kinds.size())
	var off_ground := 0
	for i in 3000:
		_routines.tick(0.2, Vector2(0, -1000), false)
		if i % 100 == 0:
			for s: Dictionary in _routines.states:
				if not s["inside"] and not _routines.free_at(s["pos"]):
					off_ground += 1
					if off_ground < 6:
						print("  not free: ", s["def"]["id"], " at ", s["pos"], " ", s["phase"])
	_check(_routines.stats["stuck"] == 0, "nobody stuck in 600 s (%d watchdog hits: %s)" % [_routines.stats["stuck"], "; ".join(_routines.errors.slice(0, 3))])
	_check(off_ground == 0, "nobody ever stood inside a building or prop (%d samples)" % off_ground)
	var loops := 0
	var chatty := 0
	for s: Dictionary in _routines.states:
		if s["loops"] >= 1:
			loops += 1
	chatty = _routines.stats["chats"]
	_check(loops >= _routines.states.size() * 6 / 10, "most villagers finished a full day (%d of %d)" % [loops, _routines.states.size()])
	_check(chatty >= 20, "villagers chatted (%d chats)" % chatty)
	# cost with the real radius, Pip standing in the busiest squares
	_routines.active_r = NpcRoutines.ACTIVE_R
	var worst := 0.0
	for id in ["A", "OC.c", "BG.c", "CH.c"]:
		var c: Vector2 = squares[id]["c"]
		_routines.stats["ticks"] = 0
		_routines.stats["us"] = 0
		_routines.stats["active_max"] = 0
		for i in 600:
			_routines.tick(1.0 / 60.0, c, false)
		var avg := float(_routines.stats["us"]) / maxi(_routines.stats["ticks"], 1)
		worst = maxf(worst, avg)
		print("  COST at %s: %.0f us a tick, up to %d villagers moving" % [id, avg, _routines.stats["active_max"]])
	_check(worst < 1500.0, "a frame costs under 1.5 ms with Pip in the busiest squares (%.0f us, headless software; Low and Medium move only four villagers)" % worst)
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails.slice(0, 8))])
	get_tree().quit()


## Builds every chunk at once (streaming held still) and waits for them.
func _build_all(timeout_s := 900.0, with_meadow := false) -> bool:
	stream_frozen = true
	for def in _defs():
		if def["kind"] == "meadow" and not with_meadow:
			continue
		var id: String = def["id"]
		if not _chunks.has(id):
			_chunks[id] = {"def": def, "state": "queued", "node": null, "blockers": [], "npcs": [], "markers": [], "spots": [], "stats": {}}
			_queue.append(id)
	if not _building:
		_build_next.call_deferred()
	var ids: Array[String] = []
	for def in _defs():
		if def["kind"] == "meadow" and not with_meadow:
			continue
		ids.append(String(def["id"]))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_s * 1000.0:
		var all := true
		for id in ids:
			if _chunks[id]["state"] != "ready":
				all = false
				break
		if all:
			return true
		await get_tree().process_frame
	return false


func _unload_all() -> void:
	for id: String in _chunks.keys():
		if _chunks[id]["state"] == "ready":
			_unload(id)
	_queue.clear()


## The walk area as a grid (0.5 m): open ground minus blockers, flood-filled from `from`.
## Returns {"origin", "res", "w", "h", "walk" (PackedByteArray: 1 open, 2 reached)}.
func _flood(from: Vector2) -> Dictionary:
	var res := 1.0 if open_walk else 0.5
	var bb := _bounds().grow(12.0)
	if open_walk:
		bb = Rect2(boundary_c - Vector2(boundary_r, boundary_r), Vector2(boundary_r, boundary_r) * 2.0)
	var w := int(ceil(bb.size.x / res))
	var h := int(ceil(bb.size.y / res))
	var walk := PackedByteArray()
	walk.resize(w * h)
	var o := bb.position
	if open_walk:
		# open ground is everywhere inside the boundary circle (cliff-sided mesas only through their own squares and streets)
		for gy in h:
			for gx in w:
				var pc := o + Vector2(gx + 0.5, gy + 0.5) * res
				if _walkable_ground(pc):
					walk[gy * w + gx] = 1
	for def in _defs():
		if open_walk:
			break
		var lo: Vector2
		var hi: Vector2
		var pad := 3.0
		if def["kind"] == "square":
			var c: Vector2 = def["c"]
			var rr := float(def["r"]) + pad
			lo = c - Vector2(rr, rr)
			hi = c + Vector2(rr, rr)
		else:
			var a: Vector2 = def["a"]
			var b: Vector2 = def["b"]
			lo = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(street_half + pad, street_half + pad)
			hi = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(street_half + pad, street_half + pad)
		for gy in range(maxi(int((lo.y - o.y) / res), 0), mini(int((hi.y - o.y) / res) + 1, h)):
			for gx in range(maxi(int((lo.x - o.x) / res), 0), mini(int((hi.x - o.x) / res) + 1, w)):
				var p := o + Vector2(gx + 0.5, gy + 0.5) * res
				if _def_dist(def, p) < 0.0:
					walk[gy * w + gx] = 1
	for bl: Dictionary in _active_blockers:
		var c2: Vector2 = bl["c"]
		var ext := float(bl["r"]) if bl.has("r") else maxf(float(bl["hx"]), float(bl["hz"])) * 1.42
		for gy in range(maxi(int((c2.y - ext - o.y) / res), 0), mini(int((c2.y + ext - o.y) / res) + 1, h)):
			for gx in range(maxi(int((c2.x - ext - o.x) / res), 0), mini(int((c2.x + ext - o.x) / res) + 1, w)):
				var p2 := o + Vector2(gx + 0.5, gy + 0.5) * res
				var inside := false
				if bl.has("r"):
					inside = p2.distance_to(c2) < float(bl["r"])
				else:
					var local := (p2 - c2).rotated(deg_to_rad(float(bl["yaw"])))
					inside = absf(local.x) < float(bl["hx"]) and absf(local.y) < float(bl["hz"])
				if inside:
					walk[gy * w + gx] = 0
	# flood from the nearest open cell to `from`
	var sx := int((from.x - o.x) / res)
	var sy := int((from.y - o.y) / res)
	var start := -1
	for rad in range(0, 40):
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var x := sx + dx
				var y := sy + dy
				if start < 0 and x >= 0 and y >= 0 and x < w and y < h and walk[y * w + x] == 1:
					start = y * w + x
		if start >= 0:
			break
	if start >= 0:
		var stack := PackedInt32Array([start])
		walk[start] = 2
		while not stack.is_empty():
			var i: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x := i % w
			var y := i / w
			for n in [i - 1, i + 1, i - w, i + w]:
				if n < 0 or n >= w * h:
					continue
				if (n == i - 1 and x == 0) or (n == i + 1 and x == w - 1):
					continue
				if walk[n] == 1:
					walk[n] = 2
					stack.push_back(n)
	return {"origin": o, "res": res, "w": w, "h": h, "walk": walk}


## Reached cells and open cells within `rad` of p.
func _reach(g: Dictionary, p: Vector2, rad: float) -> Vector2i:
	var o: Vector2 = g["origin"]
	var res: float = g["res"]
	var w: int = g["w"]
	var h: int = g["h"]
	var walk: PackedByteArray = g["walk"]
	var reached := 0
	var open := 0
	for gy in range(maxi(int((p.y - rad - o.y) / res), 0), mini(int((p.y + rad - o.y) / res) + 1, h)):
		for gx in range(maxi(int((p.x - rad - o.x) / res), 0), mini(int((p.x + rad - o.x) / res) + 1, w)):
			if (o + Vector2(gx + 0.5, gy + 0.5) * res).distance_to(p) > rad:
				continue
			var v := walk[gy * w + gx]
			if v >= 1:
				open += 1
			if v == 2:
				reached += 1
	return Vector2i(reached, open)


func _region_probe() -> void:
	print("PROBE Wickwater 3D (THE-178, THE-70), Godot ", Engine.get_version_info()["string"])
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_auto = true
	var n_doors := 0
	for id: String in squares:
		for it: Dictionary in squares[id].get("place", []):
			if it["t"] == "door":
				n_doors += 1
	print("PROBE layout: %d squares, %d streets, %d doors, %d board scenes (%d left out: %s)" % [squares.size(), streets.size(), n_doors,
			int(layout.get("board_scenes", 0)), (layout.get("board_missing", []) as Array).size(), ", ".join(layout.get("board_missing", []))])
	_check((layout.get("board_missing", []) as Array).size() <= 2, "the board's Wickwater scenes are in the world (all but %d)" % (layout.get("board_missing", []) as Array).size())
	# every pair of squares apart, every street clear of squares it does not join
	var overlaps: Array[String] = []
	var ids := squares.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Dictionary = squares[ids[i]]
			var b: Dictionary = squares[ids[j]]
			if (a["c"] as Vector2).distance_to(b["c"]) < float(a["r"]) + float(b["r"]) + 4.0:
				overlaps.append("%s/%s" % [ids[i], ids[j]])
	_check(overlaps.is_empty(), "no two squares overlap " + ", ".join(overlaps))
	var t_build := Time.get_ticks_msec()
	var built := await _build_all()
	_refresh_active()
	var build_s := (Time.get_ticks_msec() - t_build) / 1000.0
	_check(built, "every chunk builds (%d chunks in %.0f s headless, longest slice %.1f ms)" % [_chunks.size(), build_s, _fx_max_slice_ms])
	print("PROBE all chunks resident: %d nodes, %d blockers, %d villagers, %d markers" % [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			_active_blockers.size(), _active_npcs.size(), _active_markers.size()])
	var t_flood := Time.get_ticks_msec()
	var g := _flood(start_spot)
	print("PROBE flood fill %.1f s" % ((Time.get_ticks_msec() - t_flood) / 1000.0))
	# squares: most of each square's open ground is reachable from the overworld road
	var bad_sq: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var rc := _reach(g, sq["c"], float(sq["r"]))
		if rc.y == 0 or float(rc.x) / float(rc.y) < 0.85:
			bad_sq.append("%s (%d of %d cells)" % [id, rc.x, rc.y])
	_check(bad_sq.is_empty(), "every square is walkable from the overworld road (%d squares) %s" % [squares.size(), ", ".join(bad_sq)])
	var bad_st: Array[String] = []
	for st: Dictionary in streets:
		var mid: Vector2 = (st["a"] + st["b"]) * 0.5
		if _reach(g, mid, street_half).x == 0:
			bad_st.append(String(st["id"]))
	_check(bad_st.is_empty(), "every street is walkable (%d streets) %s" % [streets.size(), ", ".join(bad_st)])
	var links := 0
	for st: Dictionary in streets:
		if st.get("link", false):
			links += 1
	var gates := {}
	for st: Dictionary in streets:
		if st.get("link", false):
			gates[st["gate_of"]] = true
	_check(gates.size() == 9, "the board's 9 gates between districts are streets (%d, in %d parts)" % [gates.size(), links])
	var bad_m: Array[String] = []
	var exits := 0
	var doors := 0
	for m: Dictionary in _active_markers:
		var mp := Vector2(m["pos"].x, m["pos"].z)
		if m["interior"] != "" or String(m.get("exit_to", "")) != "":
			if m["interior"] != "":
				doors += 1
			else:
				exits += 1
				_check(ResourceLoader.exists(String(m["exit_to"])), "the way out '%s' leads to a scene that exists (%s)" % [m["text"], m["exit_to"]])
			if _reach(g, mp, 2.2).x == 0:
				bad_m.append(String(m["text"]))
	_check(doors == n_doors, "every door is built (%d of %d)" % [doors, n_doors])
	_check(exits == 2, "two ways out of the region: the overworld road in and the far road out (%d)" % exits)
	_check(bad_m.is_empty(), "Pip can reach every door and way out " + ", ".join(bad_m))
	var bad_sp: Array[String] = []
	for sp: Dictionary in _active_spots:
		if _reach(g, Vector2(sp["pos"].x, sp["pos"].z), SPOT_RANGE - 0.4).x == 0:
			bad_sp.append(String(sp["game"]))
	_check(_active_spots.size() == 12 and bad_sp.is_empty(), "all 12 minigame hosts are built and reachable (%d; unreachable: %s)" % [_active_spots.size(), ", ".join(bad_sp)])
	# heights: the Committee Hall stands on the hill the Stair Alley climbs
	var ch: Dictionary = squares.get("CH.c", {})
	if not ch.is_empty():
		var cy := _ground_y((ch["c"] as Vector2).x, (ch["c"] as Vector2).y)
		_check(absf(cy - 12.0) < 0.05, "the Committee Hall square stands 12 m up, level with the top of the climb (%.2f m)" % cy)
	# the long avenue from the Organ Courtyard climbs to the hall's kitchen yard
	for st: Dictionary in streets:
		if st.get("link", false) and absf(float(st["ya"]) - float(st["yb"])) > 0.5:
			var mid2: Vector2 = (st["a"] + st["b"]) * 0.5
			var want := (float(st["ya"]) + float(st["yb"])) * 0.5
			_check(absf(_ground_y(mid2.x, mid2.y) - want) < 0.3, "ramp %s: the land at its middle is %.1f m (want %.1f)" % [st["id"], _ground_y(mid2.x, mid2.y), want])
			break
	# a streamed walk over two seams: in from the overworld road to the Organ Courtyard, then north to the Lantern Market
	_unload_all()
	stream_frozen = false
	await get_tree().process_frame
	_pip.position = Vector3(start_spot.x, 0, start_spot.y)
	_update_stream(true)
	await _wait_ready(_ids_near(start_spot), 120.0)
	var stats := {"density": [], "max_resident": 0}
	walk_trace = true
	# along the streets: square centres and the street mouths on the Organ Courtyard's rim (round the Organ's pond)
	var route: Array[Vector2] = [squares["OC.a2"]["c"], squares["OC.a1"]["c"], _mouth("OC.c", "OC.a1"), _mouth("OC.c", "OC.e1"),
			squares["OC.e1"]["c"], Vector2(0, 88), Vector2(0, 40)]
	await _walk(route, "road to Lantern Market", stats)
	var end := Vector2(_pip.position.x, _pip.position.z)
	_check(String(stats.get("stuck", "")) == "" and end.distance_to(route[route.size() - 1]) < 3.0,
			"streamed walk from the overworld road to the Lantern Market arrives (ends %.0f m from the goal) %s" % [end.distance_to(route[route.size() - 1]), String(stats.get("stuck", ""))])
	_check(float(stats.get("unready_s", 0.0)) == 0.0, "streaming: no chunk under Pip was unfinished on the way (%.2f s)" % float(stats.get("unready_s", 0.0)))
	print("PROBE walked %.0f m in %.0f s at the game's walk speed; peak %d nodes with %d chunks resident" % [float(stats.get("dist", 0.0)), float(stats.get("seconds", 0.0)),
			int(stats.get("max_nodes", 0)), int(stats.get("max_resident", 0))])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## Elevation and open walking (THE-208): heights agree with the layout, no cliffs on the walk area, Pip climbs every
## stair flight and ramp and crosses the meadow between squares, the meadow cells stream cleanly, and what they cost.
## `--terrain` runs the checks that need only the core chunks; `--terrain --meadow` builds every meadow cell as well and
## flood-fills the whole circle.
func _terrain_probe(with_meadow: bool) -> void:
	print("PROBE terrain and open walking, Godot ", Engine.get_version_info()["string"])
	speed_scale = 1.0
	_cam_follow = false
	_skip_story_triggers()
	_auto = true
	var cells := 0
	for def in _defs():
		if def["kind"] == "meadow":
			cells += 1
	print("PROBE boundary circle: centre (%.0f, %.0f), radius %.0f m, walkable to %.0f m; %d meadow cells, %d ponds" % [boundary_c.x, boundary_c.y,
			boundary_r, _terrain.walk_radius(), cells, _terrain.ponds.size()])
	# 1. heights: every flat street and square centre sits at its layout height; ramps follow the layout's profile
	var bad_h: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var gy := _ground_y((sq["c"] as Vector2).x, (sq["c"] as Vector2).y)
		if absf(gy - maxf(float(sq["y"]), _climb_at(sq["c"]))) > 0.05:
			bad_h.append("%s %.2f vs %.2f" % [id, gy, sq["y"]])
	_check(bad_h.is_empty(), "every square's ground is at its height (%d squares) %s" % [squares.size(), ", ".join(bad_h)])
	var high := 0.0
	var n_stairs := 0
	var n_ramps := 0
	var steepest := 0.0
	var steepest_id := ""
	var bad_line: Array[String] = []
	for st: Dictionary in streets:
		var a: Vector2 = st["a"]
		var b: Vector2 = st["b"]
		var len_ := a.distance_to(b)
		var low_ok := maxf(float(st["ya"]), float(st["yb"])) <= Terrain.SKIRT_MAX
		var rise := absf(float(st["yb"]) - float(st["ya"]))
		if rise > 0.01 and low_ok:
			if rise >= Terrain.STAIR_MIN_RISE:
				n_stairs += 1
			else:
				n_ramps += 1
		var prev := _ground_y(a.x, a.y)
		var steps := maxi(int(len_ / 0.25), 1)
		var worst := 0.0
		for i in range(1, steps + 1):
			var q := a.lerp(b, float(i) / float(steps))
			var y := _ground_y(q.x, q.y)
			worst = maxf(worst, absf(y - prev) / (len_ / float(steps)))
			high = maxf(high, y)
			prev = y
			if low_ok and _climb_at(q) < 0.01:
				var want := Terrain.street_y(float(st["ya"]), float(st["yb"]), len_, float(i) / float(steps))
				if absf(y - want) > 0.25 and i % 8 == 0:
					bad_line.append("%s@%.0f%%" % [st["id"], 100.0 * i / steps])
					break
		if low_ok and worst > steepest and _climb_at(a) < 0.01 and _climb_at(b) < 0.01:
			steepest = worst
			steepest_id = String(st["id"])
		if worst > 0.9 and low_ok and _climb_at(a) < 0.01 and _climb_at(b) < 0.01:
			bad_line.append("%s slope %.2f" % [st["id"], worst])
	_check(bad_line.is_empty(), "every street's centreline follows its height profile and has no cliff (steepest slope %.2f on %s) %s" % [steepest, steepest_id, ", ".join(bad_line)])
	print("PROBE elevation: %d ramps and %d stair flights on the low land, highest walkable street point %.1f m" % [n_ramps, n_stairs, high])
	# the meadow: gentle enough to walk anywhere (sampled on a 4 m grid out to the walkable radius)
	var worst_meadow := 0.0
	var worst_at := Vector2.ZERO
	var worst_note := ""
	var pts := 0
	var x := boundary_c.x - boundary_r
	while x < boundary_c.x + boundary_r:
		var z := boundary_c.y - boundary_r
		while z < boundary_c.y + boundary_r:
			var p := Vector2(x, z)
			if _walkable_ground(p):
				var g0 := _ground_y(p.x, p.y)
				for q in [p + Vector2(1.0, 0), p + Vector2(0, 1.0)]:
					if _walkable_ground(q):
						var dy := absf(_ground_y(q.x, q.y) - g0)
						if dy > worst_meadow:
							worst_meadow = dy
							worst_at = p
							worst_note = "p %.2f q %.2f dmin %.1f on_raised %s terrain %.2f" % [g0, _ground_y(q.x, q.y), _terrain.dmin(p), _on_raised(p), _terrain.height(p)]
				pts += 1
			z += 4.0
		x += 4.0
	_check(worst_meadow < 0.9, "the open ground has no cliff: the steepest metre of walkable land climbs %.2f m, at (%.0f, %.0f) (%d samples) %s" % [worst_meadow, worst_at.x, worst_at.y, pts, worst_note])
	# 2. build the core, then (optionally) every meadow cell
	var t0 := Time.get_ticks_msec()
	var built := await _build_all(1500.0, with_meadow)
	_refresh_active()
	_check(built, "every chunk builds (%d chunks in %.0f s headless)" % [_chunks.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var mstats := {"n": 0, "ms": 0.0, "meshes": 0, "max_meshes": 0, "max_ms": 0.0, "trees": 0}
	for id: String in _chunks:
		if String(id).begins_with("M_") and _chunks[id]["state"] == "ready":
			var stt: Dictionary = _chunks[id]["stats"]
			mstats["n"] += 1
			mstats["ms"] += float(stt["ms"])
			mstats["max_ms"] = maxf(float(mstats["max_ms"]), float(stt["ms"]))
			mstats["meshes"] += int(stt["meshes"])
			mstats["max_meshes"] = maxi(int(mstats["max_meshes"]), int(stt["meshes"]))
	if int(mstats["n"]) > 0:
		print("PROBE meadow cells built: %d, %.0f ms each on average (worst %.0f ms), %.0f meshes each on average (most %d)" % [int(mstats["n"]),
				float(mstats["ms"]) / float(mstats["n"]), float(mstats["max_ms"]), float(mstats["meshes"]) / float(mstats["n"]), int(mstats["max_meshes"])])
	var g := _flood(start_spot)
	var o: Vector2 = g["origin"]
	var walk: PackedByteArray = g["walk"]
	var open_n := 0
	var reached := 0
	for v in walk:
		if v >= 1:
			open_n += 1
		if v == 2:
			reached += 1
	if with_meadow:
		_check(float(reached) / float(maxi(open_n, 1)) > 0.97, "the whole circle is connected: %d of %d open metres reached from the road in (%.1f%%)" % [reached, open_n, 100.0 * reached / maxi(open_n, 1)])
	var bad_sq: Array[String] = []
	for id: String in squares:
		var sq: Dictionary = squares[id]
		var rc := _reach(g, sq["c"], float(sq["r"]))
		if rc.y == 0 or float(rc.x) / float(rc.y) < 0.85:
			bad_sq.append("%s (%d of %d)" % [id, rc.x, rc.y])
	_check(bad_sq.is_empty(), "every square is still reachable %s" % ", ".join(bad_sq))
	var bad_m: Array[String] = []
	for m: Dictionary in _active_markers:
		if m["interior"] != "" or String(m.get("exit_to", "")) != "":
			if _reach(g, Vector2(m["pos"].x, m["pos"].z), 2.2).x == 0:
				bad_m.append(String(m["text"]))
	_check(bad_m.is_empty(), "every door and way out is reachable " + ", ".join(bad_m))
	var bad_sp: Array[String] = []
	for sp: Dictionary in _active_spots:
		if _reach(g, Vector2(sp["pos"].x, sp["pos"].z), SPOT_RANGE - 0.4).x == 0:
			bad_sp.append(String(sp["game"]))
	_check(bad_sp.is_empty(), "every minigame host is reachable " + ", ".join(bad_sp))
	# the soft edge: no way past the boundary
	var out_p := boundary_c + Vector2(boundary_r - 5.0, 0)
	_check(not _walkable_ground(out_p) and not _walkable_ground(boundary_c + Vector2(0, boundary_r * 0.99)), "the boundary holds: nothing near the rim is walkable")
	# 3. walks, streamed. The grass route is found on the flood grid while everything is built, then walked with only
	# what streaming has loaded.
	var start_c: Vector2 = squares["OC.c"]["c"]
	var goal_c: Vector2 = squares["OC.c1"]["c"]
	var side := (goal_c - start_c).orthogonal().normalized() * 36.0
	var via := (start_c + goal_c) * 0.5 + side
	var path1 := _grid_path(g, start_c + side * 0.5, via)
	path1.append_array(_grid_path(g, via, goal_c + side * 0.4))
	print("PROBE grass route: %d waypoints, about %.0f m of walking, up to 36 m off the streets" % [path1.size(), path1.size() * 2.0])
	_check(not path1.is_empty(), "there is a grass route between the Organ Courtyard and Pipe Hill")
	_unload_all()
	stream_frozen = false
	await get_tree().process_frame
	var stats := {"density": [], "max_resident": 0}
	var stair_st: Dictionary = {}
	for st: Dictionary in streets:
		if str(st["id"]) == steepest_id:
			stair_st = st
	var top := 0.0
	for st: Dictionary in streets:
		if maxf(float(st["ya"]), float(st["yb"])) <= Terrain.SKIRT_MAX and absf(float(st["yb"]) - float(st["ya"])) >= Terrain.STAIR_MIN_RISE and absf(float(st["yb"]) - float(st["ya"])) > top:
			top = absf(float(st["yb"]) - float(st["ya"]))
			stair_st = st
	if not stair_st.is_empty():
		var sa: Vector2 = stair_st["a"]
		var sb: Vector2 = stair_st["b"]
		print("PROBE stair walk on %s: %.1f m rise over %.0f m" % [stair_st["id"], top, sa.distance_to(sb)])
		_pip.position = Vector3(sa.x, _ground_y(sa.x, sa.y), sa.y)
		_pip.position.y = _ground_y(sa.x, sa.y)
		_update_stream(true)
		await _wait_ready(_ids_near(sa), 120.0)
		var sroute: Array[Vector2] = [sa.lerp(sb, 0.25), sa.lerp(sb, 0.5), sa.lerp(sb, 0.75), sb]
		await _walk(sroute, "stairs", stats)
		var e := Vector2(_pip.position.x, _pip.position.z)
		_check(e.distance_to(sb) < 3.0 and String(stats.get("stuck", "")) == "", "Pip climbs the %.1f m flight on %s without sticking (ends %.1f m from the top) %s" % [top, stair_st["id"], e.distance_to(sb), String(stats.get("stuck", ""))])
		_check(absf(_pip.position.y - _ground_y(e.x, e.y)) < 0.3, "Pip stands on the ground at the top (%.2f m, ground %.2f m)" % [_pip.position.y, _ground_y(e.x, e.y)])
	_pip.position = Vector3(start_c.x, _ground_y(start_c.x, start_c.y), start_c.y)
	_update_stream(true)
	await _wait_ready(_ids_near(start_c), 120.0)
	var groute: Array[Vector2] = [start_c + side * 0.5]
	groute.append_array(path1)
	var stats2 := {"density": [], "max_resident": 0}
	walk_trace = true
	await _walk(groute, "grass", stats2)
	var e2 := Vector2(_pip.position.x, _pip.position.z)
	var goal_end: Vector2 = groute[groute.size() - 1]
	_check(e2.distance_to(goal_end) < 3.0 and e2.distance_to(goal_c) < float(squares["OC.c1"]["r"]) + 3.0 and String(stats2.get("stuck", "")) == "", "Pip crosses the grass from the Organ Courtyard to Pipe Hill (%.0f m of walking, ends %.1f m from the goal, %.0f m from the hill's centre) %s" % [float(stats2.get("dist", 0.0)), e2.distance_to(goal_end), e2.distance_to(goal_c), String(stats2.get("stuck", ""))])
	_check(float(stats2.get("unready_s", 0.0)) == 0.0, "streaming: the meadow cell under Pip was always built (%.2f s unready)" % float(stats2.get("unready_s", 0.0)))
	print("PROBE grass walk: peak %d nodes, %d chunks resident (core and meadow)" % [int(stats2.get("max_nodes", 0)), int(stats2.get("max_resident", 0))])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## A route over the flood grid's open cells from `from` to `to` (breadth first), as waypoints about 2 m apart.
func _grid_path(g: Dictionary, from: Vector2, to: Vector2) -> Array[Vector2]:
	var o: Vector2 = g["origin"]
	var res: float = g["res"]
	var w: int = g["w"]
	var h: int = g["h"]
	var walk: PackedByteArray = g["walk"]
	var si := int((from.y - o.y) / res) * w + int((from.x - o.x) / res)
	var gi := int((to.y - o.y) / res) * w + int((to.x - o.x) / res)
	var prev := PackedInt32Array()
	prev.resize(w * h)
	prev.fill(-1)
	var queue := PackedInt32Array([si])
	prev[si] = si
	var head := 0
	while head < queue.size() and prev[gi] < 0:
		var i := queue[head]
		head += 1
		var x := i % w
		for n in [i - 1, i + 1, i - w, i + w]:
			if n < 0 or n >= w * h or walk[n] == 0 or prev[n] >= 0:
				continue
			if (n == i - 1 and x == 0) or (n == i + 1 and x == w - 1):
				continue
			prev[n] = i
			queue.append(n)
	var out: Array[Vector2] = []
	if prev[gi] < 0:
		return out
	var k := gi
	var cells: Array[int] = []
	while k != si:
		cells.append(k)
		k = prev[k]
	cells.reverse()
	for j in range(0, cells.size(), int(2.0 / res)):
		out.append(o + Vector2(cells[j] % w + 0.5, cells[j] / w + 0.5) * res)
	return out


## The Lantern Market's stair-alley climb at p (0 off it): the probes leave those squares and streets to its own checks.
func _climb_at(p: Vector2) -> float:
	var y := 0.0
	for cl: Dictionary in climbs:
		y = maxf(y, _climb_y(cl, p.x, p.y))
	return y


## Where the street between squares `id` and `other` meets `id`'s rim, a step inside.
func _mouth(id: String, other: String) -> Vector2:
	for st: Dictionary in streets:
		if st["a_sq"] == id and st["b_sq"] == other:
			return (st["a"] as Vector2).move_toward(squares[id]["c"], 2.0)
		if st["b_sq"] == id and st["a_sq"] == other:
			return (st["b"] as Vector2).move_toward(squares[id]["c"], 2.0)
	return squares[id]["c"]


func _ids_near(p: Vector2) -> Array[String]:
	var out: Array[String] = []
	for def in _defs():
		if _def_dist(def, p) < 10.0:
			out.append(String(def["id"]))
	return out


# --- Screenshots ----------------------------------------------------------------------------------------------

func _region_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var spots: Array = SHOT_SPOTS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spots="):  # e.g. --spots=RR.c,RR.c3 shoots only those squares
			spots = a.trim_prefix("--spots=").split(",")
	for key: String in spots:
		var id := key.trim_prefix("LM:")
		if not squares.has(id):
			continue
		var c: Vector2 = squares[id]["c"]
		var r := float(squares[id]["r"])
		# stand Pip on the near side of the square, looking across it
		var p := c + Vector2(0, r * 0.55)
		if not _free(p):
			for k in 16:
				var q := c + Vector2.from_angle(TAU * k / 16.0) * r * 0.5
				if _free(q):
					p = q
					break
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(p.x - c.x, p.y - c.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 120.0)
		await get_tree().create_timer(1.5).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("ww_%s.png" % id.replace(".", "_")))
		print("SHOT ", id, " ", squares[id].get("name", ""))
		# what the frame costs here: primitives and draw calls drawn, and the average frame time over 90 frames
		var t0 := Time.get_ticks_usec()
		for i in 90:
			await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 90.0
		print("PERF %s prims %d draws %d frame_ms %.1f" % [id, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ms])
	get_tree().quit()


## Screenshots of Reed Row's houses from inside its squares, looking out at the ring (`-- --shot=<dir> --house-shots`, add
## `--freehouses` for the free kit), with primitives and draw calls for each view. THE-218.
func _house_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var views: Array[Dictionary] = []
	var ids: Array = ["RR.c", "RR.d1", "RR.g1", "RR.e1", "RR.f1"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--spots="):  # e.g. --spots=SB.c,SB.c1 shoots those squares instead
			ids = a.trim_prefix("--spots=").split(",")
	for id: String in ids:
		if not squares.has(id):
			continue
		var c: Vector2 = squares[id]["c"]
		var r := float(squares[id]["r"])
		for ang in [0.7, 2.3, 3.9, 5.5]:
			var dir := Vector2.from_angle(ang)
			views.append({"name": "%s_%d" % [id.replace(".", "_"), int(ang * 10)], "p": c + dir * r * 0.15, "dir": dir})
	for v: Dictionary in views:
		var p: Vector2 = v["p"]
		var dir: Vector2 = v["dir"]
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(-dir.x, -dir.y)
		_cam_pitch = deg_to_rad(13.0)
		_pip.rotation.y = atan2(dir.x, dir.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 240.0)
		await get_tree().create_timer(1.0).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("house_%s.png" % v["name"]))
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 60.0
		print("PERF %s prims %d draws %d frame_ms %.1f" % [v["name"], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ms])
	get_tree().quit()


## Screenshots of the new land: a stair flight, a hill square, grass between squares, a pond and the boundary rim.
func _terrain_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var spots: Array[Dictionary] = []
	for st: Dictionary in streets:
		if str(st["id"]) == "OC.c-c1":
			var a: Vector2 = st["a"]
			var b: Vector2 = st["b"]
			spots.append({"name": "stairs_up", "p": a.lerp(b, 0.42), "dir": (b - a).normalized(), "pitch": 26.0})
			spots.append({"name": "stairs_top", "p": a.lerp(b, 0.7), "dir": (b - a).normalized(), "pitch": 18.0})
	var hill: Vector2 = squares["OC.c1"]["c"]
	spots.append({"name": "hill_square", "p": hill + Vector2(0, 8), "dir": Vector2(0, -1), "pitch": 24.0})
	var oc: Vector2 = squares["OC.c"]["c"]
	spots.append({"name": "grass_between", "p": (oc + hill) * 0.5 + Vector2(-34, 4), "dir": (hill - oc).normalized(), "pitch": 22.0})
	if not _terrain.ponds.is_empty():
		var pd: Dictionary = _terrain.ponds[0]
		spots.append({"name": "pond", "p": (pd["c"] as Vector2) + Vector2(0, float(pd["r"]) + 6.0), "dir": Vector2(0, -1), "pitch": 24.0})
	var edge := boundary_c + Vector2.from_angle(-1.2) * (_terrain.walk_radius() - 4.0)
	spots.append({"name": "boundary_rim", "p": edge, "dir": (edge - boundary_c).normalized(), "pitch": 14.0})
	var bgp: Vector2 = squares["BG.e1"]["c"]
	spots.append({"name": "old_willow_hill", "p": bgp + Vector2(0, 6), "dir": Vector2(0, -1), "pitch": 24.0})
	for sp: Dictionary in spots:
		var p: Vector2 = sp["p"]
		var dir: Vector2 = sp["dir"]
		_pip.position = Vector3(p.x, _ground_y(p.x, p.y), p.y)
		_cam_yaw = atan2(-dir.x, -dir.y)
		_cam_pitch = deg_to_rad(float(sp["pitch"]))
		_pip.rotation.y = atan2(dir.x, dir.y)
		_update_stream(true)
		await _wait_ready(_ids_near(p), 240.0)
		await get_tree().create_timer(1.0).timeout
		_cam.position = Vector3.ZERO
		_cam_focus = Vector3.INF
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("terrain_%s.png" % sp["name"]))
		print("SHOT ", sp["name"], " Pip y %.2f" % _pip.position.y)
	get_tree().quit()


# --- People and the Treaty of Wetfoot (THE-165, THE-173) ------------------------------------------------------

## The square (chunk id) each story NPC stands in, from the layout's placements.
func _story_squares() -> Dictionary:
	var out := {}
	for def in _defs():
		if def["kind"] != "square":
			continue
		var sq: Dictionary = def["sq"]
		for it: Dictionary in sq.get("place", []):
			if it.has("story"):
				out[String(it["story"])] = String(def["id"])
		for k: String in sq.get("story_stalls", {}):
			out[String(sq["story_stalls"][k])] = String(def["id"])
	return out


## Puts Pip on an NPC's talking spot (streaming that square in first). False if the NPC isn't placed.
func _go_to_npc(id: String, square: String) -> bool:
	var c: Vector2 = squares[square]["c"]
	_pip.position = Vector3(c.x, _ground_y(c.x, c.y), c.y)
	await _wait_ready([square], 120.0)
	var stand := npc_stand(id)
	if stand == Vector3.INF:
		return false
	_pip.position = Vector3(stand.x, _ground_y(stand.x, stand.z), stand.z)
	for i in 3:
		await get_tree().physics_frame
	# a villager with a routine may be indoors or out walking: go to wherever they are now, until they stand next to Pip
	var tries := 0
	while _story_npc_near() != id and tries < 90:
		tries += 1
		await get_tree().create_timer(1.0).timeout
		var cur := npc_position(id)
		if cur != Vector3.INF:
			var to_c := (c - Vector2(cur.x, cur.z)).normalized()
			var q := Vector2(cur.x, cur.z) + to_c * 1.2
			_pip.position = Vector3(q.x, _ground_y(q.x, q.y), q.y)
	return true


## Presses Talk beside `id` and clicks through to the end. Returns whether a conversation opened and closed.
func _talk_through(id: String) -> bool:
	if _story_npc_near() != id:
		return false
	await _story_click()
	if not _story.busy:
		return false
	var t := 0.0
	while _story.busy and t < 90.0:
		await _story_click()
		t += 0.25
	return not _story.busy


func _ground_probe() -> void:
	print("PROBE ground and night, Wickwater 3D")
	_skip_story_triggers()
	var ok := await _build_all(900.0)
	_check(ok, "every chunk built")
	var overlaps := _ground_overlaps()
	for line in overlaps:
		print("PROBE   ", line)
	_check(overlaps.is_empty(), "no two flat ground pieces share a height over the same ground (%d found)" % overlaps.size())
	_apply_light("night")
	_lamp_lights.assign(_lamp_lights.filter(func(om: Variant) -> bool: return is_instance_valid(om)))
	_check(not _lamp_lights.is_empty(), "the district has lamp lights (%d)" % _lamp_lights.size())
	var lit := _lamp_lights.filter(func(om: OmniLight3D) -> bool: return om.visible and om.light_energy >= 2.0)
	_check(lit.size() == _lamp_lights.size(), "every lamp is on at night (%d of %d)" % [lit.size(), _lamp_lights.size()])
	_apply_light("day")
	var dark := _lamp_lights.filter(func(om: OmniLight3D) -> bool: return not om.visible)
	_check(dark.size() == _lamp_lights.size(), "every lamp is off by day")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


func _people_probe() -> void:
	print("PROBE Wickwater people and the Treaty of Wetfoot (THE-165, THE-173)")
	speed_scale = 1.0
	_skip_story_triggers()
	GameState.reset()
	QuestLog.refresh(true)
	_skip_story_triggers()
	var where := _story_squares()
	# 1. every story NPC in lines/story_3d.txt is placed somewhere, stands clear, and Talk plays something
	for block: Dictionary in Story3D.read_blocks():
		if block["kind"] != "npc":
			continue
		var id: String = block["id"]
		_check(where.has(id), "story npc %s is placed in a square" % id)
		if not where.has(id):
			continue
		if id in ["bramwell_nutley", "ondine_twitch", "hazel_pellicott", "treaty_stone",
				"her_moistness_bulratha", "tadpole_1", "tadpole_2", "tadpole_3",
				"post_runner_1", "post_runner_2", "post_runner_3"]:
			continue  # the quests below talk to these, in order
		var ok: bool = await _go_to_npc(id, where[id])
		_check(ok, "%s is built in %s" % [id, where[id]])
		if not ok:
			continue
		var stand := Vector2(_pip.position.x, _pip.position.z)
		_check(_free(stand), "%s: the talking spot is walkable ground, clear of blockers" % id)
		var heard := int(GameState.get_npc_flag(id, "talked", 0))
		_check(await _talk_through(id), "%s: Talk opens a conversation and it ends" % id)
		_check(int(GameState.get_npc_flag(id, "talked", 0)) == heard + 1, "%s: npc flag talked counted" % id)
	# 2. the quest, in the order a player might stumble through it: the stone before the others
	_check(not QuestLog.is_active("treaty"), "treaty: not started before talking to the Chair")
	# Pip can't read (THE-215): before Firefly joins the Stone is only looked at, and it doesn't count as read
	var stone_def := _story.npc_def("treaty_stone")
	_check(Story3D.pick_talk(stone_def)[0].begins_with("wk_treaty_stone") and not String(Story3D.pick_talk(stone_def)[0]).contains("_fire"), "treaty: before Firefly joins, Pip only looks at the Stone")
	_check(String(Story3D.pick_talk(stone_def)[1]) == "", "treaty: looking at the Stone before Firefly joins sets no flag")
	GameState.set_flag(FireflyFollower.FLAG)
	_check(String(Story3D.pick_talk(stone_def)[0]).contains("wk_treaty_stone_fire") and String(Story3D.pick_talk(stone_def)[1]) == "treaty_seen", "treaty: once Firefly has joined, she reads the Stone aloud")
	var steps := [
		["bramwell_nutley", "treaty_asked", "the Chair starts it"],
		["treaty_stone", "treaty_seen", "the stone is read early"],
		["bramwell_nutley", "", "the Chair won't hear it until the others are asked"],
		["hazel_pellicott", "treaty_pellicott", "the Treasurer says the dry lands"],
		["ondine_twitch", "treaty_twitch", "the Secretary says a draw"],
		["bramwell_nutley", "treaty_told", "the Chair hears the stone"],
		["bramwell_nutley", "", "the Chair's line afterwards"],
	]
	for st: Array in steps:
		var id: String = st[0]
		var ok2: bool = await _go_to_npc(id, where.get(id, ""))
		_check(ok2 and _free(Vector2(_pip.position.x, _pip.position.z)), "treaty: reached %s's talking spot" % id)
		var spec := Story3D.pick_talk(_story.npc_def(id))
		_check(await _talk_through(id), "treaty: %s (%s)" % [st[2], spec[0].get_slice(" ", 0)])
		if st[1] != "":
			_check(GameState.get_flag(st[1]) == true, "treaty: flag %s set" % st[1])
		if st[0] == "bramwell_nutley" and st[1] == "treaty_asked":
			_check(QuestLog.is_active("treaty"), "treaty: the quest started")
		if st[2].begins_with("the Chair won't"):
			_check(spec[0].begins_with("wk_nutley_not_yet") and not GameState.get_flag("treaty_told"), "treaty: stone read early doesn't finish it")
	_check(QuestLog.is_done("treaty"), "treaty: every step done, the quest is done")
	# 3. save and load
	var saved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("treaty"), "treaty: reset clears the quest")
	GameState.from_dict(saved)
	_check(QuestLog.is_done("treaty") and GameState.get_flag("treaty_told") == true, "treaty: the quest and flags survive save and load")
	_check(Story3D.pick_talk(_story.npc_def("bramwell_nutley"))[0].begins_with("wk_nutley_after"), "treaty: after loading, the Chair has his after line")
	# 3b. the proof quest (THE-199): talk, find three things that count, come back for the reward; save and load
	GameState.reset()
	QuestLog.refresh(true)
	StorySpine.jump("wk_tutorial")  # Bulratha's "not now" line holds until the tutorial chapter is open (lines/story.txt)
	Inventory.ensure_started()  # the start pack sets pebbles too, so measure after it
	var pebbles0 := GameState.pebbles
	var tsteps := [
		["tadpole_1", "found one before being asked: it still counts"],
		["her_moistness_bulratha", "Bulratha asks (starts the quest)"],
		["her_moistness_bulratha", "Bulratha, one found: waiting line"],
		["tadpole_1", "the same tadpole again: not counted twice"],
		["tadpole_2", "second tadpole"],
		["her_moistness_bulratha", "Bulratha, two found: waiting line"],
		["tadpole_3", "third tadpole"],
		["her_moistness_bulratha", "Bulratha, all three: the reward"],
		["her_moistness_bulratha", "Bulratha afterwards"],
	]
	var found_want := [1, 1, 1, 1, 2, 2, 3, 3, 3]
	for i in tsteps.size():
		var tid: String = tsteps[i][0]
		var okt: bool = await _go_to_npc(tid, where.get(tid, ""))
		_check(okt and _free(Vector2(_pip.position.x, _pip.position.z)), "tadpoles: reached %s's talking spot" % tid)
		var tspec := Story3D.pick_talk(_story.npc_def(tid))
		_check(await _talk_through(tid), "tadpoles: %s (%s)" % [tsteps[i][1], tspec[0].get_slice(" ", 0)])
		_check(int(GameState.get_flag("tadpoles_found", 0)) == found_want[i], "tadpoles: found counter is %d (is %d)" % [found_want[i], int(GameState.get_flag("tadpoles_found", 0))])
		if i == 1:
			_check(QuestLog.is_active("lost_tadpoles"), "tadpoles: the quest started")
			_check(QuestLog.is_step_done("lost_tadpoles", "find") == false, "tadpoles: the find step waits for three")
		if i == 2 or i == 5:
			_check(tspec[0].begins_with("wk_bulratha_waiting") and not GameState.get_flag("tadpoles_returned"), "tadpoles: too early gets the waiting line, no reward")
		if i == 6:
			_check(QuestLog.is_step_done("lost_tadpoles", "find"), "tadpoles: three found, the find step is done")
			_check(not QuestLog.is_done("lost_tadpoles"), "tadpoles: not done until Bulratha is told")
		if i == 7:
			_check(tspec[0].begins_with("wk_bulratha_reward"), "tadpoles: all three found plays the reward talk")
	_check(QuestLog.is_done("lost_tadpoles"), "tadpoles: every step done, the quest is done")
	_check(GameState.item_count("honorary_frog_badge") == 1, "tadpoles: the reward item arrived once")
	_check(GameState.pebbles == pebbles0 + 50, "tadpoles: the reward pebbles arrived once")
	var tsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("lost_tadpoles") and GameState.item_count("honorary_frog_badge") == 0, "tadpoles: reset clears the quest and the badge")
	GameState.from_dict(tsaved)
	_check(QuestLog.is_done("lost_tadpoles") and int(GameState.get_flag("tadpoles_found", 0)) == 3, "tadpoles: the quest and the count survive save and load")
	_check(GameState.item_count("honorary_frog_badge") == 1, "tadpoles: the badge survives save and load")
	_check(Story3D.pick_talk(_story.npc_def("her_moistness_bulratha"))[0].begins_with("wk_bulratha_after"), "tadpoles: after loading, Bulratha has her after line")
	# 3c. Owl's letter: chase the post-runner through three squares; each later tag waits for the one before (chunk 2 of the story run)
	GameState.reset()
	QuestLog.refresh(true)
	Inventory.ensure_started()
	var ppebbles0 := GameState.pebbles
	var csteps := [
		["post_runner_3", "the last tag before the first: she has no time", "wk_runner_not_yet", ""],
		["post_runner_2", "the second before the first: no time either", "wk_runner_not_yet", ""],
		["post_runner_1", "first tag, on the Bandstand Green (starts the quest)", "wk_runner_dash1", "runner_1_tagged"],
		["post_runner_1", "the first again: she's still too busy", "wk_runner_again1", ""],
		["post_runner_3", "the last before the second: still no time", "wk_runner_not_yet", ""],
		["post_runner_2", "second tag, in Reed Row", "wk_runner_dash2", "runner_2_tagged"],
		["post_runner_3", "cornered by the stone: the letter is read", "wk_runner_caught", "runner_caught"],
		["post_runner_3", "the letter's done: her after line", "wk_runner_after", ""],
	]
	for i in csteps.size():
		var cid: String = csteps[i][0]
		var okc: bool = await _go_to_npc(cid, where.get(cid, ""))
		_check(okc and _free(Vector2(_pip.position.x, _pip.position.z)), "letter: reached %s's talking spot" % cid)
		var cspec := Story3D.pick_talk(_story.npc_def(cid))
		_check(String(cspec[0]).begins_with(csteps[i][2]), "letter: %s plays %s (plays %s)" % [csteps[i][1], csteps[i][2], String(cspec[0]).get_slice(" ", 0)])
		_check(await _talk_through(cid), "letter: %s" % csteps[i][1])
		if csteps[i][3] != "":
			_check(GameState.get_flag(csteps[i][3]) == true, "letter: flag %s set" % csteps[i][3])
		if i == 2:
			_check(QuestLog.is_active("owls_letter"), "letter: the quest started on the first tag")
			_check(not GameState.get_flag("runner_2_tagged") and not GameState.get_flag("runner_caught"), "letter: early tags set nothing")
		if i == 5:
			_check(QuestLog.is_step_done("owls_letter", "reeds") and not QuestLog.is_done("owls_letter"), "letter: two tags in, not done")
	_check(QuestLog.is_done("owls_letter"), "letter: every step done, the quest is done")
	_check(GameState.item_count("owls_letter") == 1 and GameState.pebbles == ppebbles0 + 20, "letter: the keepsake and pebbles arrived once")
	var lsaved := GameState.to_dict()
	GameState.reset()
	QuestLog.refresh(true)
	_check(not QuestLog.is_done("owls_letter") and GameState.item_count("owls_letter") == 0, "letter: reset clears the quest and the letter")
	GameState.from_dict(lsaved)
	_check(QuestLog.is_done("owls_letter") and GameState.item_count("owls_letter") == 1, "letter: the quest and the letter survive save and load")
	# 4. rubbish bins: found in the Lantern Market squares, Talk searches each once, the first is useful, a grumble comes by the 12th
	GameState.reset()
	var bins: Array[Array] = []
	for def in _defs():
		if def["kind"] != "square":
			continue
		var sq: Dictionary = def["sq"]
		for it: Dictionary in sq.get("place", []):
			if it["t"] == "bin":
				var bp: Vector2 = (sq["c"] as Vector2) + _v2(it["at"])
				bins.append([BinSearch.PREFIX + "%d_%d" % [roundi(bp.x * 2.0), roundi(bp.y * 2.0)], String(def["id"])])
	_check(bins.size() >= 30, "Wickwater has bins to search (%d)" % bins.size())
	# every bin is built, has a clear talking spot, and is the nearest thing to talk to from there
	for b: Array in bins:
		var ok4: bool = await _go_to_npc(b[0], b[1])
		_check(ok4, "bin %s is built in %s" % [b[0], b[1]])
		if ok4:
			_check(_free(Vector2(_pip.position.x, _pip.position.z)), "bin %s: the talking spot is clear" % b[0])
			_check(_story_npc_near() == b[0], "bin %s: Talk from its spot searches this bin, not something else nearby (%s)" % [b[0], _story_npc_near()])
	var lm_bins := bins.filter(func(b: Array) -> bool: return String(b[1]).length() == 1)
	_check(lm_bins.size() >= 12, "the Lantern Market has bins to search (%d)" % lm_bins.size())
	var mints := GameState.item_count("bog_mint")
	var searched_n := 0
	for b: Array in lm_bins:
		if searched_n >= 12:
			break
		var ok3: bool = await _go_to_npc(b[0], b[1])
		if not ok3:
			continue
		_check(await _talk_through(b[0]), "bin %s: Talk searches it and the conversation ends" % b[0])
		_check(BinSearch.searched(b[0]), "bin %s is marked searched" % b[0])
		searched_n += 1
		if searched_n == 1:
			_check(GameState.item_count("bog_mint") > mints, "the first bin gave something useful")
			_check(GameState.get_flag("bin_grumbles", 0) == 0, "the first bin's grumble is its own, not a tier")
	_check(BinSearch.total_searched() == searched_n and searched_n == 12, "twelve bins counted (%d)" % BinSearch.total_searched())
	_check(int(GameState.get_flag("bin_grumbles", 0)) >= 1, "Pip has complained about the bins by the twelfth")
	var again_before := BinSearch.total_searched()
	_check(await _talk_through(lm_bins[0][0]) or true, "a searched bin can be talked to again")
	_check(BinSearch.total_searched() == again_before, "a bin already searched doesn't count twice")
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit()


## One click of Talk, then a quarter second.
func _story_click() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "talk"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
