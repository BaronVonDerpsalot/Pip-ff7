extends "res://scripts/towns/strand_road.gd"
## Spawnbury's Strand in plain grey, to walk round before anything is dressed (docs/recipes/town-map.md, "A beach"). A long beach under one row of
## houses, a barge that cuts it in two, and a headland with a cove behind it. Its shape is tools/town_map/maps/strand.json, and nothing here but the
## barge knows a place by number. Talk turns the tide, until the tide has a mind of its own.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/strand.tscn -- --check       PASS or FAIL; =low, mid, high, sea or land for a part of it
##   ... --fixed-fps 60 ... -- --shot=<dir>                                                      pictures (needs a display)

const TURN := 20.0           ## seconds from one tide to the next: the edge of the sea comes up the sand slower than he walks
const BARGE := "The beached barge"
const DECK := 3.0            ## metres its deck stands over the sand under its middle
const OFF := 0.36            ## a side of the pier no higher than this over the sand has no rail
const TIDE_SAYS := {"low": "The tide goes out, and leaves things behind.", "mid": "Middle tide. The barge cuts the beach in two.", "high": "The tide comes in. There's only the top of the beach left."}

var barge: Node3D
var _plank: PackedVector3Array   ## up the barge's gangplank and along its deck, for --check


func _map_id() -> String:
	return "strand"


func _called() -> String:
	return "Spawnbury's Strand, drawn plain"


func _town() -> TownGround:
	var g := super()
	for h in g.houses:
		if h["name"] == BARGE:
			h["climb"] = true   # it is no box with a roof: _build_barge makes it
	return g


# Plain until it is dressed: take these four out, and _stand_houses, and it wears Tidesend's look.
func _earth() -> Array[String]:
	return []


func _housed() -> void:
	pass


func _land_mesh() -> ArrayMesh:
	return ground.ground_mesh()


func _dress_land(_mi: MeshInstance3D) -> void:
	_paint_ground = ShaderMaterial.new()   # nothing wears it


func _dress_space(_mi: MeshInstance3D, _s: Dictionary) -> void:
	pass


func _hill_stop() -> float:
	return INF   # dunes are for running up


func _stand_houses() -> PlankHouses:
	var plots := ground.houses
	ground.houses = []   # they stay plain boxes
	var kit := PlankHouses.new(ground, PlankHouses.KIT, {"blocks": 0, "lamps": false, "boats": false})
	ground.houses = plots
	_boards = PlankWays.new(ground, kit.rows)
	return kit


func _raise() -> void:
	tide_time = TURN
	await super()
	_build_barge()
	await _breath()
	_build_dig_spots()


## The pier has rails he can't walk through. Its first stretch is open, where the sand is no more than a step down; then its sides are boarded to
## the ground, until there is room to walk under it.
func _dress_way(_mi: MeshInstance3D, w: Dictionary) -> void:
	if w["kind"] != "bridge" or float(w["up"]) > 0.0:
		return
	var skirt := PackedVector3Array()
	var line: PackedVector2Array = w["line"]
	for i in line.size() - 1:
		var side := (line[i + 1] - line[i]).orthogonal().normalized() * float(w["w"]) * 0.5
		var n := maxi(1, ceili(line[i].distance_to(line[i + 1]) / 0.5))
		for k in n:
			for by: Vector2 in [side, -side]:
				var a := line[i].lerp(line[i + 1], float(k) / n) + by
				var b := line[i].lerp(line[i + 1], (k + 1.0) / n) + by
				var top := ground.deck(w, a, -0.1) + TownGround.LIFT
				var drop := top - ground.height(a)
				if drop < OFF:
					_boards.gaps.append(Vector3(a.x, a.y, 0.4))
				elif drop < 1.6:
					var a1 := Vector3(a.x, top, a.y)
					var b1 := Vector3(b.x, top, b.y)
					var down := Vector3.DOWN * (drop + 0.4)
					skirt.append_array([a1 + down, b1 + down, b1, a1 + down, b1, a1])
	var mi := MeshInstance3D.new()
	mi.mesh = _boards.rails(w)
	add_child(mi)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.45, 0.36, 0.30)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = paint
	_fence(_boards.rail_walls(w))
	if not skirt.is_empty():
		var boards := SurfaceTool.new()
		boards.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in skirt:
			boards.add_vertex(v)
		boards.generate_normals()
		var sides := MeshInstance3D.new()
		sides.mesh = boards.commit()
		sides.material_override = paint
		add_child(sides)
		_fence(skirt)


# --- What stands on the sand ------------------------------------------------------------------------------------------------------------

