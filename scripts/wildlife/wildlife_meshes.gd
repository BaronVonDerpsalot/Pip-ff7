class_name WildlifeMeshes
extends RefCounted
## The shapes of the small wildlife (THE-316), built once from a few triangles each. They all face -Z, in metres. Vertex
## alpha is how much of the creature's own colour a part takes; UV2 marks the wings (small_wildlife.gdshader).

const INK := Color(0.17, 0.13, 0.13, 0.0)

static var _kept := {}


static func bird() -> ArrayMesh:
	return _once("bird", func(st: SurfaceTool) -> void:
		# z, height of the middle, radius
		_body(st, [[-0.145, 0.105, 0.012], [-0.125, 0.108, 0.042], [-0.085, 0.112, 0.060], [-0.045, 0.085, 0.056], [0.0, 0.045, 0.076],
				[0.06, 0.035, 0.070], [0.115, 0.045, 0.036], [0.14, 0.05, 0.015]], Color(0.92, 0.92, 0.92, 1.0), Color(0.97, 0.92, 0.82, 0.12))
		_body(st, [[-0.19, 0.098, 0.0], [-0.14, 0.103, 0.017]], Color(0.95, 0.66, 0.22, 0.0), Color(0.85, 0.54, 0.18, 0.0))
		for s: float in [-1.0, 1.0]:
			var eye := Vector3(s * 0.05, 0.125, -0.108)
			_tri(st, eye + Vector3(0, 0.013, 0), eye + Vector3(s * 0.004, -0.007, -0.013), eye + Vector3(0, -0.007, 0.013), INK)
			_quad(st, Vector3(s * 0.028, 0.0, 0.0), Vector3(s * 0.038, 0.0, 0.0), Vector3(s * 0.038, -0.085, -0.008), Vector3(s * 0.028, -0.085, -0.008), Color(0.55, 0.36, 0.22, 0.0))
			_wing(st, s, 0.055, 0.075, [[0.0, -0.05, 0.085], [0.12, -0.065, 0.075], [0.27, 0.0, 0.05]], [Color(0.84, 0.84, 0.86, 1.0), Color(0.72, 0.71, 0.74, 1.0)])
		_quad(st, Vector3(-0.02, 0.055, 0.12), Vector3(0.02, 0.055, 0.12), Vector3(0.042, 0.075, 0.25), Vector3(-0.042, 0.075, 0.25), Color(0.74, 0.73, 0.76, 1.0)))


static func butterfly() -> ArrayMesh:
	return _once("butterfly", func(st: SurfaceTool) -> void:
		_body(st, [[-0.06, 0.0, 0.0], [-0.045, 0.0, 0.011], [0.0, 0.0, 0.013], [0.06, 0.0, 0.0]], INK, INK)
		for s: float in [-1.0, 1.0]:
			_petal(st, s, PackedVector2Array([Vector2(0, -0.035), Vector2(0.06, -0.12), Vector2(0.135, -0.145), Vector2(0.165, -0.10), Vector2(0.12, -0.01), Vector2(0.0, 0.015)]))
			_petal(st, s, PackedVector2Array([Vector2(0, 0.0), Vector2(0.10, 0.005), Vector2(0.125, 0.07), Vector2(0.08, 0.13), Vector2(0.03, 0.10), Vector2(0.0, 0.04)])))


static func dragonfly() -> ArrayMesh:
	return _once("dragonfly", func(st: SurfaceTool) -> void:
		_body(st, [[-0.10, 0.0, 0.012], [-0.085, 0.0, 0.026], [-0.06, 0.0, 0.014], [-0.03, 0.0, 0.027], [0.02, 0.0, 0.022], [0.05, 0.0, 0.011],
				[0.24, 0.0, 0.010], [0.26, 0.0, 0.0]], Color(1.0, 1.0, 1.0, 1.0), Color(0.7, 0.7, 0.7, 1.0))
		for s: float in [-1.0, 1.0]:
			var clear := [Color(0.93, 0.98, 1.0, 0.0), Color(0.78, 0.90, 0.96, 0.0)]
			_wing(st, s, 0.012, 0.016, [[0.0, -0.04, -0.022], [0.12, -0.065, -0.026], [0.21, -0.055, -0.04]], clear)
			_wing(st, s, 0.012, 0.016, [[0.0, -0.008, 0.012], [0.11, -0.004, 0.045], [0.19, 0.012, 0.035]], clear))


