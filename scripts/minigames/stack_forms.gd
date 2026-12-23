class_name StackForms
## The mushrooms of mushroom stacking (THE-16), made in code in the village's paint and ink (KitForms). Each of the seven
## shapes is a real mushroom with its own colour and its own marks, so they can be told apart without the colour. One cell
## is one unit. A cell with nothing of its own piece under it stands on a pale foot, whichever way up the piece is.

const CAPS: Array[Color] = [
	Color(0.74, 0.5, 0.29), Color(0.99, 0.88, 0.58), Color(0.9, 0.2, 0.17), Color(0.33, 0.7, 0.42),
	Color(1.0, 0.58, 0.14), Color(0.28, 0.5, 0.93), Color(0.64, 0.38, 0.86),
]
const FOOT := Color(0.98, 0.93, 0.8)
const LINE := 0.035
const FRONT := 0.43

static var _cells := {}
static var _soft: ArrayMesh
static var _ghosts := {}
static var _dot: GradientTexture2D


## A box with every corner rounded off, 1 across: a sphere pushed out toward a cube.
static func soft_box() -> ArrayMesh:
	if _soft != null:
		return _soft
	const P := 4.5
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 13
	var parts := ball.get_mesh_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var d := points[i].normalized()
		var a := d.abs()
		var r := pow(pow(a.x, P) + pow(a.y, P) + pow(a.z, P), -1.0 / P)
		var p := d * r
		points[i] = p * 0.5
		var q := p.abs()
		normals[i] = Vector3(signf(p.x) * pow(q.x, P - 1.0), signf(p.y) * pow(q.y, P - 1.0), signf(p.z) * pow(q.z, P - 1.0)).normalized()
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_TANGENT] = null
	_soft = ArrayMesh.new()
	_soft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _soft