## A hull he can climb by its gangplank, sunk a little to one side, with a rail all round its deck.
func _build_barge() -> void:
	for h in ground.houses:
		if h["name"] != BARGE:
			continue
		var c: Vector2 = h["c"]
		var wide: float = h["w"]
		var long: float = h["d"]
		var down := Vector2.DOWN.rotated(h["a"])   # out to sea
		var bow := ground.height(c - down * long * 0.4)
		var stern := ground.height(c + down * long * 0.4)
		barge = Node3D.new()
		barge.position = Vector3(c.x, (bow + stern) * 0.5, c.y)
		barge.rotation = Vector3(atan2(bow - stern, long * 0.8), -float(h["a"]), deg_to_rad(3.0))
		var body := StaticBody3D.new()
		barge.add_child(body)
		var wood := Color(0.58, 0.40, 0.35)
		var half := Vector2(wide, long) * 0.5
		_slab(body, Vector3(0, DECK * 0.5 - 0.7, 0), Vector3(wide, DECK + 1.4, long), wood)
		var rail := wood.darkened(0.25)
		var gap := -half.y + 13.0                  # where the gangplank comes aboard, on the west side
		_slab(body, Vector3(half.x - 0.15, DECK + 0.45, 0), Vector3(0.3, 0.9, long), rail)
		for end: float in [-1.0, 1.0]:
			_slab(body, Vector3(0, DECK + 0.45, end * (half.y - 0.15)), Vector3(wide, 0.9, 0.3), rail)
		_slab(body, Vector3(-half.x + 0.15, DECK + 0.45, (gap - 1.5 - half.y) * 0.5), Vector3(0.3, 0.9, gap - 1.5 + half.y), rail)
		_slab(body, Vector3(-half.x + 0.15, DECK + 0.45, (gap + 1.5 + half.y) * 0.5), Vector3(0.3, 0.9, half.y - gap - 1.5), rail)
		_slab(body, Vector3(0.6, DECK + 1.5, half.y - 6.0), Vector3(wide - 4.0, 3.0, 7.0), wood.lightened(0.15))   # the cabin
		_slab(body, Vector3(0, DECK + 6.0, -2.0), Vector3(0.6, 12.0, 0.6), rail)
		_slab(body, Vector3(1.5, DECK + 0.05, 4.0), Vector3(4.0, 0.3, 4.0), rail)                                  # the hatch down to the hold
		# the gangplank: a landing beside the gap, and a slope from it back up the beach
		var out := -half.x - 1.25
		_slab(body, Vector3(out, DECK - 0.15, gap), Vector3(2.5, 0.3, 3.0), rail)
		_slab(body, Vector3(out - 1.15, DECK + 0.45, gap), Vector3(0.2, 0.9, 3.0), rail)
		_slab(body, Vector3(out, DECK + 0.45, gap + 1.4), Vector3(2.5, 0.9, 0.2), rail)
		var top := Vector3(out, DECK, gap - 1.5)
		var foot := Vector3(out, -0.5, gap - 14.5)
		var slope := _slab(body, (top + foot) * 0.5 + Vector3.DOWN * 0.15, Vector3(2.5, 0.3, top.distance_to(foot)), rail)
		slope.rotation.x = -atan2(top.y - foot.y, top.z - foot.z)
		add_child(barge)
		for at: Vector3 in [Vector3(out, 0, gap - 16.0), foot, top, Vector3(out, DECK, gap), Vector3(-1.0, DECK, gap), Vector3(-3.0, DECK, 2.0), Vector3(-half.x + 1.4, DECK, half.y - 1.5)]:
			var p := barge.transform * at
			p.y = maxf(p.y, ground.stand(Vector2(p.x, p.z), -INF))
			_plank.append(p)
		if gently:
			body.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


func _slab(body: StaticBody3D, at: Vector3, dims: Vector3, colour: Color) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = dims
	shape.position = at
	body.add_child(shape)
	_box(dims, colour, shape)
	return shape


## Mounds the sea covers and uncovers, where something is to be dug up.
func _build_dig_spots() -> void:
	for p in ground.pins:
		if p["kind"] == "dig":
			var mi := MeshInstance3D.new()
			var heap := SphereMesh.new()
			heap.radius = 0.9
			heap.height = 0.7
			mi.mesh = heap
			mi.material_override = (_box(Vector3.ONE * 0.12, Color(0.45, 0.36, 0.26), mi)).material_override
			mi.position = Vector3(p["x"], ground.height(Vector2(p["x"], p["y"])), p["y"])
			add_child(mi)


