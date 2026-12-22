extends RefCounted
## The gates between districts and the signposts on the streets that cross between them (THE-285), made in code: crooked
## vermilion trunks on mossy stone feet, a jade tiled roof that curls up at the ends, paper lanterns, a crescent moon, and
## a hanging board with the district's name on both faces. Low poly, one mesh with a surface per colour, so a gate is one
## outlined object. Local x runs across the street and +z along it, away from the square it belongs to.

const FONT := preload("res://assets/fonts/almendra/Almendra-Regular.ttf")
const RED := Color("b23a2a")
const RED_DARK := Color("7e2a22")
const JADE := Color("3f8f6c")
const JADE_DARK := Color("2d6a52")
const STONE := Color("a8a294")
const MOSS := Color("6f9440")
const GOLD := Color("e0ac3c")
const BOARD := Color("ecd7a6")
const PAPER := Color("ffca78")

static var _meshes := {}

## colour name -> SurfaceTool while a mesh is being put together
var _st := {}


## A gate over the street. `half` is half the way through it; `ahead` is read on the way out, `back` on the way in.
static func arch(host: Node3D, half: float, ahead: String, back: String) -> Node3D:
	var root := _node(host, "arch%.2f" % half, func(g: RefCounted) -> void: g._build_arch(half))
	_words(root, Vector3(0, 3.42, 0), 0.14, 4.3, ahead, back, 0.0072)
	return root


## A signpost beside the street, the gate's little sister.
static func signpost(host: Node3D, ahead: String) -> Node3D:
	var root := _node(host, "post", func(g: RefCounted) -> void: g._build_post())
	_words(root, Vector3(0, 2.3, 0), 0.12, 3.3, ahead, ahead, 0.0056)
	return root


static func _node(host: Node3D, key: String, build: Callable) -> Node3D:
	if not _meshes.has(key):
		var g: RefCounted = (load("res://scripts/district_gate.gd") as GDScript).new()
		build.call(g)
		var mesh := ArrayMesh.new()
		var names: Array[String] = []
		for n: String in g._st:
			(g._st[n] as SurfaceTool).commit(mesh)
			names.append(n)
		_meshes[key] = [mesh, names]
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[key][0]
	var mats := {
		"red": host._mat(0, RED), "dark": host._mat(0, RED_DARK), "roof": host._mat(4, JADE, JADE_DARK), "stone": host._mat(0, STONE),
		"moss": host._mat(0, MOSS), "gold": host._mat(0, GOLD, Color.WHITE, 1.0, 0.25), "board": host._mat(0, BOARD),
		"paper": host._mat(0, PAPER, Color.WHITE, 1.0, 0.8),
	}
	for i in (_meshes[key][1] as Array).size():
		mi.set_surface_override_material(i, mats[_meshes[key][1][i]])
	host._add_hull(mi, 0.035)
	return mi


static func _words(root: Node3D, at: Vector3, off: float, width: float, ahead: String, back: String, px: float) -> void:
	for side: float in [-1.0, 1.0]:   # -z is the face you see on the way out
		var l := Label3D.new()
		l.text = ahead if side < 0.0 else back
		l.font = FONT
		l.font_size = 96
		var wide := FONT.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * px
		l.pixel_size = px * minf(1.0, width / maxf(wide, 0.01))
		l.modulate = Color("4a2412")
		l.outline_size = 0
		l.shaded = false
		l.double_sided = false
		l.position = at + Vector3(0, 0, off * side)
		l.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		l.visibility_range_end = 70.0
		root.add_child(l)


# --- The two shapes ---------------------------------------------------------------------------------------------

