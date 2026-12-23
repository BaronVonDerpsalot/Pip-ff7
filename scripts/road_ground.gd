class_name RoadGround
extends RefCounted
## The floor of the 3D districts' squares, streets, lanes and winding roads as one surface (THE-309, docs/recipes/roads.md).
## `setup` turns the layout into a list of simple shapes (a circle, or a line with a width), each with how far its bare earth
## and its stones reach. Every patch of floor (`square`, `street`, `slope`) is a plain mesh lying on the land, and its shader
## (road_ground.gdshader) is handed the shapes near it and paints from the distance to them. A road that arrives at a square
## runs on to the middle here, so it always meets the circle, and the shader rounds its mouth off.
## The same distances answer for what may grow where: `earth_dist`, `stone_dist`.

const Terrain := preload("res://scripts/district_terrain.gd")
const SHADER := preload("res://scripts/road_ground.gdshader")
const MOST := 40            # shapes a patch can know: the shader's arrays
const CELL := 16.0
const PAD := 7.0            # floor drawn past a shape's bare earth: room for a rounded mouth and a frayed edge
const VERGE := 2.0          # bare earth either side of a street's stones
const TONGUE := 5.0         # metres a paved square's stones run out along a country road
const HUB := 0.5            # a square with less paving than this (its share of the radius) has no stone circle of its own
const LIFT := 0.085         # the stones' top above the square's level (Pip's feet and the props are set to it)
const SPOKES := 40
const NEAR := 9.0           # shapes further than this from a patch can't change it

enum {CIRCLE, STREET, LANE}

var _host: Node3D            # the district (scripts/district_3d.gd)
var _shapes: Array[Dictionary] = []   # {a, b, earth, stone, kind, cols: [earth a, earth b, stone a, stone b]}
var _grid := {}                       # CELL cell -> PackedInt32Array of shapes near it
var most_seen := 0                    # the most shapes any patch asked for (read by the probe)


func setup(host: Node3D) -> void:
	_host = host
	var half: float = host.street_half - 0.5
	for id: String in host.squares:
		var sq: Dictionary = host.squares[id]
		var c: Vector2 = sq["c"]
		var r := float(sq["r"])
		var look := DistrictLook.of(String(sq.get("district", "")))
		var cols := [look["dirt"][0], look["dirt"][1], look["paving"][0], look["paving"][1]]
		var stones := r * float(sq.get("paving", 0.5))
		if sq.get("ground", "dirt") == "grass":
			_add(c, c, r * 0.4, -1.0, CIRCLE, cols)
		else:
			_add(c, c, r + VERGE, stones if stones > HUB else -1.0, CIRCLE, cols)
	for st: Dictionary in host.streets:
		var look := DistrictLook.of(String(st.get("district", "")))
		var lane: bool = st.get("lane", false)
		var a: Vector2 = st["a"]
		var b: Vector2 = st["b"]
		var cols := [look["lane"] if lane else look["dirt"][0], look["dirt"][1], look["paving"][0], look["paving"][1]]
		if st.has("wind"):
			var w: Dictionary = st["wind"]
			var mid: Vector2 = host._wind_point(a, b, host._v2(w["ta"]), host._v2(w["tb"]), 0.5)
			_add(a, mid, half, -1.0, LANE, cols)
			_add(mid, b, half, -1.0, LANE, cols)
		else:
			_add(a, b, half if lane else half + VERGE, -1.0 if lane else half, LANE if lane else STREET, cols)
			if String(st.get("lamps_need", "")) != "":
				_add(b, b + (b - a).normalized() * host.FAR_ROAD_ON, half, -1.0, LANE, cols)
		for end: Array in [[a, st["a_sq"], b], [b, st["b_sq"], a]]:
			if String(end[1]) != "":
				_arrive(end[0], host.squares[end[1]], ((end[2] as Vector2) - (end[0] as Vector2)).normalized(), lane, half)


## A road carried on from the rim of the square it reaches to the middle, in the square's own colours.
func _arrive(at: Vector2, sq: Dictionary, away: Vector2, lane: bool, half: float) -> void:
	var c: Vector2 = sq["c"]
	var look := DistrictLook.of(String(sq.get("district", "")))
	var cols := [look["dirt"][0], look["dirt"][1], look["paving"][0], look["paving"][1]]
	if sq.get("ground", "dirt") == "grass":
		# a park: the stones give out just inside, and a trodden path goes on over the grass
		if not lane:
			_add(at, at.move_toward(c, 1.5), half * 0.8, half * 0.8, STREET, cols)
		_add(at, c, half * 0.55, -1.0, STREET, cols)
	elif (sq.get("place", []) as Array).any(func(it: Dictionary) -> bool: return it.get("t", "") == "muddy_rec"):
		_add(at, at.move_toward(c, 2.0), half, -1.0, STREET, cols)
	elif not lane:
		_add(at, c, half, half, STREET, cols)
	elif float(sq["r"]) * float(sq.get("paving", 0.5)) > HUB:
		_add(at, c, half, half * 0.85, STREET, cols)
		_add(at, at + away * TONGUE, half * 0.7, half * 0.5, STREET, cols)


