class_name TownRock
extends RefCounted
## A cliff on a town's map (a shape on the "cliff" layer, docs/recipes/town-land.md): a block of rock that stands on the ground, with turf on top
## and, if the map gives it one, a cave right through. The ground under it stays as it was, and is what the cave's floor is laid on, because the
## ground has one height at each spot. TownGround asks it where Pip may stand; grey_town.gd builds its meshes.

const LEAN := 3.8            ## metres its foot stands out from its top edge
const SHEER := 2.0           ## and beside a waterfall
const OUT := 4.4             ## nothing walks or grows this near the top edge from outside
const LIP := 0.6             ## and on top he is kept this far from it
const STEP := 2.3            ## metres between the face's columns
const DOOR := Vector2(2.1, 4.3)   ## how high the face's first two rows are over its foot: a cave's mouth is as tall as the second
const COLOURS: Array[Color] = [Color("8d8272"), Color("a29682"), Color("7b7164"), Color("b0a48e"), Color("958a79")]
const TURF := Color("77824c")
const SOIL := Color("6d5f49")
const DARK := Color("5b5560")

var name := ""
var tall := 0.0              ## the height its top stands at
var sits := false            ## `tall` is over the ground it stands on, not over the middle tide
var line: PackedVector2Array ## its top edge as drawn
var cave := {}               ## {line, w, tall, at, floor}
var brook := {}              ## {line, w, to}: what runs over the top and down
var ground: TownGround:      ## the ground it stands on, held loosely: each has the other
	get:
		return _town.get_ref() as TownGround
var _town: WeakRef
var climbs: Array[Dictionary] = []   ## the ways that come up over its edge
var _in := PackedFloat32Array()      ## metres inside the top edge; negative outside
var _jars_at: Array[Vector3] = []
var _waves := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func _init(town: TownGround, d: Dictionary) -> void:
	_town = weakref(town)
	name = d["name"]
	tall = d["h"]
	sits = d.get("rock", false)
	line = town._points(d["line"])
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	_in = town._blank()
	town._stamp(_in, line, 0.0, 12.0)
	_waves.frequency = 0.05
	_waves.seed = 377
	if d.has("brook"):
		brook = {"line": town._points(d["brook"]["line"]), "w": float(d["brook"]["w"]), "to": Vector2(d["brook"]["to"][0], d["brook"]["to"][1])}
	if d.has("cave"):
		cave = {"line": town._points(d["cave"]["line"]), "w": float(d["cave"]["w"]), "tall": float(d["cave"]["tall"])}


## Once the ground's heights are known: how the cave's floor runs.
func lay() -> void:
	if cave.is_empty():
		return
	var l: PackedVector2Array = cave["line"]
	var rows := PackedVector2Array([l[0]])
	for i in range(1, l.size()):   # a spot every metre and a bit
		var n := maxi(1, roundi(l[i].distance_to(l[i - 1]) / 1.2))
		for k in range(1, n + 1):
			rows.append(l[i - 1].lerp(l[i], float(k) / n))
	var y := PackedFloat32Array()
	for i in rows.size():
		var side := (rows[mini(i + 1, rows.size() - 1)] - rows[maxi(i - 1, 0)]).normalized().orthogonal() * float(cave["w"]) * 0.6
		var top := -INF
		for k in 7:
			top = maxf(top, ground.height(rows[i] + side * (k / 3.0 - 1.0)))
		y.append(top + 0.08)
	cave["line"] = rows
	cave["floor"] = y


## Metres inside its top edge at p.
func inside(p: Vector2) -> float:
	return ground._read(_in, p)


func top(p: Vector2) -> float:
	return tall + 0.8 * _waves.get_noise_2dv(p)


## Metres from the cave's walls at p, negative in the rock, and how high its floor is there.
func hollow(p: Vector2) -> Vector2:
	if cave.is_empty():
		return Vector2(-INF, 0.0)
	var l: PackedVector2Array = cave["line"]
	var best := INF
	var y := 0.0
	for i in l.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])
		if p.distance_squared_to(q) < best:
			best = p.distance_squared_to(q)
			y = lerpf(cave["floor"][i], cave["floor"][i + 1], l[i].distance_to(q) / maxf(0.01, l[i].distance_to(l[i + 1])))
	return Vector2(float(cave["w"]) * 0.5 - sqrt(best), y)


