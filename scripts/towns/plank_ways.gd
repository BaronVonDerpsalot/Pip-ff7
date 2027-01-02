class_name PlankWays
extends RefCounted
## Real boards for a Tidesend town (THE-354): bridges and floating walks laid board by board, squares decked over, and quays walled with
## upright planks. Drawn only: what Pip walks on is still the plain strip under them (TownGround). They wear the plank kit's own picture.

const EACH := Vector2(0.34, 0.52)    ## how wide a board is
const GAP := 0.03
const THICK := 0.09
const LONG := Vector2(2.2, 3.8)      ## how long a board of a square is
const QUAY := 0.46                   ## how wide an upright one is
const METRES := 4.0                  ## how much board one strip of the picture covers
const TALL := 2048.0

var ground: TownGround
var rows: Dictionary
## Places where a rail is left out so he can step off: (x, z, how far round).
var gaps := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _patches := FastNoiseLite.new()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _tide := PackedVector2Array()
var _idx := PackedInt32Array()


func _init(town: TownGround, picture_rows: Dictionary) -> void:
	ground = town
	rows = picture_rows
	_rng.seed = 354
	_patches.frequency = 0.06
	_patches.seed = 3


## A path laid with boards across it, from `from` to `to` metres along. One that floats also gets how far each corner is from its
## place at low and at high tide, in UV2 (see `floating_paint`).
func boards(w: Dictionary, from := 0.0, to := INF) -> ArrayMesh:
	var at: PackedFloat32Array = w["at"]
	var floats: bool = w.has("ys")
	var s := from
	while s < minf(to, at[-1]) - 0.2:
		var wide := _rng.randf_range(EACH.x, EACH.y)
		if _rng.randf() > 0.015:                                          # here and there one is gone
			_board(w, s + GAP * 0.5, minf(s + wide, minf(to, at[-1])) - GAP * 0.5, floats)
		s += wide
	return _done(floats)


func _board(w: Dictionary, a: float, b: float, floats: bool) -> void:
	var half := float(w["w"]) * 0.5
	var ends := [half + _rng.randf_range(-0.08, 0.16), half + _rng.randf_range(-0.08, 0.16)]
	var bump := _rng.randf_range(-0.012, 0.012)
	var tops := PackedVector3Array()
	var tides := PackedVector2Array()
	var turn := _rng.randf_range(-0.015, 0.015)
	for k: Array in [[a, -1.0], [a, 1.0], [b, 1.0], [b, -1.0]]:
		var here := _along(w, k[0])
		var p := (here["p"] as Vector2) + (here["side"] as Vector2) * float(k[1]) * float(ends[0 if k[1] < 0.0 else 1]) + (here["dir"] as Vector2) * turn * float(k[1]) * half
		var y := float(here["y"])
		var land := ground.height(p)
		tops.append(Vector3(p.x, maxf(y, land) + TownGround.LIFT + 0.012 + bump, p.y))
		tides.append(Vector2(maxf(here["low"], land) - maxf(y, land), maxf(here["high"], land) - maxf(y, land)) if floats else Vector2.ZERO)
	var strip := _wood(Vector2(tops[0].x, tops[0].z))
	var u := _rng.randf_range(0.0, maxf(0.01, 0.98 - half * 2.0 / METRES))
	var u1 := minf(u + half * 2.0 / METRES, 0.99)
	_quad([tops[0], tops[1], tops[2], tops[3]], Vector3.UP, _rect(strip, u, u1), tides)
	var down := Vector3.DOWN * THICK
	var dark := _rect(strip + "_sh", u, u1)
	for e: Array in [[0, 1], [1, 2], [2, 3], [3, 0]]:
		var p := tops[e[0]]
		var q := tops[e[1]]
		var out := (p + q) * 0.5 - (tops[0] + tops[2]) * 0.5
		_quad([p, q, q + down, p + down], Vector3(out.x, 0, out.z).normalized(), dark if e[0] % 2 == 0 else _rect(strip, 0.4, 0.42), PackedVector2Array([tides[e[0]], tides[e[1]], tides[e[1]], tides[e[0]]]))
	if float(w["up"]) > 0.0:
		_quad([tops[0] + down, tops[1] + down, tops[2] + down, tops[3] + down], Vector3.DOWN, dark, tides)