func _build_arch(half: float) -> void:
	for s: float in [-1.0, 1.0]:
		_ball("stone", Vector3(s * (half + 0.05), 0.2, 0), Vector3(1.0, 0.75, 0.95), 9, 5)
		_ball("moss", Vector3(s * (half + 0.05), 0.72, 0), Vector3(0.68, 0.26, 0.66), 8, 3)
		_tube("red", [Vector3(s * (half + 0.05), 0.5, 0), Vector3(s * (half + 0.28), 1.7, 0.1), Vector3(s * (half + 0.05), 3.2, -0.08),
				Vector3(s * (half - 0.22), 4.5, 0.05), Vector3(s * (half - 0.05), 5.7, 0)], [0.46, 0.36, 0.31, 0.3, 0.36], 8)
		# a branch the trunk never lost, reaching in under the beam
		_tube("red", [Vector3(s * (half + 0.0), 3.3, 0), Vector3(s * (half - 0.8), 4.1, 0.1), Vector3(s * (half - 1.5), 4.75, 0)], [0.2, 0.15, 0.1], 6)
		_ball("gold", Vector3(s * (half + 0.18), 2.35, 0), Vector3(0.42, 0.12, 0.42), 8, 3)
		# lanterns from the beam's ends
		_lantern(Vector3(s * (half + 1.35), 5.15, 0), 0.42)
		_lantern(Vector3(s * (half - 1.75), 4.35, 0), 0.26)
		for k in 3:   # ivy on the shoulders
			_ball("moss", Vector3(s * (half - 0.2 - 0.45 * k), 5.35 + 0.12 * (k % 2), 0.32 - 0.3 * (k % 2)), Vector3(0.42, 0.3, 0.36), 7, 4)
	_beam("dark", half + 0.5, 4.75, 0.1, 0.16, 0.2)
	_beam("red", half + 1.7, 5.6, 0.75, 0.22, 0.32)
	_roof(half + 2.2, 5.85, 1.0, 1.25, 0.95)
	_moon(Vector3(0, 7.55, 0), 0.62)
	_board(Vector3(0, 3.42, 0), 4.9, 1.15, 0.1)
	for s: float in [-1.0, 1.0]:
		_tube("gold", [Vector3(s * 1.9, 3.95, 0), Vector3(s * 1.95, 4.75, 0)], [0.05, 0.05], 5)


func _build_post() -> void:
	for s: float in [-1.0, 1.0]:
		_ball("stone", Vector3(s * 1.95, 0.08, 0), Vector3(0.4, 0.3, 0.4), 7, 4)
		_tube("red", [Vector3(s * 1.95, 0.1, 0), Vector3(s * 2.07, 1.1, 0.05), Vector3(s * 1.93, 2.2, -0.03), Vector3(s * 1.98, 3.15, 0)], [0.19, 0.15, 0.13, 0.15], 6)
	_beam("dark", 2.3, 3.05, 0.2, 0.09, 0.12)
	_roof(2.65, 3.15, 0.4, 0.55, 0.42)
	_board(Vector3(0, 2.3, 0), 3.7, 0.9, 0.08)
	_lantern(Vector3(2.45, 2.95, 0), 0.2)
	_ball("moss", Vector3(-1.95, 0.32, 0.1), Vector3(0.3, 0.2, 0.3), 7, 3)


# --- Pieces -----------------------------------------------------------------------------------------------------