## Names over everything, since there is nothing yet to know a place by. Seen from near by.
func _build_signs() -> void:
	var before := get_child_count()
	for p in ground.pins:
		var up: float = {"exit": 4.6, "building": 10.5, "place": 3.6}.get(p["kind"], 0.0)
		if up > 0.0 and p["id"] != ground.data["start"]:
			_sign(("To " if p["kind"] == "exit" else "") + String(p["name"]), Vector2(p["x"], p["y"]), up)
	for s in ground.spaces:
		_sign(String(s["name"]), (s["box"] as Rect2).get_center(), 6.0)
	for s: Dictionary in ground.data["shapes"]:
		if s["layer"] == "land":
			_sign(String(s["name"]), TownGround._box(ground._points(s["line"]), 0.0).get_center(), 5.0)
	for i in range(before, get_child_count()):
		if get_child(i) is Label3D:
			(get_child(i) as Label3D).visibility_range_end = 75.0
			(get_child(i) as Label3D).position.y = maxf((get_child(i) as Label3D).position.y, 0.0)


# --- The tide ---------------------------------------------------------------------------------------------------------------------------

func _near() -> String:
	var at := Vector2(pip.position.x, pip.position.z)
	for p in ground.pins:
		if p["kind"] == "dig" and at.distance_to(Vector2(p["x"], p["y"])) < 2.5:
			return "dig"
	return "tide"


func _use() -> void:
	if _near() == "dig":
		say("Something is buried here. Pip can't dig yet.")
	else:
		turn_tide()


func set_tide(to: String, at_once := false) -> void:
	super(to, at_once)
	say(TIDE_SAYS[to])


func _hint_words() -> String:
	return "%s    ·    %s    ·    Talk: %s" % [_called(), TIDE_WORDS[ground.tide], "dig" if _near() == "dig" else "turn the tide"]


# --- Checking it ------------------------------------------------------------------------------------------------------------------------

func _check(only := "") -> void:
	var part := func(id: String) -> bool: return only == "" or only.split(",").has(id)
	await _settle()
	for t: String in TIDES:
		if part.call(t):
			await _check_tide(t)
	if part.call("sea"):
		await _check_sea()
	if part.call("land"):
		await _check_land()
		_ok(_climb(_plank), "up the barge's gangplank and along its deck")
		var back := _plank.duplicate()
		back.reverse()
		_ok(_climb(back), "and back down to the beach")
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _here() -> Vector2:
	return Vector2(pip.position.x, pip.position.z)


func _climb(trail: PackedVector3Array) -> bool:
	put_pip(Vector2(trail[0].x, trail[0].z), trail[0].y)
	pip.put(trail[0] + Vector3.UP * 0.3)
	for at in trail.slice(1):
		if _run_along(PackedVector2Array([Vector2(at.x, at.z)]), 0.4) < 0.0 or absf(pip.position.y - at.y) > 0.8:
			print("  off it at %s, wanted %s" % [pip.position, at])
			return false
	return true


## Everywhere that has a name, from the road in: reached or not as it should be, how long the walk is, and then really run.
func _check_tide(tide: String) -> void:
	set_tide(tide, true)
	await _settle()
	var from := _first_step()
	var f := _flood(from)
	var spots := {}
	for p in ground.pins:
		if p["kind"] in ["exit", "place", "dig"] and p["id"] != ground.data["start"]:
			spots[p["id"]] = Vector2(p["x"], p["y"])
	for s in ground.spaces:
		spots[s["name"]] = (s["box"] as Rect2).get_center()
	for s: Dictionary in ground.data["shapes"]:
		if s["layer"] == "land":
			spots[s["name"]] = TownGround._box(ground._points(s["line"]), 0.0).get_center()
	var words := PackedStringArray()
	for id: String in spots:
		var c := _close_to(f, spots[id])
		var dry := id.begins_with("d") or id in ["xSunken", "Gull Bar"]   # only the low tide leaves these a way
		if id == "look":   # on top of the headland: the plan's lower floor says nothing about it
			continue
		if c.x < 0 or (dry and tide != "low"):
			_ok(c.x < 0 and dry and tide != "low", "%s: %s is %s" % [tide, id, "cut off" if c.x < 0 else "reached, and shouldn't be"])
			continue
		var far: float = f["dist"][c]
		var path := _plan(f, spots[id])
		put_pip(from)
		var t := _run_along(path)
		words.append("%s %.0f s" % [id, t])
		_ok(t > 0.0 and t < far / RUN * 1.15 + 2.0, "%s: he runs to %s in %.0f s" % [tide, id, t])
	print("  %s: %s" % [tide, ", ".join(words)])
	# from one side of the barge to the other by the sand alone
	var h: Dictionary = ground.houses.filter(func(b: Dictionary) -> bool: return b["name"] == BARGE)[0]
	var end := (h["c"] as Vector2) + Vector2.DOWN.rotated(h["a"]) * (float(h["d"]) * 0.5 + 3.0)
	_ok(ground.can_walk(end) == (tide == "low"), "%s: the way round the barge's stern is %s" % [tide, "dry" if ground.can_walk(end) else "under water"])