func _add(a: Vector2, b: Vector2, earth: float, stone: float, kind: int, cols: Array) -> void:
	var i := _shapes.size()
	_shapes.append({"a": a, "b": b, "earth": earth, "stone": stone, "kind": kind, "cols": cols})
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(maxf(earth, stone) + NEAR)
	for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for z in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			var k := Vector2i(x, z)
			if not _grid.has(k):
				_grid[k] = PackedInt32Array()
			_grid[k] += PackedInt32Array([i])


# --- How far from a road ------------------------------------------------------------------------------------------

## Metres from p to the nearest bare earth or stones (negative on them); a big number when none is near.
func earth_dist(p: Vector2) -> float:
	return _dist(p, "earth", 7.0)


## Metres from p to the nearest stones.
func stone_dist(p: Vector2) -> float:
	return _dist(p, "stone", 6.0)


## As the shader measures it (`earth_field`, `stone_field`), rounded mouths and all.
func _dist(p: Vector2, what: String, mouth: float) -> float:
	var circle := 1000.0
	var road := 1000.0
	for i: int in _grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), PackedInt32Array()):
		var s := _shapes[i]
		var w: float = s[what]
		if w <= 0.0:
			continue
		var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])) - w
		if s["kind"] == CIRCLE:
			circle = minf(circle, d)
		else:
			road = minf(road, d)
	var h := maxf(mouth - absf(circle - road), 0.0) / mouth
	return minf(circle, road) - h * h * mouth * 0.25


# --- The floor ----------------------------------------------------------------------------------------------------

func _rings(sq: Dictionary) -> int:
	return ceili((float(sq["r"]) + VERGE + PAD) / 2.0)


## Works the land's height out ahead for a square's floor, a ring to a step, so that building it doesn't cost a frame 20 ms.
func square_steps(sq: Dictionary) -> Array[Callable]:
	var steps: Array[Callable] = []
	var r := float(sq["r"]) + VERGE + PAD
	var rings := _rings(sq)
	for j in rings + 1:
		steps.append(func() -> void:
			for i in SPOKES:
				_host._terrain.drawn((sq["c"] as Vector2) + Vector2.from_angle(TAU * i / SPOKES) * r * j / rings))
	return steps


## A square's floor: rings of quads round its middle.
func square(sq: Dictionary) -> MeshInstance3D:
	var c: Vector2 = sq["c"]
	var level := float(sq["y"])
	var r := float(sq["r"]) + VERGE + PAD
	var rings := _rings(sq)
	var pts := PackedVector3Array()
	for j in rings + 1:
		for i in SPOKES + 1:
			var p := c + Vector2.from_angle(TAU * i / SPOKES) * r * j / rings
			pts.append(Vector3(p.x, _height(p, level if p.distance_to(c) <= float(sq["r"]) else -INF), p.y))
	return _patch(pts, SPOKES + 1, Rect2(c, Vector2.ZERO).grow(r))


## A stretch of road's floor. `along` holds its middle line, [point, direction, level] each; `ends` metres are added at both ends
## so it runs in under whatever it meets. `level` INF leaves that stretch to the land (a flight of stairs lies on top).
func street(along: Array[Array], climbs := false, ends := 1.5) -> MeshInstance3D:
	var rows: Array[PackedVector3Array] = []
	for at in _run_on(along, ends):
		rows.append(_row(at, climbs))
	return _joined(rows)


## The same floor worked out a row to a step and handed to `lay` at the end: in one go a long street cost a frame 15 to 35 ms
## as Pip walked up to it (THE-314).
func street_steps(along: Array[Array], climbs: bool, lay: Callable) -> Array[Callable]:
	var steps: Array[Callable] = []
	var rows: Array[PackedVector3Array] = []
	for at in _run_on(along, 1.5):
		steps.append(func() -> void: rows.append(_row(at, climbs)))
	steps.append(func() -> void: lay.call(_joined(rows)))
	return steps


## `along` with `ends` metres more at each end.
func _run_on(along: Array[Array], ends: float) -> Array[Array]:
	var first := along[0]
	var last := along[along.size() - 1]
	var line: Array[Array] = [[(first[0] as Vector2) - (first[1] as Vector2) * ends, first[1], first[2]]]
	line.append_array(along)
	line.append([(last[0] as Vector2) + (last[1] as Vector2) * ends, last[1], last[2]])
	return line