## In the way of whoever comes out of the cave?
func by_mouth(p: Vector2) -> bool:
	return not cave.is_empty() and (p.distance_to(cave["line"][0]) < 8.5 or p.distance_to(cave["line"][-1]) < 8.5)


## Is p in the way of a walker whose feet are at `from`? INF: on top.
func bars(p: Vector2, from: float) -> bool:
	var d := inside(p)
	if d < -OUT:
		return false
	if from > tall - 1.8:
		return d < LIP
	return hollow(p).x < TownWalker.WIDE + 0.25


## Bare rock, or the brook on top: nothing takes root.
func bare(p: Vector2) -> bool:
	var d := inside(p)
	return d > -OUT and d < 0.25 or (d > 0.0 and _off_brook(p) < float(brook.get("w", 0.0)) * 0.5 + 0.2)


func _off_brook(p: Vector2) -> float:
	if brook.is_empty():
		return INF
	var best := INF
	var l: PackedVector2Array = brook["line"]
	for i in l.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
	return best


# --- Its shape ----------------------------------------------------------------------------------------------------------------------

## {face, turf, cave, brook, fall, wall: ArrayMesh or null}. Face and cave wear their corners' colours; alpha 0 is turf hanging over the lip.
func meshes() -> Dictionary:
	_jars_at.assign(jars().map(func(j: Dictionary) -> Vector3: return Vector3(j["at"].x, float(j["y"]) + 0.8, j["at"].y)))
	_rng.seed = hash(name)
	var cols := _columns()
	var rows := _rows(cols)
	var out := {"face": _face(cols, rows), "turf": _turf(cols), "cave": null, "brook": null, "fall": null, "wall": _wall(cols)}
	if not cave.is_empty():
		out["cave"] = _cave(cols, rows)
	if not brook.is_empty():
		out["brook"] = _brook()
		out["fall"] = _fall()
	return out


## The edge, a column every couple of metres: {p, out, door}. A cave's mouth is exactly two columns wide, `door` 0, 1 and 2 across it.
func _columns() -> Array[Dictionary]:
	var n := line.size()
	var at := PackedFloat32Array([0.0])
	for i in n:
		at.append(at[i] + line[i].distance_to(line[(i + 1) % n]))
	var long := at[n]
	var spot := func(s: float) -> Dictionary:
		s = fposmod(s, long)
		var i := clampi(at.bsearch(s) - 1, 0, n - 1)
		var a := line[i]
		var b := line[(i + 1) % n]
		var before := line[(i - 1 + n) % n]
		var after := line[(i + 2) % n]
		var t := inverse_lerp(at[i], at[i + 1], s)
		var dir := (b - before).normalized().lerp((after - a).normalized(), t).normalized()
		return {"p": a.lerp(b, t), "s": s, "out": Vector2(dir.y, -dir.x)}
	var doors: Array[float] = []
	if not cave.is_empty():
		for end: int in [0, -1]:
			var q: Vector2 = cave["line"][end]
			var best := [INF, 0.0]
			for k in int(long * 4.0):
				var here: Dictionary = spot.call(k * 0.25)
				var d := ((here["p"] as Vector2) + (here["out"] as Vector2) * LEAN * 0.7).distance_to(q)
				if d < float(best[0]):
					best = [d, k * 0.25]
			doors.append(best[1])
	var out: Array[Dictionary] = []
	for k in roundi(long / STEP):
		var s := k * long / roundf(long / STEP)
		if doors.any(func(d: float) -> bool: return absf(wrapf(s - d, -long * 0.5, long * 0.5)) < float(cave["w"]) * 0.5 + STEP * 0.45):
			continue
		var c: Dictionary = spot.call(s)
		c["door"] = -1
		out.append(c)
	for m in doors.size():
		for k in 3:
			var c: Dictionary = spot.call(doors[m] + (k - 1.0) * float(cave["w"]) * 0.5)
			c["door"] = k
			c["mouth"] = m
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["s"] < b["s"])
	if not out.is_empty() and _winds_in(out):
		for c in out:
			c["out"] = -(c["out"] as Vector2)
	return out


func _winds_in(cols: Array[Dictionary]) -> bool:
	var c := cols[cols.size() / 3]
	return Geometry2D.is_point_in_polygon((c["p"] as Vector2) + (c["out"] as Vector2) * 0.5, line)