## One flat triangle, turned to face `out` whichever way round it was given.
func _tri(name_: String, a: Vector3, b: Vector3, c: Vector3, out: Vector3, uvs := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	var n := (c - a).cross(b - a)   # Godot's front is clockwise
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	var pts := [a, b, c]
	var uv: Array = uvs
	if n.dot(out) < 0.0:
		n = -n
		pts = [a, c, b]
		uv = [uvs[0], uvs[2], uvs[1]]
	if not _st.has(name_):
		var fresh := SurfaceTool.new()
		fresh.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[name_] = fresh
	var st: SurfaceTool = _st[name_]
	for i in 3:
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(pts[i])


func _quad(name_: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, uvs := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	_tri(name_, a, b, c, out, [uvs[0], uvs[1], uvs[2]])
	_tri(name_, a, c, d, out, [uvs[0], uvs[2], uvs[3]])


## A round limb through `pts`, `radii` thick at each.
func _tube(name_: String, pts: Array, radii: Array, sides: int) -> void:
	var rings: Array = []
	for i in pts.size():
		var along: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := along.cross(Vector3.BACK).normalized()
		var v := along.cross(u)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append((pts[i] as Vector3) + (u * cos(a) + v * sin(a)) * float(radii[i]))
		rings.append(ring)
	for i in rings.size() - 1:
		var mid: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Vector3 = rings[i][k]
			var c: Vector3 = rings[i + 1][k2]
			_quad(name_, a, rings[i][k2], c, rings[i + 1][k], (a + c) * 0.5 - mid)
	for e: int in [0, rings.size() - 1]:
		var out: Vector3 = (pts[e] as Vector3) - (pts[1 if e == 0 else e - 1] as Vector3)
		for k in sides:
			_tri(name_, pts[e], rings[e][k], rings[e][(k + 1) % sides], out)


func _ball(name_: String, c: Vector3, r: Vector3, sides: int, bands: int) -> void:
	for j in bands:
		var t0 := PI * j / bands
		var t1 := PI * (j + 1) / bands
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var p := func(t: float, a: float) -> Vector3: return Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a)) * r
			var q: Array = [p.call(t0, a0), p.call(t0, a1), p.call(t1, a1), p.call(t1, a0)]
			_quad(name_, c + q[0], c + q[1], c + q[2], c + q[3], q[0] + q[2])


## The upward curl of every beam and roof: flat in the middle, `lift` higher at the ends.
static func _curl(x: float, half: float, lift: float) -> float:
	return lift * pow(absf(x) / half, 2.6)


func _beam(name_: String, half: float, y: float, lift: float, hy: float, hz: float) -> void:
	const N := 10
	for i in N:
		var x0 := lerpf(-half, half, float(i) / N)
		var x1 := lerpf(-half, half, float(i + 1) / N)
		var y0 := y + _curl(x0, half, lift)
		var y1 := y + _curl(x1, half, lift)
		for s: float in [-1.0, 1.0]:
			_quad(name_, Vector3(x0, y0 - hy, s * hz), Vector3(x1, y1 - hy, s * hz), Vector3(x1, y1 + hy, s * hz), Vector3(x0, y0 + hy, s * hz), Vector3(0, 0, s))
			_quad(name_, Vector3(x0, y0 + s * hy, -hz), Vector3(x1, y1 + s * hy, -hz), Vector3(x1, y1 + s * hy, hz), Vector3(x0, y0 + s * hy, hz), Vector3(0, s, 0))
	for s: float in [-1.0, 1.0]:
		var ye := y + lift
		_quad(name_, Vector3(s * half, ye - hy, -hz), Vector3(s * half, ye - hy, hz), Vector3(s * half, ye + hy, hz), Vector3(s * half, ye + hy, -hz), Vector3(s, 0, 0))


