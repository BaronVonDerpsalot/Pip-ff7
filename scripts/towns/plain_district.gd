extends "res://scripts/towns/strand_road.gd"
## Any district of Tidesend in plain grey, to walk round before it is dressed (THE-427, docs/recipes/town-map.md, "A plain district"). A scene says which
## map it is (`map`), and nothing here knows a place by number. One with something of its own to build extends this (strand.gd).
## Talk turns the tide, until the tide has a mind of its own.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/reach.tscn -- --check       PASS or FAIL; =low, mid, high or land for a part of it
##   ... --fixed-fps 60 ... -- --shot=<dir>                                                      pictures (needs a display)

const BUSH := 2.6            ## metres between the bushes of a thicket
const STONE := Color(0.60, 0.59, 0.56)
const LEAF := Color(0.46, 0.53, 0.40)
const REED := Color(0.62, 0.60, 0.42)
const GRAVEL := Color(0.72, 0.69, 0.63)
const SIGN_UP := {"exit": 4.6, "building": 10.5, "place": 3.6}

@export var map := ""

var _lumps: Array[Dictionary] = []   ## boulders and bushes: {at, r, bush}


## Until it is dressed. One that is (looks_district.gd) says so, and wears Tidesend's look.
func _dressed() -> bool:
	return false


func _map_id() -> String:
	return map


func _called() -> String:
	return "%s, drawn plain" % ground.data["name"] if not _dressed() else String(ground.data["name"])


## Boulders and bushes are plots nothing is built on, so that the plan of the ground goes round them.
func _town() -> TownGround:
	var g := super()
	if _dressed():   # TownScatter's then, cut out of the cliff's own stone
		return g
	for p in g.pins:
		if p["kind"] == "boulder":
			_lump(g, Vector2(p["x"], p["y"]), float(p["r"]), false)
	for s: Dictionary in g.data["shapes"]:
		if s["layer"] == "thicket":
			var line := g._points(s["line"])
			var box := TownGround._box(line, 0.0)
			var row := 0
			var y := box.position.y + 1.0
			while y < box.end.y:
				var x := box.position.x + (BUSH * 0.5 if row % 2 == 1 else 0.0)
				while x < box.end.x:
					var at := Vector2(x, y) + Vector2(fposmod(x * 3.7 + y * 1.3, 1.0) - 0.5, fposmod(x * 1.9 + y * 4.1, 1.0) - 0.5) * 0.8
					if Geometry2D.is_point_in_polygon(at, line):
						_lump(g, at, 1.0 + 0.5 * fposmod(x * 5.3 + y * 2.9, 1.0), true)
					x += BUSH
				y += BUSH * 0.87
				row += 1
	return g


func _lump(g: TownGround, at: Vector2, r: float, bush: bool) -> void:
	_lumps.append({"at": at, "r": r, "bush": bush})
	g._add_house(at, r * 1.7, r * 1.7, 0.0, 0.0, "")
	g.houses[-1]["climb"] = true   # no box is drawn for it
	g.houses[-1]["lump"] = true


# Plain until it is dressed, every one of these.
func _earth() -> Array[String]:
	return []


func _housed() -> void:
	if _dressed():
		super()


