class_name KartSet
extends Node3D
## What stands round a circuit (THE-336): striped barriers down both sides, arrows on the bends, a gantry over the line,
## and on the grey-box lap the road and some boxes for a town. Each kind is one MultiMesh, so a whole lap of barriers is
## a few draw calls.

const RED := Color(0.82, 0.22, 0.17)
const CREAM := Color(0.97, 0.93, 0.82)
const BOARD := 1.0            ## metres of barrier to a stripe
const TALL := 0.62

const SHUT := Color(0.16, 0.42, 0.55)

var course: KartCourse
var _shut: MultiMeshInstance3D
var _sign: Node3D
## (x, z) -> height, for the town; unset, the course's own.
var ground := Callable()


func build(p_course: KartCourse, p_ground: Callable) -> void:
	course = p_course
	ground = p_ground
	_barriers()
	_arrows()
	_gantry()
	if not course.town:
		_road()
		_boxes()


func floor_at(at: Vector2, s: float) -> float:
	if course.laid:
		return course.surface(s, (at - course.point(s)).dot(course.right(s)))
	return float(ground.call(at.x, at.y)) if ground.is_valid() else course.height(s)


func _barriers() -> void:
	var shut: Array[Transform3D] = []
	var shut_colours := PackedColorArray()
	for lane: KartCourse in ([course] if course.cut == null else [course, course.cut]):
		var other := lane.cut if lane.main == null else lane.main
		var stands: Array[Transform3D] = []
		var colours := PackedColorArray()
		for side: float in [-1.0, 1.0]:
			var line := PackedVector3Array()
			var last := Vector2(INF, INF)
			for i in lane.points.size():
				var s := i * lane.length / lane.points.size()
				var at := lane.point(s) + lane.right(s) * side * (lane.half_width(s) + 0.08)
				if last.x < INF and at.distance_to(last) < BOARD * 0.92:
					continue   # the inside of a bend is shorter
				line.append(Vector3(at.x, lane.surface(s, side * lane.half_width(s)) if lane.laid else floor_at(at, s), at.y))
				last = at
			for i in (line.size() if lane.main == null else line.size() - 1):
				var a := line[i]
				var b := line[(i + 1) % line.size()]
				var along := b - a
				if along.length() < 0.05:
					continue
				var turn := Basis.looking_at(along.normalized(), Vector3.UP)
				var board := Transform3D(turn.scaled_local(Vector3(1, 1, along.length() + 0.04)), (a + b) * 0.5 + Vector3(0, TALL * 0.5, 0))
				if other != null and other.holds(Vector2(board.origin.x, board.origin.z)):
					if lane.main == null:   # the mouth of the short cut: boarded up only while it is shut
						shut.append(board)
						shut_colours.append(SHUT if i % 2 == 0 else CREAM)
					continue
				stands.append(board)
				colours.append(RED if i % 2 == 0 else CREAM)
		_many(_board(), stands, colours, "Barriers")
	if not shut.is_empty():
		_shut = _many(_board(), shut, shut_colours, "Shut")
		_shut.visible = false


func _board() -> BoxMesh:
	var box := BoxMesh.new()
	box.size = Vector3(0.14, TALL, 1.0)
	return box


## Boards the short cut up, or opens it.
func shut_cut(on: bool) -> void:
	if _shut != null:
		_shut.visible = on
	if _sign != null:
		_sign.visible = not on


