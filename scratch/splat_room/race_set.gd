class_name RaceSet
extends Node3D
## What the lap is laid out with, in the kart's own metres: toy bricks down both edges, boards over the sill, a start line
## and an arch. The floor and the furniture are the splats'.

const RED := Color(0.80, 0.20, 0.16)
const CREAM := Color(0.95, 0.88, 0.72)
const WOOD := Color(0.72, 0.52, 0.31)
const BRICK := Vector3(0.24, 0.34, 0.86)
const BOARD := 0.12          ## the road counts as boards where it stands this far off the floor

var _boards := {}            ## sample -> true


## `under` gives the room's floor under a place on the lap.
func build(course: KartCourse, under: Callable) -> void:
	var n := course.points.size()
	for i in n:
		if course.heights[i] - float(under.call(course.points[i])) > BOARD:
			_boards[i] = true
	_edges(course)
	_planks(course, under)
	_line(course)


func boarded(course: KartCourse, s: float) -> bool:
	return _boards.has(int(fposmod(s, course.length) / course.length * course.points.size()))


func _edges(course: KartCourse) -> void:
	var spots: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		# stepped along the edge itself, so the bricks keep their distance round the inside of a bend
		var last := Vector3.INF
		var s := 0.0
		while s < course.length:
			var at := course.point(s) + course.right(s) * side * (course.half_width(s) + BRICK.x * 0.5)
			var here := Vector3(at.x, course.height(s) + BRICK.y * 0.5, at.y)
			if last == Vector3.INF or here.distance_to(last) >= BRICK.z + 0.1:
				if last != Vector3.INF:
					var mid := (here + last) * 0.5
					spots.append(Transform3D(Basis.looking_at(here - last, Vector3.UP), mid))
				last = here
			s += 0.1
	var mesh := BoxMesh.new()
	mesh.size = BRICK
	var mat := KartModel.paint(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mesh.material = mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_color(i, RED if i % 2 == 0 else CREAM)
	var bricks := MultiMeshInstance3D.new()
	bricks.multimesh = many
	add_child(bricks)


func _planks(course: KartCourse, under: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := course.points.size()
	for i: int in _boards:
		var a := _across(course, i)
		var b := _across(course, (i + 1) % n)
		if not _boards.has((i + 1) % n):
			b = [b[0], b[1]]
			var foot := course.heights[i] - float(under.call(course.points[(i + 1) % n]))
			if foot > 1.0:          # the lip: straight down, not a slope to the floor below
				for v in 2:
					b[v].y = a[v].y
		var shade := WOOD * (0.94 + 0.1 * (i % 2))
		shade.a = 1.0
		_quad(st, a[0], a[1], b[1], b[0], shade)
		var down := Vector3.DOWN * 2.6
		for v in 2:
			_quad(st, a[v], b[v], b[v] + down, a[v] + down, shade * 0.75)
		if not _boards.has((i + 1) % n):
			_quad(st, b[0], b[1], b[1] + down, b[0] + down, shade * 0.75)
	st.generate_normals()
	var boards := MeshInstance3D.new()
	boards.mesh = st.commit()
	var mat := KartModel.paint(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	boards.material_override = mat
	add_child(boards)


## The two edges of the road at a sample.
func _across(course: KartCourse, i: int) -> Array:
	var t := course.tangents[i]
	var out := Vector2(-t.y, t.x) * (course.halves[i] + BRICK.x)
	var y := course.heights[i]
	var a := course.points[i] - out
	var b := course.points[i] + out
	return [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y)]


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	colour.a = 1.0
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_color(colour)
		st.add_vertex(v)


func _line(course: KartCourse) -> void:
	var s := course.start
	var t := course.tangent(s)
	var gate := Node3D.new()
	gate.position = Vector3(course.point(s).x, course.height(s), course.point(s).y)
	gate.rotation.y = atan2(t.x, t.y)
	add_child(gate)
	var half := course.half_width(s)
	var wide := half * 2.0 / 10.0
	for i in 10:
		for j in 2:
			_box(gate, Vector3(wide, 0.06, 0.4), Vector3(-half + wide * (i + 0.5), 0.06, 0.4 * j), CREAM if (i + j) % 2 == 0 else Color(0.13, 0.12, 0.14))
	for side: float in [-1.0, 1.0]:
		_box(gate, Vector3(0.3, 3.3, 0.3), Vector3(side * (half + 0.45), 1.65, 0.0), RED)
	_box(gate, Vector3(half * 2.0 + 1.5, 0.8, 0.3), Vector3(0, 3.5, 0), CREAM)
	for side: float in [0.0, PI]:
		var sign := Label3D.new()
		sign.text = "PIP"
		sign.font_size = 128
		sign.pixel_size = 0.0055
		sign.outline_size = 0
		sign.modulate = RED
		sign.shaded = false
		sign.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		sign.rotation.y = side
		sign.position = Vector3(0, 3.5, 0.17 if side == 0.0 else -0.17)
		gate.add_child(sign)


func _box(parent: Node3D, size: Vector3, at: Vector3, colour: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = KartModel.paint(colour)
	mi.position = at
	parent.add_child(mi)