## Gravel is only a colour of the ground.
func _land_mesh() -> ArrayMesh:
	if _dressed():
		return super()
	var beds := []
	for s: Dictionary in ground.data["shapes"]:
		if s["layer"] == "gravel":
			var line := ground._points(s["line"])
			beds.append([TownGround._box(line, 0.0), line])
	var mesh := ground.ground_mesh()
	if beds.is_empty():
		return mesh
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in v.size():
		var p := Vector2(v[i].x, v[i].z)
		for bed: Array in beds:
			if (bed[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, bed[1]):
				c[i] = GRAVEL.darkened(0.12 * fposmod(p.x * 0.73 + p.y * 1.31, 1.0))
	a[Mesh.ARRAY_COLOR] = c
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func _dress_land(mi: MeshInstance3D) -> void:
	if _dressed():
		super(mi)
		return
	_paint_ground = ShaderMaterial.new()   # nothing wears it


func _dress_space(mi: MeshInstance3D, s: Dictionary) -> void:
	if _dressed():
		await super(mi, s)


func _dress_rock(mi: MeshInstance3D, part: String, rock: TownRock) -> void:
	if _dressed():
		super(mi, part, rock)


## Bridges and piers have rails he can't walk through. A raised one's are part of it.
func _dress_way(way: MeshInstance3D, w: Dictionary) -> void:
	if _dressed():
		await super(way, w)
		return
	if w["kind"] != "bridge" or float(w["up"]) > 0.0:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _boards.rails(w)
	add_child(mi)
	mi.material_override = _rail_paint()
	_fence(_boards.rail_walls(w))


func _rail_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.45, 0.36, 0.30)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _hill_stop() -> float:
	return INF


func _build_tower() -> void:
	pass


func _stand_houses() -> PlankHouses:
	var plots := ground.houses
	ground.houses = []   # they stay plain boxes
	var kit := PlankHouses.new(ground, PlankHouses.KIT, {"blocks": 0, "lamps": false, "boats": false})
	ground.houses = plots
	_boards = PlankWays.new(ground, kit.rows)
	return kit


func _raise() -> void:
	await super()
	if _dressed():
		return
	await _breath()
	_build_lumps()
	await _breath()
	_build_scatter()
	_build_lamps()


# --- What lies about --------------------------------------------------------------------------------------------------------------------

func _build_lumps() -> void:
	if _lumps.is_empty():
		return
	var body := StaticBody3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 5
	var at: Array[Transform3D] = []
	var paint := PackedColorArray()
	for l in _lumps:
		var p: Vector2 = l["at"]
		var r: float = l["r"]
		var tall := r * (1.5 if l["bush"] else 1.25)
		var foot := Vector3(p.x, ground.height(p), p.y)
		at.append(Transform3D(Basis(Vector3.UP, p.x).scaled(Vector3(r, tall * 0.5, r) * 2.0), foot + Vector3.UP * tall * 0.25))
		paint.append((LEAF if l["bush"] else STONE).darkened(0.15 * fposmod(p.x * 0.7 + p.y, 1.0)))
		var shape := CollisionShape3D.new()   # upright sides: nobody climbs one by running at it
		var post := CylinderShape3D.new()
		post.radius = r * 0.85
		post.height = 3.0
		shape.shape = post
		shape.position = foot + Vector3.UP * 0.5
		body.add_child(shape)
	add_child(body)
	_many(ball, at, paint)


## Stones, tufts and reeds, to run through.
func _build_scatter() -> void:
	var kinds := [[SphereMesh.new(), Vector3(0.5, 0.35, 0.45), STONE], [SphereMesh.new(), Vector3(0.6, 0.5, 0.6), LEAF], [CylinderMesh.new(), Vector3(0.35, 1.3, 0.35), REED]]
	(kinds[2][0] as CylinderMesh).top_radius = 0.0
	(kinds[2][0] as CylinderMesh).height = 1.0
	for k in 3:
		if kinds[k][0] is SphereMesh:
			(kinds[k][0] as SphereMesh).radial_segments = 8
			(kinds[k][0] as SphereMesh).rings = 4
		else:
			(kinds[k][0] as CylinderMesh).radial_segments = 6
		var at: Array[Transform3D] = []
		var paint := PackedColorArray()
		for s: Array in ground.data.get("scatter", []):
			if int(s[2]) != k:
				continue
			for i in 3:   # in threes, as such things are
				var p := Vector2(s[0], s[1]) + Vector2.from_angle(float(s[0]) + i * 2.1) * 0.7 * i
				at.append(Transform3D(Basis(Vector3.UP, i + p.x).scaled((kinds[k][1] as Vector3) * (1.0 - 0.2 * i) * (2.0 if k < 2 else 1.0)), Vector3(p.x, ground.height(p) + (0.6 if k == 2 else 0.1), p.y)))
				paint.append((kinds[k][2] as Color).darkened(0.1 * i))
		_many(kinds[k][0], at, paint)