## The short cut's floor, wherever it stands clear of the ground, in the town's own paint. A sign says where it starts.
func cut_floor(paint: Material) -> void:
	var lane := course.cut
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := KartCourse.ACROSS
	for i in lane.points.size() - 1:
		for a in n - 1:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var s := (i + k.x) * lane.length / (lane.points.size() - 1)
				var u := lerpf(-1.0, 1.0, float(a + k.y) / (n - 1)) * lane.half_width(s)
				var at := lane.point(s) + lane.right(s) * u
				st.set_uv(Vector2(-4.0, 0.0))   # nowhere near a lane, as tidesend_ground.gdshader counts it
				st.add_vertex(Vector3(at.x, lane.surface(s, u) + 0.05, at.y))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "CutFloor"
	mi.mesh = st.commit()
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_sign = Node3D.new()
	add_child(_sign)
	var s := lane.length * 0.16
	var t := lane.tangent(s)
	var mid := lane.point(s)
	_sign.transform = Transform3D(Basis.looking_at(Vector3(t.x, 0, t.y), Vector3.UP), Vector3(mid.x, lane.surface(s, 0.0), mid.y))
	var w := lane.half_width(s) + 0.3
	for side: float in [-1.0, 1.0]:
		_block(_sign, Vector3(0.18, 3.7, 0.18), Vector3(side * w, 1.7, 0), CREAM)
	_block(_sign, Vector3(w * 2.0, 0.7, 0.1), Vector3(0, 3.3, 0), SHUT)
	_words(_sign, "SHORT CUT", Vector3(0, 3.3, 0.07))


## A chevron board on the outside of anything tight, pointing the way round.
func _arrows() -> void:
	var stands: Array[Transform3D] = []
	var backs: Array[Transform3D] = []
	var s := 0.0
	while s < course.length:
		var next := course.tangent(s + 5.0)
		var turn := next.dot(course.right(s - 5.0))   # + bends right
		if absf(turn) > 0.5:
			var side := -signf(turn)
			var at := course.point(s) + course.right(s) * side * (course.half_width(s) + 0.3)
			var y := floor_at(course.point(s), s)
			# faces the kart coming, and the arrow lies along its right or left
			var t := course.tangent(s - 9.0)
			var face := Basis.looking_at(Vector3(t.x, 0, t.y), Vector3.UP)
			backs.append(Transform3D(face, Vector3(at.x, y + 1.15, at.y)))
			stands.append(Transform3D(face * Basis(Vector3.BACK, PI if turn < 0.0 else 0.0), Vector3(at.x, y + 1.15, at.y) + face.z * 0.05))
			s += 5.0
		else:
			s += 1.0
	if stands.is_empty():
		return
	var board := BoxMesh.new()
	board.size = Vector3(1.3, 0.8, 0.06)
	var dark := PackedColorArray()
	dark.resize(backs.size())
	dark.fill(Color(0.17, 0.15, 0.2))
	_many(board, backs, dark, "ArrowBoards")
	var gold := PackedColorArray()
	gold.resize(stands.size())
	gold.fill(Color(1.0, 0.78, 0.2))
	_many(_chevrons(), stands, gold, "Arrows")


## Two chevrons pointing along +x, facing +z.
func _chevrons() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for x: float in [-0.38, 0.08]:
		for up: float in [1.0, -1.0]:
			var q := [Vector2(x, 0.3 * up), Vector2(x + 0.16, 0.3 * up), Vector2(x + 0.4, 0), Vector2(x + 0.24, 0)]
			var order := [0, 1, 2, 0, 2, 3] if up > 0.0 else [0, 2, 1, 0, 3, 2]
			for k: int in order:
				st.add_vertex(Vector3(q[k].x, q[k].y, 0))
	return st.commit()


## The start line on the ground and a banner over it.
func _gantry() -> void:
	var s := course.start
	var mid := course.point(s)
	var t := course.tangent(s)
	var w := course.half_width(s) + 0.45
	var y := floor_at(mid, s)
	var holder := Node3D.new()
	holder.name = "Gantry"
	holder.transform = Transform3D(Basis.looking_at(Vector3(t.x, 0, t.y), Vector3.UP), Vector3(mid.x, y, mid.y))
	add_child(holder)
	for side: float in [-1.0, 1.0]:
		_block(holder, Vector3(0.22, 4.4, 0.22), Vector3(side * w, 2.0, 0), CREAM)
	_block(holder, Vector3(w * 2.0 + 0.2, 0.8, 0.12), Vector3(0, 3.9, 0), RED)
	_words(holder, course.title.to_upper(), Vector3(0, 3.9, 0.08))
	var squares: Array[Transform3D] = []
	var colours := PackedColorArray()
	var size := 0.5
	var across := int(course.half_width(s) * 2.0 / size)
	for row in 2:
		for i in across:
			var x := (i - (across - 1) * 0.5) * size
			var at := holder.transform * Vector3(x, 0, (row - 0.5) * size)
			at.y = floor_at(Vector2(at.x, at.z), s) + 0.035
			squares.append(Transform3D(holder.basis, at))
			colours.append(Color(0.1, 0.1, 0.12) if (i + row) % 2 == 0 else Color(0.96, 0.96, 0.94))
	var tile := BoxMesh.new()
	tile.size = Vector3(size, 0.03, size)
	_many(tile, squares, colours, "Line")