## Where a way is `s` metres along it.
func _along(w: Dictionary, s: float) -> Dictionary:
	var at: PackedFloat32Array = w["at"]
	var line: PackedVector2Array = w["line"]
	var i := clampi(at.bsearch(s), 1, at.size() - 1)
	var t := clampf(inverse_lerp(at[i - 1], at[i], s), 0.0, 1.0)
	var d0 := (line[i] - line[maxi(i - 2, 0)]).normalized()
	var d1 := (line[mini(i + 1, line.size() - 1)] - line[i - 1]).normalized()
	var dir := d0.lerp(d1, t).normalized()
	var y := func(from: PackedFloat32Array) -> float: return lerpf(from[i - 1], from[i], t)
	return {"p": line[i - 1].lerp(line[i], t), "dir": dir, "side": Vector2(-dir.y, dir.x), "y": y.call(w["y"] if not w.has("ys") else w["ys"][1]),
			"low": y.call(w["ys"][0]) if w.has("ys") else 0.0, "high": y.call(w["ys"][2]) if w.has("ys") else 0.0}


## A square decked with boards that run `along` (radians), cut to its shape with ragged ends, and a wall of upright planks wherever its
## edge stands over water or a drop.
func deck(s: Dictionary, along: float) -> ArrayMesh:
	var line := PackedVector2Array()
	for q: Vector2 in s["line"]:
		line.append(q.rotated(-along))
	var box := Rect2(line[0], Vector2.ZERO)
	for q in line:
		box = box.expand(q)
	var y := TownGround.LAND + float(s.get("h", 0.0)) + TownGround.LIFT + 0.08
	var z := box.position.y
	while z < box.end.y - 0.1:
		var wide := _rng.randf_range(EACH.x, EACH.y) * 1.15
		var cuts := PackedFloat32Array()
		var mid := z + wide * 0.5
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			if (a.y > mid) != (b.y > mid):
				cuts.append(a.x + (b.x - a.x) * (mid - a.y) / (b.y - a.y))
		cuts.sort()
		for c in range(0, cuts.size() - 1, 2):
			var x := cuts[c] - _rng.randf_range(0.0, 0.25)
			var end := cuts[c + 1] + _rng.randf_range(0.0, 0.25)
			while x < end - 0.3:
				var to := minf(x + _rng.randf_range(LONG.x, LONG.y), end)
				if end - to < 0.7:
					to = end
				var lift := y + 0.012 + _rng.randf_range(-0.01, 0.01)
				var p: Array[Vector3] = []
				for q: Vector2 in [Vector2(x, z + GAP * 0.5), Vector2(to - GAP, z + GAP * 0.5), Vector2(to - GAP, z + wide - GAP * 0.5), Vector2(x, z + wide - GAP * 0.5)]:
					var g := q.rotated(along)
					p.append(Vector3(g.x, lift, g.y))
				var u := _rng.randf_range(0.0, 0.03)
				_quad(p, Vector3.UP, _rect(_wood(Vector2(p[0].x, p[0].z)), u, u + (to - x) / METRES))
				x = to
		z += wide
	_wall(s["line"], y)
	return _done(false)


func _wall(line: PackedVector2Array, y: float) -> void:
	var mid := Vector2.ZERO
	for q in line:
		mid += q / line.size()
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var out := (b - a).orthogonal().normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		var n := maxi(1, roundi(a.distance_to(b) / QUAY))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var q := a.lerp(b, (k + 1.0) / n)
			var foot := minf(ground.height(p + out * 0.4), ground.height(q + out * 0.4)) - 0.3
			var o := Vector3(out.x, 0, out.y)
			var far := o * _rng.randf_range(0.02, 0.10)
			var top := y + (_rng.randf_range(0.02, 0.10) if foot < 0.3 else -0.02)
			var gap := Vector3((q - p).x, 0, (q - p).y) * 0.04
			_quad([Vector3(p.x, foot, p.y) + far + gap, Vector3(p.x, top, p.y) + far + gap, Vector3(q.x, top, q.y) + far - gap, Vector3(q.x, foot, q.y) + far - gap], o, _rect("grey2_up" if _rng.randf() < 0.4 else "grey_up", 0.0, clampf((top - foot) / 5.0, 0.2, 0.8)))
			_quad([Vector3(p.x, top, p.y) + far, Vector3(q.x, top, q.y) + far, Vector3(q.x, top, q.y) - o * 0.12, Vector3(p.x, top, p.y) - o * 0.12], Vector3.UP, _rect("tan", 0.2, 0.3))