static func fish() -> ArrayMesh:
	return _once("fish", func(st: SurfaceTool) -> void:
		_body(st, [[-0.20, 0.0, 0.01], [-0.15, 0.0, 0.045], [-0.05, 0.0, 0.07], [0.06, 0.0, 0.05], [0.15, 0.0, 0.016]],
				Color(0.85, 0.85, 0.85, 1.0), Color(0.96, 0.95, 0.88, 0.1), 0.65)
		_tri(st, Vector3(0, 0, 0.13), Vector3(0, 0.075, 0.25), Vector3(0, 0.0, 0.205), Color(0.7, 0.7, 0.7, 1.0))
		_tri(st, Vector3(0, 0, 0.13), Vector3(0, 0.0, 0.205), Vector3(0, -0.075, 0.25), Color(0.7, 0.7, 0.7, 1.0))
		_tri(st, Vector3(0, 0.06, -0.06), Vector3(0, 0.11, 0.03), Vector3(0, 0.05, 0.05), Color(0.7, 0.7, 0.7, 1.0)))


# --- the pieces --------------------------------------------------------------------------------------------------

static func _once(id: String, build: Callable) -> ArrayMesh:
	if not _kept.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_kept[id] = st.commit()
	return _kept[id]


static func _vertex(st: SurfaceTool, at: Vector3, colour: Color, along := 0.0, wing := false) -> void:
	st.set_color(colour)
	st.set_uv2(Vector2(along, 1.0 if wing else 0.0))
	st.add_vertex(at)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	for v: Vector3 in [a, b, c]:
		_vertex(st, v, colour)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	_tri(st, a, b, c, colour)
	_tri(st, a, c, d, colour)


## A round body through `rings` ([z, height, radius]), `back` above and `belly` below.
static func _body(st: SurfaceTool, rings: Array, back: Color, belly: Color, thin := 1.0) -> void:
	const SIDES := 8
	for i in rings.size() - 1:
		for k in SIDES:
			var corners: Array[Vector3] = []
			var tones: Array[Color] = []
			for c: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var ring: Array = rings[c[0]]
				var a := TAU * float(c[1]) / SIDES
				corners.append(Vector3(sin(a) * float(ring[2]) * thin, float(ring[1]) + cos(a) * float(ring[2]), float(ring[0])))
				tones.append(belly.lerp(back, smoothstep(-0.45, 0.35, cos(a))))
			for v: int in [0, 1, 2, 0, 2, 3]:
				_vertex(st, corners[v], tones[v])


## A wing from its hinge out: `cuts` are [how far out, front z, back z].
static func _wing(st: SurfaceTool, side: float, hinge: float, up: float, cuts: Array, tones: Array) -> void:
	for i in cuts.size() - 1:
		var a: Array = cuts[i]
		var b: Array = cuts[i + 1]
		for c: Array in [[a, 1, 0], [b, 1, 0], [b, 2, 1], [a, 1, 0], [b, 2, 1], [a, 2, 1]]:
			var along := side * float(c[0][0])
			_vertex(st, Vector3(side * hinge + along, up, float(c[0][c[1]])), tones[c[2]], along, true)


## One of a butterfly's four: its own colour, with a dark edge.
static func _petal(st: SurfaceTool, side: float, edge: PackedVector2Array) -> void:
	var mid := Vector2.ZERO
	for p in edge:
		mid += p / edge.size()
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		var ia := mid.lerp(a, 0.80)
		var ib := mid.lerp(b, 0.80)
		var bright := Color(1.0, 1.0, 1.0, 1.0)
		for v: Array in [[mid, bright], [ia, bright], [ib, bright], [ia, INK], [a, INK], [b, INK], [ia, INK], [b, INK], [ib, INK]]:
			var p: Vector2 = v[0]
			_vertex(st, Vector3(side * p.x, 0.0, p.y), v[1], side * p.x, true)