## A tiled roof along the beam: two slopes that sag a little on the way down, a gold ridge and curled tips.
func _roof(half: float, y: float, lift: float, deep: float, high: float) -> void:
	const N := 12
	var rows := [[0.0, high], [deep * 0.5, high * 0.42], [deep, 0.0]]   # z out from the ridge, height
	for i in N:
		var x0 := lerpf(-half, half, float(i) / N)
		var x1 := lerpf(-half, half, float(i + 1) / N)
		var y0 := y + _curl(x0, half, lift)
		var y1 := y + _curl(x1, half, lift)
		for s: float in [-1.0, 1.0]:
			for r in 2:
				var a := Vector3(x0, y0 + float(rows[r][1]), s * float(rows[r][0]))
				var b := Vector3(x1, y1 + float(rows[r][1]), s * float(rows[r][0]))
				var c := Vector3(x1, y1 + float(rows[r + 1][1]), s * float(rows[r + 1][0]))
				var d := Vector3(x0, y0 + float(rows[r + 1][1]), s * float(rows[r + 1][0]))
				var v0 := 2.0 - r * 1.0
				_quad("roof", a, b, c, d, Vector3(0, 1, s * 0.6), [Vector2(x0, v0), Vector2(x1, v0), Vector2(x1, v0 - 1.0), Vector2(x0, v0 - 1.0)])
			# the eave's edge
			var e := deep * s
			_quad("dark", Vector3(x0, y0, e), Vector3(x1, y1, e), Vector3(x1, y1 - 0.12, e), Vector3(x0, y0 - 0.12, e), Vector3(0, 0, s))
		_quad("dark", Vector3(x0, y0 - 0.12, -deep), Vector3(x1, y1 - 0.12, -deep), Vector3(x1, y1 - 0.12, deep), Vector3(x0, y0 - 0.12, deep), Vector3.DOWN)
	var ridge: Array = []
	for i in N + 1:
		var x := lerpf(-half, half, float(i) / N)
		ridge.append(Vector3(x, y + high + _curl(x, half, lift), 0))
	var thick: Array = []
	thick.resize(ridge.size())
	thick.fill(0.11 * (0.6 + deep * 0.4))
	_tube("gold", ridge, thick, 5)
	for s: float in [-1.0, 1.0]:
		var end := Vector3(s * half, y + lift, 0)
		for z: float in [-1.0, 1.0]:
			_tri("red", end + Vector3(0, high, 0), end + Vector3(0, high * 0.42, deep * 0.5 * z), end + Vector3(0, 0, 0), Vector3(s, 0, 0))
			_tri("red", end + Vector3(0, high * 0.42, deep * 0.5 * z), end + Vector3(0, 0, deep * z), end, Vector3(s, 0, 0))
		_ball("gold", end + Vector3(s * 0.05, high + 0.16 * deep, 0), Vector3.ONE * 0.2 * (0.5 + deep * 0.5), 7, 5)


func _lantern(top: Vector3, r: float) -> void:
	_tube("dark", [top, top + Vector3(0, -r * 0.9, 0)], [0.03, 0.03], 4)
	var c := top + Vector3(0, -r * 2.0, 0)
	_ball("paper", c, Vector3(r, r * 1.1, r), 9, 6)
	_tube("gold", [c + Vector3(0, r * 0.9, 0), c + Vector3(0, r * 1.2, 0)], [r * 0.5, r * 0.4], 7)
	_tube("gold", [c + Vector3(0, -r * 1.2, 0), c + Vector3(0, -r * 0.9, 0)], [r * 0.35, r * 0.5], 7)
	_tube("red", [c + Vector3(0, -r * 1.2, 0), c + Vector3(0, -r * 2.1, 0)], [r * 0.08, r * 0.2], 5)


## A crescent, horns up, on the middle of the ridge.
func _moon(c: Vector3, r: float) -> void:
	const N := 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in N + 1:
		var a := lerpf(-PI * 1.12, PI * 0.12, float(i) / N)
		outer.append(Vector2(cos(a), sin(a)) * r)
		var t := sin(PI * float(i) / N)
		inner.append(Vector2(cos(a), sin(a)) * r * (1.0 - 0.52 * t))
	for i in N:
		for z: float in [-0.09, 0.09]:
			_quad("gold", c + _v(outer[i], z), c + _v(outer[i + 1], z), c + _v(inner[i + 1], z), c + _v(inner[i], z), Vector3(0, 0, z))
		_quad("gold", c + _v(outer[i], -0.09), c + _v(outer[i + 1], -0.09), c + _v(outer[i + 1], 0.09), c + _v(outer[i], 0.09), _v(outer[i], 0))
		_quad("gold", c + _v(inner[i], -0.09), c + _v(inner[i + 1], -0.09), c + _v(inner[i + 1], 0.09), c + _v(inner[i], 0.09), _v(-outer[i], 0))