func _words(parent: Node3D, text: String, at: Vector3) -> void:
	var words := Label3D.new()
	words.text = text
	words.font_size = 96
	words.pixel_size = 0.0055
	words.modulate = CREAM
	words.outline_size = 0
	words.position = at
	UIStyle.paint_sign(words, "shop")
	parent.add_child(words)


## The grey-box lap's road, with a wall down from each edge so the hill isn't hollow.
func _road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := int(course.length)
	for i in steps:
		var a := i * course.length / steps
		var b := (i + 1) * course.length / steps
		var shade := Color(0.50, 0.51, 0.55) if int(a / 4.0) % 2 == 0 else Color(0.46, 0.47, 0.51)
		var row: Array[Vector3] = []
		for s: float in [a, b]:
			for side: float in [-1.0, 1.0]:
				var at := course.point(s) + course.right(s) * side * (course.half_width(s) + 0.2)
				row.append(Vector3(at.x, course.height(s), at.y))
		_quad(st, row[0], row[1], row[3], row[2], shade)
		var down := Color(0.36, 0.37, 0.42)
		_quad(st, row[2], row[2] * Vector3(1, 0, 1) + Vector3(0, -0.4, 0), row[0] * Vector3(1, 0, 1) + Vector3(0, -0.4, 0), row[0], down)
		_quad(st, row[1], row[1] * Vector3(1, 0, 1) + Vector3(0, -0.4, 0), row[3] * Vector3(1, 0, 1) + Vector3(0, -0.4, 0), row[3], down)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = st.commit()
	mi.material_override = _coloured()
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(mi)
	var land := PlaneMesh.new()
	land.size = Vector2(900, 900)
	var under := MeshInstance3D.new()
	under.mesh = land
	under.material_override = KartModel.paint(Color(0.60, 0.67, 0.55))
	under.position = Vector3(course.middle.x, -0.12, course.middle.y)
	add_child(under)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	st.set_color(colour)
	for v: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(v)


## Grey boxes where houses would be, so there's something to go past.
func _boxes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stands: Array[Transform3D] = []
	var colours := PackedColorArray()
	var s := 0.0
	while s < course.length:
		for side: float in [-1.0, 1.0]:
			var size := Vector3(rng.randf_range(4, 8), rng.randf_range(4, 10), rng.randf_range(4, 8))
			var gap := rng.randf_range(1.5, 7.0)
			var at := course.point(s) + course.right(s) * side * (course.half_width(s) + gap + size.x * 0.5)
			var room := size.x * 0.75 + 1.0
			var clear := true
			for i in range(0, course.points.size(), 3):
				if course.points[i].distance_to(at) < room + course.halves[i]:
					clear = false
					break
			if clear and rng.randf() < 0.8:
				size.y += course.height(s)
				var t := course.tangent(s)
				stands.append(Transform3D(Basis.looking_at(Vector3(t.x, 0, t.y), Vector3.UP).scaled_local(size), Vector3(at.x, size.y * 0.5 - 0.2, at.y)))
				var g := rng.randf_range(0.62, 0.82)
				colours.append(Color(g, g, g * 1.03))
		s += 8.0
	_many(BoxMesh.new(), stands, colours, "Boxes")


func _block(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = KartModel.paint(colour)
	mi.position = at
	parent.add_child(mi)


static func _coloured() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	return m


func _many(mesh: Mesh, stands: Array[Transform3D], colours: PackedColorArray, called: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = stands.size()
	for i in stands.size():
		mm.set_instance_transform(i, stands[i])
		mm.set_instance_color(i, colours[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = called
	mmi.multimesh = mm
	mmi.material_override = _coloured()
	add_child(mmi)
	return mmi