## The plan doesn't know the pier is railed and boarded, but for its first stretch.
func _reaches(a: Vector2, y: float, b: Vector2) -> float:
	for w in ground.ways:
		if w["kind"] == "bridge" and float(w["up"]) <= 0.0 and (ground.deck(w, a) > -INF) != (ground.deck(w, b) > -INF):
			if ground.deck(w, a, -1.6) + TownGround.LIFT - minf(ground.height(a), ground.height(b)) > OFF - 0.06:
				return NAN
	return super(a, y, b)


func _plan(f: Dictionary, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	var c := _close_to(f, to)
	while f["back"].has(c):
		path.append(Vector2(c.x, c.y))
		c = f["back"][c]
	path.reverse()
	return path


## Nobody gets out of his depth, whatever the water does.
func _check_sea() -> void:
	for t: String in TIDES:
		set_tide(t, true)
		await _settle()
		var deep := 0
		var n := 0
		for x in range(10, int(ground.size.x) - 6, 8):
			var z := 60.0
			while z < ground.size.y and ground.water_at(Vector2(x, z)) < 1.0:
				z += 1.0
			if not ground.can_walk(Vector2(x, z)) or ground.house_at(Vector2(x, z), 0.6) >= 0 or ground.rocks[0].inside(Vector2(x, z)) > -TownRock.OUT - 1.0:
				continue
			n += 1
			put_pip(Vector2(x, z), 1.6)
			for i in 900:
				pip.walk(Vector2(0.25 if (x / 8) % 2 == 0 else -0.25, 1.0), RUN, 1.0 / 60.0)
			if pip.under == _land and (not ground.firm(_here()) or pip.position.y < ground.level - 0.5):
				deep += 1
				print("  in the sea at %s" % pip.position)
		_ok(deep == 0 and n > 20, "%s: running at the sea never takes him out of his depth: %d of %d" % [t, deep, n])
	# caught out on the flats when it turns
	for spot: Vector2 in [Vector2(52, 146), Vector2(150, 160), Vector2(206, 158), Vector2(300, 160)]:
		set_tide("low", true)
		await _settle()
		put_pip(spot)
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		set_tide("high")
		var jump := 0.0
		var was := _here()
		var late := 0
		while not is_equal_approx(ground.level, _tide_level()) or (_up_beach != Vector2.INF and late < 900):
			_tide_tick(1.0 / 60.0)
			_wade(1.0 / 60.0)
			late += 1 if is_equal_approx(ground.level, _tide_level()) else 0
			pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
			jump = maxf(jump, _here().distance_to(was))
			was = _here()
			if Engine.get_physics_frames() % 2 == 0:
				await get_tree().physics_frame
				if not is_inside_tree():
					return
		_ok(ground.can_walk(_here()) and pip.position.y > ground.level - 0.35 and jump < 0.5, "caught at %s, the tide walks him to %s, %.1f m at most at once" % [spot, _here().round(), jump])


func _shots(dir: String) -> void:
	await _pictures(dir, [["1_in_by_the_road", Vector2(26, 68), Vector2(1, 0.9), "mid"], ["2_the_front", Vector2(52, 92), Vector2(1, 0.25), "mid"],
			["3_promenade_and_barge", Vector2(150, 106), Vector2(0.4, 1), "mid"], ["4_barge_at_low", Vector2(140, 150), Vector2(1, -0.35), "low"],
			["5_beach_at_low", Vector2(230, 140), Vector2(-1, 0.1), "low"], ["6_the_same_at_high", Vector2(212, 118), Vector2(-1, 0.3), "high"],
			["7_from_the_headland", Vector2(294, 128), Vector2(-1, 0.05), "low"], ["8_the_cove", Vector2(330, 100), Vector2(-0.6, 1), "mid"],
			["9_lace_backs", Vector2(120, 78), Vector2(1, 0.1), "mid"], ["10_tide_steps", Vector2(267, 150), Vector2(0.05, 1), "low"]], Vector3(178, 190, 268), Vector3(178, 0, 100))