## One row of a street's floor, from side to side.
func _row(at: Array, climbs: bool) -> PackedVector3Array:
	var half: float = _host.street_half - 0.5
	var across := [-half - VERGE - PAD * 0.6, -half - VERGE, -half, -half * 0.5, 0.0, half * 0.5, half, half + VERGE, half + VERGE + PAD * 0.6]
	var pts := PackedVector3Array()
	for s: float in across:
		var p: Vector2 = at[0] - (at[1] as Vector2).orthogonal() * s
		pts.append(Vector3(p.x, _height(p, float(at[2]) if absf(s) <= half else -INF, climbs), p.y))
	return pts


func _joined(rows: Array[PackedVector3Array]) -> MeshInstance3D:
	var pts := PackedVector3Array()
	var box := Rect2(rows[0][0].x, rows[0][0].z, 0.0, 0.0)
	for row in rows:
		pts.append_array(row)
		for p in row:
			box = box.expand(Vector2(p.x, p.z))
	return _patch(pts, rows[0].size(), box)


## The floor of a slope the builder makes itself (the stair climb): a grid over `box` at the heights `at` gives, grass and all.
func slope(box: Rect2, at: Callable) -> MeshInstance3D:
	var nx := ceili(box.size.x / 2.0)
	var nz := ceili(box.size.y / 2.0)
	var pts := PackedVector3Array()
	for j in nz + 1:
		for i in nx + 1:
			var p := box.position + box.size * Vector2(float(i) / nx, float(j) / nz)
			pts.append(Vector3(p.x, float(at.call(p)) + LIFT, p.y))
	var mi := _patch(pts, nx + 1, box)
	(mi.material_override as ShaderMaterial).set_shader_parameter(&"whole", true)
	return mi


## Where the floor lies at p: at the road's own level, or on the land where that is higher (or the road has none there).
## `climbs`: the drawn land is let down under a climbing street, so there the true height counts.
func _height(p: Vector2, level: float, climbs := false) -> float:
	if climbs and absf(level) != INF:
		return maxf(level, _host._terrain.height(p)) + LIFT
	var land: float = _host._terrain.drawn(p) - Terrain.BASE
	if level == INF:
		return land + LIFT
	if level > -INF:
		return maxf(level, land) + LIFT
	return maxf(land, _host._raised_y(p)) + LIFT


func _patch(pts: PackedVector3Array, wide: int, box: Rect2) -> MeshInstance3D:
	var idx := PackedInt32Array()
	var norms := PackedVector3Array()
	norms.resize(pts.size())
	norms.fill(Vector3.UP)
	for j in pts.size() / wide - 1:
		for i in wide - 1:
			var a := j * wide + i
			for t: Array in [[a, a + 1, a + wide], [a + 1, a + wide + 1, a + wide]]:
				# clockwise seen from above, whichever way the rows run
				var u := pts[t[1]] - pts[t[0]]
				var v := pts[t[2]] - pts[t[0]]
				if u.x * v.z - u.z * v.x > 0.0:
					idx.append_array(PackedInt32Array(t))
				else:
					idx.append_array(PackedInt32Array([t[0], t[2], t[1]]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _paint(box)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("noshift", true)
	return mi


## The shader with every shape near `box`, nearest first if there are too many.
func _paint(box: Rect2) -> ShaderMaterial:
	var seen := {}
	for x in range(floori(box.position.x / CELL), floori(box.end.x / CELL) + 1):
		for z in range(floori(box.position.y / CELL), floori(box.end.y / CELL) + 1):
			for i: int in _grid.get(Vector2i(x, z), PackedInt32Array()):
				seen[i] = true
	var picked := seen.keys()
	most_seen = maxi(most_seen, picked.size())
	if picked.size() > MOST:
		var mid := box.get_center()
		picked.sort_custom(func(i: int, j: int) -> bool: return _shape_dist(i, mid) < _shape_dist(j, mid))
		picked.resize(MOST)
	var at := PackedVector4Array()
	var size := PackedVector4Array()
	var cols: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
	for i: int in picked:
		var s := _shapes[i]
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		at.append(Vector4(a.x, a.y, b.x, b.y))
		size.append(Vector4(s["earth"], s["stone"], s["kind"], 0.0))
		for k in 4:
			cols[k].append(s["cols"][k])
	at.resize(MOST)
	size.resize(MOST)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	_host._turfed(m)
	m.set_meta(&"box", box)   # so GrassStir only tells the ground near Pip
	m.set_shader_parameter(&"road_n", picked.size())
	m.set_shader_parameter(&"road_at", at)
	m.set_shader_parameter(&"road_size", size)
	var names: Array[StringName] = [&"earth_a", &"earth_b", &"stone_a", &"stone_b"]
	for k in 4:
		cols[k].resize(MOST)
		m.set_shader_parameter(names[k], cols[k])
	m.set_shader_parameter(&"grass_a", _host.GRASS_A)
	m.set_shader_parameter(&"grass_b", _host.GRASS_B)
	return m


func _shape_dist(i: int, p: Vector2) -> float:
	var s := _shapes[i]
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])) - float(s["earth"])