## Posts with a light on, in pairs down both sides of a way that has `lamps` on the map: metres from one pair to the next.
func _build_lamps() -> void:
	for d: Dictionary in ground.data["ways"]:
		if not d.has("lamps"):
			continue
		var w := ground.way(d["id"])
		var line: PackedVector2Array = w["line"]
		var posts: Array[Transform3D] = []
		var lights: Array[Transform3D] = []
		var next := float(d["lamps"]) * 0.5
		for i in range(1, line.size()):
			while next <= w["at"][i]:
				var t := inverse_lerp(w["at"][i - 1], w["at"][i], next)
				var mid := line[i - 1].lerp(line[i], t)
				var y := lerpf(w["y"][i - 1], w["y"][i], t)
				for side: float in [-1.0, 1.0]:
					var p := mid + (line[i] - line[i - 1]).normalized().orthogonal() * (float(w["w"]) * 0.5 + 0.05) * side
					if ground.ways.any(func(o: Dictionary) -> bool: return o != w and ground.deck(o, p, 0.5) > -INF):
						continue   # never in the mouth of another way
					posts.append(Transform3D(Basis.from_scale(Vector3(0.16, 3.4, 0.16)), Vector3(p.x, y + 1.7, p.y)))
					lights.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3(p.x, y + 3.6, p.y)))
				next += float(d["lamps"])
		var wood := PackedColorArray()
		wood.resize(posts.size())
		wood.fill(Color(0.45, 0.36, 0.30))
		_many(BoxMesh.new(), posts, wood)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 0.86, 0.55)
		wood.fill(Color.WHITE)
		_many(SphereMesh.new(), lights, wood).material_override = glow


