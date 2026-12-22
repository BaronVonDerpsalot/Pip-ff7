class_name Bandstand
extends RefCounted
## The two bandstands of Bandstand Green, drawn over the map board's plain shapes (a block, four poles and, on the big one,
## a roof): a boarded stage with a painted skirt and steps, turned posts, a rail on three sides and a striped canopy. The
## festival, the visitors and the ending all look at the small one, so its floor, posts and front stay exactly where the
## board put them (Cinema3D.STAGE). Bumping into it is still the board shapes' business.
## Local +z is the front. Every piece of one colour is one mesh, so a whole stand costs about ten draw calls.

const NEAR := 8.0
## Where the board's shapes stand (district metres) -> how that stand is dressed. `eave` is how high its canopy starts.
const STANDS: Array[Dictionary] = [
	{"at": Vector2(258.54, -12.0), "eave": 3.35, "rise": 1.5, "over": 0.45, "post": 0.2, "cloth": Color("ee7aa0")},
	{"at": Vector2(308.1, -46.33), "eave": 5.45, "rise": 2.6, "over": 0.7, "post": 0.34, "cloth": Color("5aa68a")},
]
const CREAM := Color("f6ecd6")
const GOLD := Color("e6b64c")
const BOARDS := Color("c79460")
const BOARDS_DARK := Color("b27f4e")
const STRIPES := 6       ## of each colour on a side of the canopy


## The stand a board shape at `p` belongs to, or {} for a shape that is something else.
static func of(p: Vector2) -> Dictionary:
	for s in STANDS:
		if p.distance_to(s["at"]) < NEAR:
			return s
	return {}


## Draws the stand in place of the board's block. `size` is the block's (width, depth, height).
static func build(host: Node, stand: Dictionary, size: Vector3, base: Vector3, yaw: float) -> void:
	var cloth: Color = stand["cloth"]
	var parts := {}   # Color -> SurfaceTool
	_stage(parts, size, cloth)
	_posts(parts, stand, size)
	_rail(parts, stand, size)
	var tent := {}   # apart from the solids, whose pieces come with an index list
	_canopy(tent, parts, stand, size, cloth)
	for group: Dictionary in [parts, tent]:
		for col: Color in group:
			var st: SurfaceTool = group[col]
			if group == tent:
				st.index()
			var mi: MeshInstance3D = host.call("_shape", st.commit(), host.call("_mat", 0, col), base, yaw)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static func _tool(parts: Dictionary, col: Color) -> SurfaceTool:
	if not parts.has(col):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[col] = st
	return parts[col]