## Each column from its foot to the turf: the first two rows at a cave mouth's height, then ledges, then a lip.
func _rows(cols: Array[Dictionary]) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for c in cols:
		var p: Vector2 = c["p"]
		var o: Vector2 = c["out"]
		var lean := LEAN
		if not brook.is_empty():
			lean = lerpf(SHEER, LEAN, smoothstep(6.0, 13.0, p.distance_to(brook["line"][-1])))
		lean *= 1.0 if c["door"] >= 0 else _rng.randf_range(0.8, 1.15)
		var foot: float = ground.height(p + o * lean)
		var head := top(p)
		var made := PackedVector3Array()
		var ys: Array[float] = [foot - 1.6, foot + DOOR.x, foot + DOOR.y]
		var steps := 4
		for k in range(1, steps + 1):
			ys.append(lerpf(foot + DOOR.y, head - 0.45, float(k) / steps))
		for k in ys.size():
			var up := clampf(inverse_lerp(foot, head, ys[k]), 0.0, 1.0)
			var off := lean * pow(1.0 - up, 0.85) + 0.3
			var y := ys[k]
			if c["door"] < 0 or k > 2:
				if k < ys.size() - 1:
					off += _rng.randf_range(-0.55, 0.55) + 0.35 * sin(ys[k] * 1.9 + p.x * 0.05)
				if k > 0 and k < ys.size() - 1:
					y += _rng.randf_range(-0.45, 0.45)
			made.append(Vector3(p.x + o.x * off, y, p.y + o.y * off))
		made.append(Vector3(p.x, head, p.y))
		out.append(made)
	return out


func _face(cols: Array[Dictionary], rows: Array[PackedVector3Array]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cols.size():
		var j := (i + 1) % cols.size()
		var gap: bool = cols[i]["door"] >= 0 and cols[i]["door"] < 2 and cols[j]["door"] == int(cols[i]["door"]) + 1
		for k in rows[i].size() - 1:
			if gap and k < 2:
				continue
			var q: Array[Vector3] = [rows[i][k], rows[j][k], rows[j][k + 1], rows[i][k + 1]]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i + k) % 2 == 0 else [[0, 1, 3], [1, 2, 3]]):
				var c := TURF if k == rows[i].size() - 2 else COLOURS[_rng.randi() % COLOURS.size()].lerp(SOIL, 0.35 if k == rows[i].size() - 3 else 0.0)
				c.a = 0.0 if k == rows[i].size() - 2 else 1.0
				_tri(st, q[t[0]], q[t[1]], q[t[2]], c)
	return _finished(st)


## `indoors`: 0 out in the open; in the cave, 1 and up to 1 more for how brightly its jars light it.
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color, indoors := 0.0) -> void:
	st.set_smooth_group(-1)
	for q: Vector3 in [a, b, c]:
		st.set_color(colour)
		st.set_uv(Vector2(indoors + (_glow(q) if indoors > 0.0 else 0.0), 0.0))
		st.add_vertex(q)


func _finished(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


## The top: its edge and a rough grid inside it.
func _turf(cols: Array[Dictionary]) -> ArrayMesh:
	var spots := PackedVector2Array()
	for c in cols:
		spots.append(c["p"])
	var edge := spots.duplicate()
	var box: Rect2 = ground._box(line, 0.0)
	for z in range(int(box.position.y), int(box.end.y), 4):
		for x in range(int(box.position.x), int(box.end.x), 4):
			if inside(Vector2(x, z)) > 1.6:
				spots.append(Vector2(x, z))
	var idx := Geometry2D.triangulate_delaunay(spots)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, idx.size(), 3):
		var a := spots[idx[i]]
		var b := spots[idx[i + 1]]
		var c := spots[idx[i + 2]]
		if not Geometry2D.is_point_in_polygon((a + b + c) / 3.0, edge):
			continue
		if (b - a).cross(c - a) < 0.0:   # facing up
			var t := b
			b = c
			c = t
		for q: Vector2 in [a, b, c]:
			st.set_smooth_group(0)
			st.set_color(TURF)
			st.set_uv(Vector2(-4.0, 0.0))
			st.add_vertex(Vector3(q.x, top(q), q.y))
	return _finished(st)


