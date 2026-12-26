extends "res://scripts/district_3d.gd"
## A whole town: the shared builder plus what any town has going on round Pip (steam and smoke, small wildlife, lamps and
## windows after dark, paper lanterns if it has a lake, moving water, place sounds, grass that parts, jetties), and the
## checks that walk it. A town extends this, names its map and kit in `_setup`, and adds what is its alone in
## `_attach_set_pieces` (scripts/wickwater_3d.gd is the one to read). How-to: docs/recipes/town-builder.md.
##
## Flags after `--`: --check (headless: build everything and see that every square, street, door, way out and minigame host
## can be reached).

var lanterns: LakeLanterns   ## the ones Pip launches on a lake (THE-319); null in a town without one
var steam: TownSteam   ## bath steam and chimney smoke (THE-317)
var wildlife: SmallWildlife   ## birds, butterflies, dragonflies, fish rings, fireflies (THE-316)
var sounds: PlaceSounds   ## fountains, reeds, baths, birds and frogs (THE-312)


func _ready() -> void:
	super()
	if not backdrop:
		steam = TownSteam.attach(self)
		wildlife = SmallWildlife.in_town(self)
		NightLook.attach(self)
		_attach_set_pieces()
		lanterns = LakeLanterns.attach(self)
		VillageWater.attach(self)
		sounds = PlaceSounds.in_town(self, _sound_spots())
		GrassStir.in_town(self)
	# the jetty at each lake where a game is played on the water (THE-232)
	for spot: Dictionary in MinigameSpots.spots():
		for lk: Dictionary in lakes:
			if spot.get("host", "") == "place" and spot.get("lake", "") == lk["id"] and not spot.has("stage"):
				SkimJetty.build(self, lake_anchor(lk))


## The town's own goings-on. Not called behind the title screen.
func _attach_set_pieces() -> void:
	pass


## The town's own sounds (PlaceSounds.spots).
func _sound_spots() -> Array[Dictionary]:
	return []


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--check"):
		_check_town.call_deferred()


## `-- --check`: the checks any town must pass, with a PASS or FAIL line each.
func _check_town() -> void:
	speed_scale = 1.0
	_skip_story_triggers()
	stream_frozen = true
	var built := await _build_all()
	_refresh_active()
	_check(built, "every chunk builds (%d chunks)" % _chunks.size())
	var g := _flood(start_spot)
	var bad: Array[String] = []
	for id: String in squares:
		var rc := _reach(g, squares[id]["c"], float(squares[id]["r"]))
		if rc.y == 0 or float(rc.x) / float(rc.y) < 0.85:
			bad.append("%s (%d of %d cells)" % [id, rc.x, rc.y])
	_check(bad.is_empty(), "every square is walkable from the start (%d squares) %s" % [squares.size(), ", ".join(bad)])
	bad.clear()
	for st: Dictionary in streets:
		if _reach(g, (st["a"] + st["b"]) * 0.5, street_half).x == 0:
			bad.append(String(st["id"]))
	_check(bad.is_empty(), "every street is walkable (%d streets) %s" % [streets.size(), ", ".join(bad)])
	bad.clear()
	for m: Dictionary in _active_markers:
		var exit_to := String(m.get("exit_to", ""))
		if m["interior"] == "" and exit_to == "":
			continue
		if exit_to != "" and not ResourceLoader.exists(exit_to):
			bad.append("%s leads to no scene" % m["text"])
		if _reach(g, Vector2(m["pos"].x, m["pos"].z), 2.2).x == 0:
			bad.append(String(m["text"]))
	_check(bad.is_empty(), "Pip can reach every door and way out " + ", ".join(bad))
	bad.clear()
	for sp: Dictionary in _active_spots:
		if _reach(g, Vector2(sp["pos"].x, sp["pos"].z), SPOT_RANGE - 0.4).x == 0:
			bad.append(String(sp["game"]))
	_check(bad.is_empty(), "every minigame host is reachable (%d) %s" % [_active_spots.size(), ", ".join(bad)])
	print("PROBE RESULT ", "PASS" if _fails.is_empty() else "FAIL (%d): %s" % [_fails.size(), "; ".join(_fails)])
	get_tree().quit(0 if _fails.is_empty() else 1)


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
		if not is_inside_tree():
			return false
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