static func _box(parts: Dictionary, col: Color, size: Vector3, middle: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	_tool(parts, col).append_from(m, 0, Transform3D(Basis(), middle))


static func _round(parts: Dictionary, col: Color, bottom: float, top: float, height: float, foot: Vector3) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = 10
	m.rings = 1
	_tool(parts, col).append_from(m, 0, Transform3D(Basis(), foot + Vector3(0, height / 2.0, 0)))


static func _ball(parts: Dictionary, col: Color, r: float, middle: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 10
	m.rings = 6
	_tool(parts, col).append_from(m, 0, Transform3D(Basis(), middle))


## Boards on top, a skirt of painted slats round the side, a gold lip and two steps at the front.
static func _stage(parts: Dictionary, size: Vector3, cloth: Color) -> void:
	var h := size.z
	var half := Vector2(size.x, size.y) / 2.0
	var boards := roundi(size.x / 0.5)
	var each := size.x / boards
	for i in boards:
		_box(parts, BOARDS if i % 2 == 0 else BOARDS_DARK, Vector3(each - 0.02, 0.1, size.y), Vector3(-half.x + each * (i + 0.5), h - 0.05, 0))
	_box(parts, GOLD, Vector3(size.x + 0.08, 0.07, size.y + 0.08), Vector3(0, h - 0.14, 0))
	_box(parts, BOARDS_DARK, Vector3(size.x - 0.24, h - 0.12, size.y - 0.24), Vector3(0, (h - 0.12) / 2.0, 0))
	_box(parts, BOARDS_DARK, Vector3(size.x + 0.04, 0.12, size.y + 0.04), Vector3(0, 0.06, 0))
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var wide := size.x if side % 2 == 0 else size.y
		var out := half.y if side % 2 == 0 else half.x
		var slats := roundi(wide / 0.42)
		for i in slats:
			var m := BoxMesh.new()
			m.size = Vector3(wide / slats - 0.03, h - 0.3, 0.06)
			var at := turn * Vector3(-wide / 2.0 + wide / slats * (i + 0.5), 0.12 + (h - 0.3) / 2.0, out - 0.08)
			_tool(parts, CREAM if i % 2 == 0 else cloth).append_from(m, 0, Transform3D(turn, at))
	for i in 2:
		var up := h * (2 - i) / 3.0
		_box(parts, BOARDS if i == 0 else BOARDS_DARK, Vector3(1.7 + i * 0.3, up, 0.26), Vector3(0, up / 2.0, half.y + 0.13 + i * 0.26))


static func _corners(size: Vector3) -> Array[Vector3]:
	var x := size.x * 0.4
	var z := size.y * 0.4
	return [Vector3(-x, 0, z), Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z)]


static func _posts(parts: Dictionary, stand: Dictionary, size: Vector3) -> void:
	var r := float(stand["post"]) / 2.0
	var top := float(stand["eave"])
	for c in _corners(size):
		var foot := c + Vector3(0, size.z, 0)
		_box(parts, CREAM, Vector3(r * 3.6, r * 3.0, r * 3.6), foot + Vector3(0, r * 1.5, 0))
		_round(parts, CREAM, r, r * 0.8, top - size.z, foot)
		_ball(parts, GOLD, r * 1.5, foot + Vector3(0, (top - size.z) * 0.42, 0))
		_round(parts, GOLD, r * 0.9, r * 2.0, r * 2.2, Vector3(c.x, top - r * 2.2, c.z))


## Down both sides and along the back: the front is for the band.
static func _rail(parts: Dictionary, stand: Dictionary, size: Vector3) -> void:
	var c := _corners(size)
	var r := float(stand["post"]) / 2.0
	var high := 0.32 * float(stand["eave"]) - 0.28
	for i in 3:
		var a := c[i]
		var b := c[i + 1]
		var along := (b - a).normalized()
		var turn := Basis(Vector3.UP, atan2(along.x, along.z))
		for y: float in [0.16, high]:
			var bar := BoxMesh.new()
			bar.size = Vector3(r * 1.1, r * 0.9, a.distance_to(b))
			_tool(parts, CREAM).append_from(bar, 0, Transform3D(turn, (a + b) / 2.0 + Vector3(0, size.z + y, 0)))
		var n := roundi(a.distance_to(b) / 0.4)
		for k in range(1, n):
			_round(parts, CREAM, r * 0.34, r * 0.34, high - 0.16, a.lerp(b, float(k) / n) + Vector3(0, size.z + 0.16, 0))


## A four-sided tent with a slight sag, striped from the point down, scallops hanging at the edge, and a gold ball on top.
static func _canopy(tent: Dictionary, parts: Dictionary, stand: Dictionary, size: Vector3, cloth: Color) -> void:
	var y := float(stand["eave"])
	var rise := float(stand["rise"])
	var hx := size.x * 0.4 + float(stand["over"])
	var hz := size.y * 0.4 + float(stand["over"])
	var drop := rise * 0.24
	var n := STRIPES * 2 - 1
	var corners: Array[Vector3] = [Vector3(-hx, y, hz), Vector3(hx, y, hz), Vector3(hx, y, -hz), Vector3(-hx, y, -hz)]
	var tip := Vector3(0, y + rise, 0)
	for side in 4:
		var a := corners[side]
		var b := corners[(side + 1) % 4]
		var out := ((a + b) / 2.0 - Vector3(0, y, 0)).normalized()
		for i in n:
			var st := _tool(tent, cloth if i % 2 == 0 else CREAM)
			var e0 := a.lerp(b, float(i) / n)
			var e1 := a.lerp(b, float(i + 1) / n)
			var m0 := e0.lerp(tip, 0.5) - Vector3(0, rise * 0.1, 0)
			var m1 := e1.lerp(tip, 0.5) - Vector3(0, rise * 0.1, 0)
			_sheet(st, [e0, e1, m1, m0], out)
			_sheet(st, [m0, m1, tip], out)
			var mid := (e0 + e1) / 2.0 - Vector3(0, drop, 0)
			_sheet(st, [e0, e0 - Vector3(0, drop * 0.7, 0), mid, e1 - Vector3(0, drop * 0.7, 0), e1], out)
	_ball(parts, GOLD, rise * 0.11, tip + Vector3(0, rise * 0.06, 0))
	_round(parts, GOLD, rise * 0.035, 0.0, rise * 0.3, tip + Vector3(0, rise * 0.12, 0))


## A flat piece of cloth (a fan of points going round), with a face each way: the band look up at the underside.
static func _sheet(st: SurfaceTool, pts: Array, out: Vector3) -> void:
	var normal := ((pts[1] - pts[0]) as Vector3).cross(pts[2] - pts[0]).normalized()
	if normal.dot(out + Vector3(0, 0.5, 0)) < 0.0:
		normal = -normal
	for way: float in [1.0, -1.0]:
		for i in range(1, pts.size() - 1):
			var tri: Array[Vector3] = [pts[0], pts[i], pts[i + 1]]
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(normal) * way > 0.0:
				tri = [tri[0], tri[2], tri[1]]   # Godot's front faces go round clockwise
			for v in tri:
				st.set_normal(normal * way)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v + normal * way * 0.012)