static func block(on: Node3D, size: Vector3, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	return KitForms.add(on, soft_box(), mat, at, Vector3.ZERO, size)


## One cell of a shape. `footed` when none of its own piece is under it.
static func cell(kind: int, footed: bool) -> ArrayMesh:
	var key := kind * 2 + int(footed)
	if not _cells.has(key):
		var root := Node3D.new()
		var up := 0.12 if footed else 0.0
		var tall := 0.74 if footed else 0.98
		block(root, Vector3(0.98, tall, 0.86), KitForms.paint(CAPS[kind], LINE), Vector3(0.0, up, 0.0))
		if footed:
			block(root, Vector3(0.62, 0.5, 0.6), KitForms.paint(FOOT, LINE), Vector3(0.0, -0.24, 0.0))
		_marks(root, kind, up, tall)
		_cells[key] = KitForms.baked(root)
	return _cells[key]


## The join between two cells of one piece, which hides the ink between them.
static func neck(on: Node3D, kind: int, toward: Vector2i) -> MeshInstance3D:
	var side := toward.x != 0
	return block(on, Vector3(0.5, 0.5, 0.74) if side else Vector3(0.74, 0.5, 0.74), KitForms.paint(CAPS[kind], 0.0),
			Vector3(toward.x, -toward.y, 0.0) * 0.5 + Vector3(0.0, 0.16 if side else 0.0, 0.0))


static func _marks(on: Node3D, kind: int, up: float, tall: float) -> void:
	var k := tall / 0.98
	var spot := func(x: float, y: float, r: float, mat: Material, wide := 1.0, high := 1.0) -> void:
		KitForms.ball(on, r, mat, Vector3(x, up + y * k, FRONT - 0.02), Vector3(wide, high * lerpf(k, 1.0, 0.4), 0.35))
	var cap := CAPS[kind]
	match kind:
		StackBoard.I:   # morel: a honeycomb of pits
			var pit := KitForms.paint(Color(0.4, 0.23, 0.13), 0.0)
			for p: Vector2 in [Vector2(-0.24, 0.24), Vector2(0.04, 0.27), Vector2(0.29, 0.18), Vector2(-0.12, 0.0), Vector2(0.15, -0.02), Vector2(-0.29, -0.2), Vector2(0.0, -0.26), Vector2(0.28, -0.24)]:
				spot.call(p.x, p.y, 0.095, pit, 0.85, 1.15)
		StackBoard.O:   # puffball: a dusting of fine brown grains
			var grain := KitForms.paint(Color(0.8, 0.6, 0.32), 0.0)
			for i in 9:
				var a := i * 2.4
				var r := 0.11 * sqrt(float(i)) + 0.03
				spot.call(cos(a) * r, sin(a) * r, 0.035, grain)
		StackBoard.T:   # toadstool: white warts
			var wart := KitForms.paint(Color(1.0, 0.98, 0.94), 0.0)
			for p: Array in [[-0.17, 0.12, 0.15], [0.23, 0.2, 0.1], [0.14, -0.17, 0.12], [-0.27, -0.24, 0.08]]:
				spot.call(p[0], p[1], p[2], wart)
		StackBoard.S:   # verdigris roundhead: pale flecks round the rim
			var fleck := KitForms.paint(Color(0.86, 0.98, 0.82), 0.0)
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				spot.call(cos(a) * 0.32, sin(a) * 0.32, 0.055, fleck, 1.3, 0.7)
			spot.call(0.0, 0.0, 0.12, KitForms.paint(cap.lightened(0.28), 0.0))
		StackBoard.Z:   # chanterelle: ribs fanning up
			var rib := KitForms.paint(Color(0.82, 0.36, 0.05), 0.0)
			for i in 5:
				var lean := (i - 2) * 0.24
				var bar := KitForms.pill(on, 0.03, 0.62 * k, rib, Vector3((i - 2) * 0.155, up, FRONT - 0.01), Vector3(0.0, 0.0, -lean * 0.6))
				bar.scale.z = 0.6
		StackBoard.J:   # indigo milk cap: rings
			var ring := KitForms.paint(Color(0.66, 0.8, 1.0), 0.0)
			for r: float in [0.13, 0.27]:
				KitForms.ring(on, r, r + 0.055, ring, Vector3(0.0, up, FRONT - 0.01), Vector3(PI / 2.0, 0.0, 0.0)).scale = Vector3(1.0, 0.7, k)
		StackBoard.L:   # amethyst deceiver: gills like a star
			var gill := KitForms.paint(Color(0.9, 0.74, 1.0), 0.0)
			for i in 4:
				var bar := KitForms.pill(on, 0.028, 0.6 * lerpf(k, 1.0, 0.3), gill, Vector3(0.0, up, FRONT - 0.01), Vector3(0.0, 0.0, PI * i / 4.0))
				bar.scale.z = 0.6


## Where a piece would land: its own colour, see-through.
static func ghost_paint(kind: int) -> StandardMaterial3D:
	if not _ghosts.has(kind):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(CAPS[kind].lightened(0.45), 0.42)
		mat.disable_fog = true
		_ghosts[kind] = mat
	return _ghosts[kind]


## A soft round dot, for spores and glows.
static func dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 64
		_dot.height = 64
	return _dot


## A flat glowing picture of a dot that always faces the camera. `glow` adds its light to what is behind it.
static func dot_paint(glow: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if glow else BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_texture = dot()
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.disable_fog = true
	return mat


## Two eyes for one cell: open, or shut in sleep. Children "L" and "R" of the open pair are the pupils.
static func eyes(open: bool) -> Node3D:
	var root := Node3D.new()
	var ink := KitForms.paint(KitForms.INK, 0.0)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.17, 0.12, FRONT + 0.02)
		if open:
			KitForms.ball(root, 0.15, KitForms.paint(Color.WHITE, 0.018), at, Vector3(1.0, 1.15, 0.5))
			var pupil := KitForms.ball(root, 0.075, ink, at + Vector3(0.0, 0.0, 0.07), Vector3(1.0, 1.2, 0.4))
			pupil.name = "L" if side < 0.0 else "R"
		else:
			var lid := KitForms.pill(root, 0.028, 0.22, ink, at + Vector3(0.0, -0.02, 0.02), Vector3(0.0, 0.0, PI / 2.0 + side * 0.22))
			lid.scale.z = 0.8
	return root