## What a raised path or a bridge has along its sides besides boards: posts and two rails, and legs down to the ground.
func rails(w: Dictionary, every := 2.4, legs := true) -> ArrayMesh:
	var at: PackedFloat32Array = w["at"]
	var half := float(w["w"]) * 0.5
	var bare := TownGround.END + half + 0.6
	for side: float in [-1.0, 1.0]:
		var was: Array[Vector3] = []
		var s := bare
		while s <= at[-1] - bare + 0.01:
			var here := _along(w, s)
			var p := (here["p"] as Vector2) + (here["side"] as Vector2) * side * half
			if _gap(p) or (ground.graded and _open_side(w, p, (here["side"] as Vector2) * side, float(here["y"]))):   # drawn where it is felt
				was = []
				s += every
				continue
			var foot := Vector3(p.x, float(here["y"]), p.y)
			var out := Vector3(here["side"].x, 0, here["side"].y) * side
			var tip := foot + Vector3.UP * (TownGround.RAIL + 0.1 + _rng.randf_range(0.0, 0.08)) + out * _rng.randf_range(-0.03, 0.06)
			beam(foot - Vector3.UP * 0.3, tip, 0.13, 0.11, out, "brown")
			var hold: Array[Vector3] = [tip - Vector3.UP * 0.10, tip - Vector3.UP * 0.42]
			for i in was.size():
				beam(was[i], hold[i] + Vector3.UP * _rng.randf_range(-0.03, 0.03), 0.14 if i == 0 else 0.11, 0.05, out, "tan" if i == 0 else "grey")
			was = hold
			s += every
	if legs:
		for q: Vector2 in w.get("posts", PackedVector2Array()):
			beam(Vector3(q.x, ground.height(q) - 0.5, q.y), Vector3(q.x, ground.deck(w, q, -0.1), q.y), 0.3, 0.3, Vector3.BACK, "grey2")
	return _done(false)


func _gap(p: Vector2) -> bool:
	for g in gaps:
		if p.distance_to(Vector2(g.x, g.y)) < g.z:
			return true
	return false


## Does the edge of `w` at p stand open, onto a square, another way or firm ground?
func _open_side(w: Dictionary, p: Vector2, out: Vector2, y: float) -> bool:
	if _gap(p) or ground.space_at(p) >= 0 or (ground.graded and float(w["up"]) <= 0.0 and ground.firm(p + out * 0.6)):
		return true
	return ground.ways.any(func(o: Dictionary) -> bool: return o["id"] != w["id"] and o["kind"] != "ferry" and ground.deck(o, p, -0.1) > -INF and absf(ground.deck(o, p, -0.1) - y) < 1.0)


## What makes the rails of `w` solid: a wall along each side, left open wherever another way or a square meets it.
func rail_walls(w: Dictionary) -> PackedVector3Array:
	var faces := PackedVector3Array()
	var at: PackedFloat32Array = w["at"]
	var half := float(w["w"]) * 0.5
	var bare := TownGround.END + half + 0.6
	for side: float in [-1.0, 1.0]:
		var was := Vector3.INF
		var s := bare
		while s <= at[-1] - bare + 0.01:
			var here := _along(w, s)
			var p := (here["p"] as Vector2) + (here["side"] as Vector2) * side * half
			var foot := Vector3(p.x, float(here["y"]), p.y)
			if _open_side(w, p, (here["side"] as Vector2) * side, foot.y):
				was = Vector3.INF
			else:
				if was != Vector3.INF:
					var low := Vector3.DOWN * 0.1
					var up := Vector3.UP * (TownGround.RAIL + 0.6)
					faces.append_array([was + low, foot + low, foot + up, was + low, foot + up, was + up])
				was = foot
			s += 0.5
	return faces