static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## The name board: a plank with scooped corners in a dark frame.
func _board(c: Vector3, w: float, h: float, hz: float) -> void:
	_plate("dark", c, w, h, hz * 0.7)
	_plate("board", c, w - 0.24, h - 0.24, hz)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_ball("gold", c + Vector3(sx * (w * 0.5 - 0.3), 0, z * hz), Vector3(0.07, 0.07, 0.05), 6, 3)


func _plate(name_: String, c: Vector3, w: float, h: float, hz: float) -> void:
	var pts := PackedVector2Array()
	var cut := minf(h * 0.28, 0.3)
	for corner in 4:
		var s := Vector2(1 if corner in [0, 3] else -1, 1 if corner < 2 else -1)
		var mid := Vector2(w * 0.5 * s.x, h * 0.5 * s.y)
		var arc: Array = [mid - Vector2(0, cut * s.y), mid - Vector2(cut * 0.7 * s.x, cut * 0.7 * s.y), mid - Vector2(cut * s.x, 0)]
		if corner % 2 == 1:
			arc.reverse()
		for p: Vector2 in arc:
			pts.append(p)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		for z: float in [-hz, hz]:
			_tri(name_, c + Vector3(0, 0, z), c + _v(a, z), c + _v(b, z), Vector3(0, 0, z))
		_quad(name_, c + _v(a, -hz), c + _v(b, -hz), c + _v(b, hz), c + _v(a, hz), _v((a + b) * 0.5, 0))


## A low wall of rounded kerb stones round a pool of radius `r`, one mesh.
static func kerb(r: float, wide: float, high: float) -> ArrayMesh:
	var g: RefCounted = (load("res://scripts/district_gate.gd") as GDScript).new()
	var n := maxi(int(TAU * r / 1.15), 10)
	for i in n:
		var a0 := TAU * (i + 0.03) / n
		var a1 := TAU * (i + 0.97) / n
		var h := high * (1.0 + 0.10 * sin(i * 2.7) + 0.06 * sin(i * 5.1))
		var out := wide * (1.0 + 0.08 * sin(i * 3.9))
		var p := func(a: float, rad: float, y: float) -> Vector3: return Vector3(cos(a) * rad, y, sin(a) * rad)
		var am := (a0 + a1) * 0.5
		var away: Vector3 = p.call(am, 1.0, 0.0)
		var side: Vector3 = Vector3(-sin(am), 0, cos(am))
		var bev := 0.1
		var ro := r + out
		var da := bev / r
		# walls up to the bevel, then a smaller top
		_wall(g, p, a0, a1, r, ro, 0.0, h - bev, away, side)
		var lo: Array = [p.call(a0, r, h - bev), p.call(a1, r, h - bev), p.call(a1, ro, h - bev), p.call(a0, ro, h - bev)]
		var hi: Array = [p.call(a0 + da, r + bev, h), p.call(a1 - da, r + bev, h), p.call(a1 - da, ro - bev, h), p.call(a0 + da, ro - bev, h)]
		g._quad("stone", hi[0], hi[1], hi[2], hi[3], Vector3.UP)
		for k in 4:
			var k2 := (k + 1) % 4
			g._quad("stone", lo[k], lo[k2], hi[k2], hi[k], Vector3.UP)
	return (g._st["stone"] as SurfaceTool).commit()


static func _wall(g: RefCounted, p: Callable, a0: float, a1: float, r: float, ro: float, y0: float, y1: float, away: Vector3, side: Vector3) -> void:
	g._quad("stone", p.call(a0, r, y0), p.call(a1, r, y0), p.call(a1, r, y1), p.call(a0, r, y1), -away)
	g._quad("stone", p.call(a0, ro, y0), p.call(a1, ro, y0), p.call(a1, ro, y1), p.call(a0, ro, y1), away)
	g._quad("stone", p.call(a0, r, y0), p.call(a0, ro, y0), p.call(a0, ro, y1), p.call(a0, r, y1), -side)
	g._quad("stone", p.call(a1, r, y0), p.call(a1, ro, y0), p.call(a1, ro, y1), p.call(a1, r, y1), side)