func _many(mesh: Mesh, at: Array[Transform3D], paint: PackedColorArray) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_color(i, paint[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _plain()
	add_child(mi)
	return mi


## Names over everything, since there is nothing yet to know a place by. Seen from near by.
func _build_signs() -> void:
	if _dressed():
		return
	var before := get_child_count()
	for p in ground.pins:
		var up: float = SIGN_UP.get(p["kind"], 0.0)
		if up > 0.0 and p["id"] != ground.data["start"] and String(p["name"]) != "":
			_sign(("To " if p["kind"] == "exit" else "") + String(p["name"]), Vector2(p["x"], p["y"]), maxf(up, float(p.get("h", 0.0)) + 5.5))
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
	return "tide"


func _use() -> void:
	turn_tide()


func set_tide(to: String, at_once := false) -> void:
	super(to, at_once)
	say(_tide_says(to))


func _tide_says(to: String) -> String:
	return {"low": "The tide goes out.", "mid": "Middle tide.", "high": "The tide comes in."}[to]


## By itself, for trying out. In Tidesend it says nothing: nobody playing should be told how to work the sea with a button (the user, 2027-01-02).
func _hint_words() -> String:
	return "" if not alone else "%s    ·    %s    ·    Talk: turn the tide" % [_called(), TIDE_WORDS[ground.tide]]


# --- Checking it ------------------------------------------------------------------------------------------------------------------------

func _check(only := "") -> void:
	var part := func(id: String) -> bool: return only == "" or only.split(",").has(id)
	await _settle()
	for t: String in TIDES:
		if part.call(t):
			await _check_tide(t)
	if part.call("land"):
		await _check_land()
		_check_stops()
		await _check_pushes()
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _here() -> Vector2:
	return Vector2(pip.position.x, pip.position.z)


func _plan(f: Dictionary, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array()
	var c := _close_to(f, to)
	while f["back"].has(c):
		path.append(Vector2(c.x, c.y))
		c = f["back"][c]
	path.reverse()
	return path


## Everywhere that has a name: reached or not as the map says, how long the walk is, and then really run. Then every way that is open, end to end.
func _check_tide(tide: String) -> void:
	set_tide(tide, true)
	await _settle()
	var spots := {}
	for p in ground.pins:
		if p["kind"] in ["exit", "place"]:
			spots[p["name"]] = Vector2(p["x"], p["y"])
	for s in ground.spaces:
		spots[s["name"]] = (s["box"] as Rect2).get_center()
	var left: Array = spots.keys()
	var unreached := ground.ways.filter(func(w: Dictionary) -> bool: return ground.is_open(w))
	var words := PackedStringArray()
	for p in ground.pins:   # from the start, and then from any road in that can't be walked to from there at this tide
		if p["kind"] != "exit" or (p["name"] not in left and p["id"] != ground.data["start"]):
			continue
		if ground.stops.any(func(s: Dictionary) -> bool: return s["id"] == p["id"]):
			continue   # nobody comes in by a road with something in it
		var from := _step_in(p)
		var f := _flood(from)
		left.erase(p["name"])
		unreached = unreached.filter(func(w: Dictionary) -> bool: return not _gets_to(f, w))
		for id: String in left.duplicate():
			var c := _close_to(f, spots[id])
			if c.x < 0:
				continue
			left.erase(id)
			var far: float = f["dist"][c]
			var path := _plan(f, spots[id])
			put_pip(from)
			var t := _run_along(path, 0.35)
			words.append("%s %.0f s" % [id, t])
			if t < 0.0 or t > far / RUN * 1.15 + 2.0:
				_slow_spots(from, path)
				_ok(false, "%s: he runs to %s in %.0f s, planned %.0f" % [tide, id, t, far / RUN])
		if p["id"] == ground.data["start"]:   # the map's own walks say which roads out are cut off; a place is only reported
			for out in ground.pins:
				if out["name"] in left:
					_ok(out["kind"] != "exit" or (ground.data["walks"][tide] as Dictionary)[out["id"]] == null, "%s: %s can't be reached from %s" % [tide, out["name"], p["name"]])
	_ok(true, "%s: %s" % [tide, ", ".join(words) if not words.is_empty() else "nowhere to go from any road in"])
	# running a way from end to end says nothing about getting onto it: the Floating Market's boats once lay 2.5 m under their bridge
	_ok(unreached.is_empty(), "%s: every open way can be walked to: %s" % [tide, "yes" if unreached.is_empty() else ", ".join(unreached.map(func(w: Dictionary) -> String: return "not " + String(w["name"])))])
	var ran := 0
	for w in ground.ways:
		if not ground.is_open(w):
			continue
		var line: PackedVector2Array = (w["line"] as PackedVector2Array).duplicate()
		while line.size() > 2 and not Rect2(Vector2.ONE, ground.size - Vector2.ONE * 2.0).has_point(line[0]):
			line.remove_at(0)
		while line.size() > 2 and not Rect2(Vector2.ONE, ground.size - Vector2.ONE * 2.0).has_point(line[-1]):
			line.remove_at(line.size() - 1)
		for i in range(line.size() - 1, -1, -1):   # a road with something in it: as far as that, and back
			if ground.off_stop(line[i]) < TownGround.STOP_DEEP + 1.0:
				line = line.slice(0, i) if i > line.size() / 2 else line.slice(i + 1)
		for turn in 2:
			put_pip(line[0], ground.deck(w, line[0]) + 0.3)
			if _run_along(line, 0.8) < 0.0:
				_ok(false, "%s: he can't run along %s%s" % [tide, w["name"], "" if turn == 0 else ", backwards"])
			line.reverse()
		ran += 1
	_ok(ran > 0, "%s: he ran %d ways from end to end" % [tide, ran])


## Running at whatever is in a road that leads nowhere gets him no further, and he says why.
func _check_stops() -> void:
	for s in ground.stops:
		var mid: Vector2 = (s["a"] + s["b"]) * 0.5
		var out := (ground.pin(s["id"]) - mid).normalized()
		var past := 0
		for turn: float in [0.0, 0.4, -0.4]:
			put_pip(mid - out * 5.0, float(s["y"]) + 0.5)
			for i in 180:
				pip.walk(out.rotated(turn), RUN, 1.0 / 60.0)
			past += 1 if (_here() - mid).dot(out) > -TownGround.STOP_DEEP else 0
		_ok(past == 0, "nobody gets past what is in the way of %s: %d" % [s["id"], past])


## Does the walk `f` get onto most of the way `w`, at the way's own height?
func _gets_to(f: Dictionary, w: Dictionary) -> bool:
	var line: PackedVector2Array = w["line"]
	var on := 0
	var of := 0
	for i in line.size():
		if not Rect2(Vector2.ONE, ground.size - Vector2.ONE * 2.0).has_point(line[i]):
			continue
		of += 1
		for z in 2:
			var c := Vector3i(roundi(line[i].x), roundi(line[i].y), z)
			if (f["dist"] as Dictionary).has(c) and absf(float(f["high"][c]) - float(w["y"][i])) < 0.6:
				on += 1
				break
	return on >= of * 0.6


## A few steps in along the road from an exit.
func _step_in(p: Dictionary) -> Vector2:
	if p["id"] == ground.data["start"]:
		return _first_step()
	var at := Vector2(p["x"], p["y"])
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		for k in line.size():
			if line[k].distance_to(at) < 0.5:   # the line goes on out past the map's edge
				var on := 1 if line.size() - k > k else -1
				while k + on >= 0 and k + on < line.size() and line[k].distance_to(at) < 5.0:
					k += on
				return line[k]
	return at.move_toward(ground.size * 0.5, 4.0)


## Where on a path he loses the most time.
func _slow_spots(from: Vector2, path: PackedVector2Array) -> void:
	put_pip(from)
	for i in range(0, path.size() - 12, 12):
		var part := path.slice(i, i + 13)
		var t := _run_along(part, 0.35)
		var want := 0.0
		for k in range(1, part.size()):
			want += part[k].distance_to(part[k - 1]) / RUN
		if t < 0.0 or t > want * 1.3 + 0.3:
			print("  slow from %s to %s: %.1f s, planned %.1f, now at %s" % [part[0], part[-1], t, want, pip.position])


## Pushed off every way on both sides, at every tide: he is never out in the water, and never under the ground.
func _check_pushes() -> void:
	for tide: String in TIDES:
		set_tide(tide, true)
		await _settle()
		var wet := 0
		var n := 0
		for w in ground.ways:
			if not ground.is_open(w):
				continue
			var line: PackedVector2Array = w["line"]
			for i in range(1, line.size() - 1, 3):
				if not Rect2(Vector2.ONE, ground.size - Vector2.ONE * 2.0).has_point(line[i]):
					continue
				for side: float in [-1.0, 1.0]:
					put_pip(line[i], ground.stand(line[i], w["y"][i]))
					var out := (line[i + 1] - line[i - 1]).normalized().orthogonal() * side
					for k in 150:
						pip.walk(out, RUN, 1.0 / 60.0)
					for k in 90:   # and let him land
						if pip.under != null:
							break
						pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
					n += 1
					if (pip.under == _land and not ground.firm(_here())) or pip.under == null or pip.position.y < ground.height(_here()) - 0.6:
						wet += 1
						if wet <= 6:
							print("  off %s at %s he ends at %s on %s, ground %.2f" % [w["name"], line[i].round(), pip.position, pip.under, ground.height(_here())])
		_ok(wet == 0, "%s: pushed off every way, he never ends in the water: %d of %d" % [tide, wet, n])


func _shots(dir: String) -> void:
	var shots: Array[Array] = []
	for s: Array in ground.data.get("shots", []):
		shots.append([s[0], Vector2(s[1], s[2]), Vector2(s[3], s[4]), s[5]])
	var far := maxf(ground.size.x * 0.75, ground.size.y)
	await _pictures(dir, shots, Vector3(ground.size.x * 0.5, far * 0.85, ground.size.y + far * 0.35), Vector3(ground.size.x * 0.5, 0, ground.size.y * 0.52))