## One plank from a to b: `wide` across, `thick` deep, its broad side towards `face`.
func beam(a: Vector3, b: Vector3, wide: float, thick: float, face: Vector3, strip: String) -> void:
	var d := (b - a).normalized()
	var n := (face - d * face.dot(d)).normalized()
	var s := d.cross(n) * wide * 0.5
	var o := n * thick * 0.5
	var u := _rng.randf_range(0.0, 0.3)
	var u1 := minf(u + a.distance_to(b) / METRES, 0.99)
	for e: Array in [[s, o, n], [-s, -o, -n], [o, -s, -s.normalized()], [-o, s, s.normalized()]]:
		var x: Vector3 = e[0]
		var y: Vector3 = e[1]
		_quad([a - x + y, a + x + y, b + x + y, b - x + y], e[2], [Vector2(u, 0), Vector2(u, 1), Vector2(u1, 1), Vector2(u1, 0)].map(func(q: Vector2) -> Vector2: return _at(strip, q.x, q.y)))
	_quad([b - s - o, b + s - o, b + s + o, b - s + o], d, _rect(strip, 0.5, 0.52))


## Anything added with `beam`, as one mesh.
func built() -> ArrayMesh:
	return _done(false)


## The kit's paint for boards that ride the tide. Kept off the houses' own: a shader that moves corners draws both faces into the shadow.
static func floating_paint(paint: ShaderMaterial) -> ShaderMaterial:
	var m := paint.duplicate() as ShaderMaterial
	m.shader = Shader.new()
	m.shader.code = paint.shader.code.replace("void vertex() {", "uniform vec2 tide = vec2(0.0);   // how much of the low and of the high tide\nvoid vertex() {\n\tVERTEX.y += dot(UV2, tide);")
	m.set_shader_parameter("tide_mark", -99.0)
	return m


# --- Faces -------------------------------------------------------------------------------------------------------------------------

## Weathered grey for the most part, browner in patches, so a big deck isn't one flat colour.
func _wood(p: Vector2) -> String:
	var t := _patches.get_noise_2dv(p) + _rng.randf_range(-0.28, 0.28)
	return "brown" if t > 0.34 else ("tan" if t > 0.10 else ("grey" if t > -0.24 else "grey2"))


func _at(strip: String, u: float, v: float) -> Vector2:
	var r: Array = rows[strip]
	return Vector2(clampf(u, 0.002, 0.998), (float(r[0]) + 1.0 + v * (float(r[1]) - 2.0)) / TALL)


## A strip's corners for a quad whose first edge runs along it.
func _rect(strip: String, u0: float, u1: float) -> Array:
	return [_at(strip, u0, 0.0), _at(strip, u1, 0.0), _at(strip, u1, 1.0), _at(strip, u0, 1.0)]


func _quad(p: Array, n: Vector3, uv: Array, tides := PackedVector2Array()) -> void:
	var at := _v.size()
	for i in 4:
		_v.append(p[i])
		_n.append(n)
		_uv.append(uv[i])
		_tide.append(tides[i] if not tides.is_empty() else Vector2.ZERO)
	# Godot's front is the side a face runs clockwise on
	var clockwise: bool = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(n) < 0.0
	for k: int in ([0, 1, 2, 0, 2, 3] if clockwise else [0, 2, 1, 0, 3, 2]):
		_idx.append(at + k)


func _done(floats: bool) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not _v.is_empty():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v
		a[Mesh.ARRAY_NORMAL] = _n
		a[Mesh.ARRAY_TEX_UV] = _uv
		if floats:
			a[Mesh.ARRAY_TEX_UV2] = _tide
		a[Mesh.ARRAY_INDEX] = _idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_v = PackedVector3Array()
	_n = PackedVector3Array()
	_uv = PackedVector2Array()
	_tide = PackedVector2Array()
	_idx = PackedInt32Array()
	return m