## An invisible fence just inside the edge, with a gap where a way comes up.
func _wall(cols: Array[Dictionary]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in cols.size():
		var a := (cols[i]["p"] as Vector2) - (cols[i]["out"] as Vector2) * LIP
		var j := (i + 1) % cols.size()
		var b := (cols[j]["p"] as Vector2) - (cols[j]["out"] as Vector2) * LIP
		var bits := 4
		for k in bits:
			var p := a.lerp(b, float(k) / bits)
			var q := a.lerp(b, (k + 1.0) / bits)
			if climbs.any(func(w: Dictionary) -> bool: return ground.deck(w, (p + q) * 0.5, -0.1) > -INF):
				continue
			var lo := tall - 1.5
			var hi := tall + 3.0
			_tri(st, Vector3(p.x, lo, p.y), Vector3(q.x, lo, q.y), Vector3(q.x, hi, q.y), DARK)
			_tri(st, Vector3(p.x, lo, p.y), Vector3(q.x, hi, q.y), Vector3(p.x, hi, p.y), DARK)
	return _finished(st)


# --- The cave ------------------------------------------------------------------------------------------------------------------------

## Walls and roof from the hole in the face at one end to the hole at the other, and a floor. Brighter near its jars, dark between.
func _cave(cols: Array[Dictionary], rows: Array[PackedVector3Array]) -> ArrayMesh:
	const ARCH: Array[Vector2] = [Vector2(-1.0, -0.12), Vector2(-1.1, 0.42), Vector2(-0.72, 0.86), Vector2(0.0, 1.0), Vector2(0.72, 0.86), Vector2(1.1, 0.42), Vector2(1.0, -0.12)]
	var l: PackedVector2Array = cave["line"]
	var y: PackedFloat32Array = cave["floor"]
	var half := float(cave["w"]) * 0.5
	var rings: Array[PackedVector3Array] = [_mouth(cols, rows, 0, l[1] - l[0])]
	for i in range(2, l.size() - 2, 2):
		if l[i].distance_to(l[0]) < 3.6 or l[i].distance_to(l[-1]) < 3.6:
			continue
		var side := _side(l, i)
		var ring := PackedVector3Array()
		for a in ARCH:
			var rough := _rng.randf_range(-0.05, 0.12) if a.y > 0.0 else 0.0
			var p := l[i] + side * a.x * (half + 0.25) * (1.0 + rough)
			ring.append(Vector3(p.x, y[i] + a.y * float(cave["tall"]) * (1.0 + rough), p.y))
		rings.append(ring)
	rings.append(_mouth(cols, rows, 1, l[-1] - l[-2]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings.size() - 1:
		for k in ARCH.size() - 1:
			var a := rings[r][k]
			var b := rings[r][k + 1]
			var c := rings[r + 1][k + 1]
			var d := rings[r + 1][k]
			for t: Array in ([[a, b, c], [a, c, d]] if (r + k) % 2 == 0 else [[a, b, d], [b, c, d]]):
				_tri(st, t[0], t[1], t[2], _lit(((t[0] as Vector3) + (t[1] as Vector3) + (t[2] as Vector3)) / 3.0, COLOURS[_rng.randi() % COLOURS.size()].lerp(DARK, 0.45)), 1.0)
	for i in l.size() - 1:
		for k in 4:
			var q: Array[Vector3] = []
			for e: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var p: Vector2 = l[e[0]] + _side(l, e[0]) * (float(e[1]) * 0.5 - 1.0) * (half + 0.3)
				q.append(Vector3(p.x, y[e[0]], p.y))
			_tri(st, q[0], q[1], q[2], _lit(q[1], SOIL.lerp(COLOURS[_rng.randi() % 5], 0.3)), 1.0)
			_tri(st, q[0], q[2], q[3], _lit(q[3], SOIL.lerp(COLOURS[_rng.randi() % 5], 0.3)), 1.0)
	return _finished(st)


func _side(l: PackedVector2Array, i: int) -> Vector2:
	var dir := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]).normalized()
	return Vector2(-dir.y, dir.x)


## The hole in the face as a ring of seven, from the left foot of whoever walks along `dir`, over the top, to the right.
func _mouth(cols: Array[Dictionary], rows: Array[PackedVector3Array], which: int, dir: Vector2) -> PackedVector3Array:
	var own: Array[PackedVector3Array] = []
	for i in cols.size():
		if cols[i]["door"] >= 0 and cols[i]["mouth"] == which:
			own.append(rows[i])
	var side := Vector2(-dir.y, dir.x)
	if Vector2(own[2][0].x - own[0][0].x, own[2][0].z - own[0][0].z).dot(side) < 0.0:
		own.reverse()
	return PackedVector3Array([own[0][0], own[0][1], own[0][2], own[1][2], own[2][2], own[2][1], own[2][0]])


## Where the jars stand, a pair of paces from one wall and then the other: {at, y}.
func jars() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cave.is_empty():
		return out
	var l: PackedVector2Array = cave["line"]
	var run := 0.0
	var next := 9.0
	for i in range(1, l.size()):
		run += l[i].distance_to(l[i - 1])
		if run > next and l[i].distance_to(l[-1]) > 5.0:
			next += 13.0
			out.append({"at": l[i] + _side(l, i) * (float(cave["w"]) * 0.5 - 0.35) * (1.0 if out.size() % 2 == 0 else -1.0), "y": cave["floor"][i]})
	return out


## How brightly the jars light p, 0 to 1.
func _glow(p: Vector3) -> float:
	var best := 0.0
	for j: Vector3 in _jars_at:
		best = maxf(best, 1.0 - smoothstep(0.6, 7.5, p.distance_to(j)))
	return best


## Daylight comes a little way in at either end.
func _lit(p: Vector3, c: Color) -> Color:
	var l: PackedVector2Array = cave["line"]
	var day := 1.0 - smoothstep(2.0, 11.0, minf(Vector2(p.x, p.z).distance_to(l[0]), Vector2(p.x, p.z).distance_to(l[-1])))
	return c.darkened(0.35).lerp(c, day)


# --- What runs over it ----------------------------------------------------------------------------------------------------------------

## A shallow brook on the turf. UV: across it, and metres along.
func _brook() -> ArrayMesh:
	var l: PackedVector2Array = brook["line"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	var run := 0.0
	for i in l.size():
		run += l[i].distance_to(l[i - 1]) if i > 0 else 0.0
		var side := _side(l, i) * float(brook["w"]) * 0.5
		rows.append([l[i] - side, l[i] + side, run])
	for i in rows.size() - 1:
		var n := maxi(1, ceili((rows[i + 1][2] - rows[i][2]) / 1.0))
		for k in n:   # short pieces, so it lies on the turf
			var a := float(k) / n
			var b := (k + 1.0) / n
			var c: Array[Array] = []
			for e: Array in [[0, a], [1, a], [1, b], [0, b]]:
				var p: Vector2 = (rows[i][e[0]] as Vector2).lerp(rows[i + 1][e[0]], e[1])
				c.append([Vector3(p.x, top(p) + 0.14, p.y), Vector2(e[0], lerpf(rows[i][2], rows[i + 1][2], e[1]))])
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(c[t][1])
				st.add_vertex(c[t][0])
	return st.commit()


## The fall: it leaps from the brook's end and comes down in the pool at `to`. UV: across it, and metres it has come.
func _fall() -> ArrayMesh:
	var l: PackedVector2Array = brook["line"]
	var from := l[-1]
	var to: Vector2 = brook["to"]
	var dir := (to - from).normalized()
	var side := Vector2(-dir.y, dir.x)
	var head := top(from) + 0.14
	var foot: float = ground.still_at(to)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const DOWN := 12
	const OVER := 6
	var spot := func(k: int, x: int) -> Array:
		var t := float(k) / DOWN
		var u := float(x) / OVER
		var wide := float(brook["w"]) * lerpf(0.5, 0.85, t)
		var p := from.lerp(to, sqrt(t) if t < 1.0 else 1.0) + side * (u * 2.0 - 1.0) * wide + dir * sin(u * PI) * 0.5 * t
		return [Vector3(p.x, lerpf(head, foot - 0.1, t), p.y), Vector2(u, t * (head - foot))]
	for k in DOWN:
		for x in OVER:
			var c := [spot.call(k, x), spot.call(k, x + 1), spot.call(k + 1, x + 1), spot.call(k + 1, x)]
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(dir.x, 0, dir.y))
				st.set_uv(c[t][1])
				st.add_vertex(c[t][0])
	return st.commit()
