class_name TitleWillow
extends Node3D
## The willow Pip sleeps under on the title before there is a save (TitleWorld): a leaning trunk, boughs that arch over, and
## curtains of painted leaves that swing in the wind. The leaves are one picture, assets/title/willow_strand.png
## (tools/title/make_art.py).

const STRAND := preload("res://assets/title/willow_strand.png")
const LEAF := preload("res://scripts/title_willow.gdshader")
const TALL := 5.2
const BOUGHS := 22

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 296
	var bark := StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo = true
	bark.vertex_color_is_srgb = true
	bark.roughness = 1.0
	bark.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk: Array[Vector3] = [Vector3.ZERO, Vector3(-0.16, 1.1, 0.0), Vector3(-0.05, 2.3, -0.05), Vector3(0.22, 3.4, -0.1), Vector3(0.1, TALL - 0.6, 0.0)]
	_tube(wood, trunk, 0.52, 0.24)
	for i in 6:  # roots
		var a := TAU * i / 6.0 + 0.3
		var out := Vector3(cos(a), 0.0, sin(a))
		_tube(wood, [Vector3.UP * 0.55, out * 0.5 + Vector3.UP * 0.2, out * 1.15 - Vector3.UP * 0.12] as Array[Vector3], 0.24, 0.05)
	var strands: Array[Transform3D] = []
	for i in BOUGHS:
		var a := TAU * i / BOUGHS + _rng.randf_range(-0.15, 0.15)
		var out := Vector3(cos(a), 0.0, sin(a))
		var from := trunk[3].lerp(trunk[4], _rng.randf())
		var reach := _rng.randf_range(1.5, 3.7)
		var bough: Array[Vector3] = [from, from + out * reach * 0.4 + Vector3.UP * _rng.randf_range(0.7, 1.3),
				from + out * reach * 0.8 + Vector3.UP * _rng.randf_range(0.6, 1.1), from + out * reach + Vector3.UP * 0.1]
		_tube(wood, bough, 0.13, 0.03)
		for k in 15:
			var at := _curve(bough, lerpf(0.12, 1.0, (k + _rng.randf()) / 15.0))
			at += Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.05, 0.25), _rng.randf_range(-0.3, 0.3))
			var long := minf(_rng.randf_range(1.7, 3.4), at.y - 0.9)
			var wide := _rng.randf_range(0.34, 0.5)
			strands.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3(wide, long, 1.0)), at))
	wood.generate_normals()
	wood.set_material(bark)
	var body := MeshInstance3D.new()
	body.mesh = wood.commit()
	add_child(body)
	_hang(strands)


func _hang(strands: Array[Transform3D]) -> void:
	var quad := QuadMesh.new()
	quad.subdivide_depth = 7
	quad.center_offset = Vector3(0.0, -0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = LEAF
	mat.set_shader_parameter("leaves", STRAND)
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = strands.size()
	for i in strands.size():
		mm.set_instance_transform(i, strands[i])
		var lit := _rng.randf_range(0.72, 1.12)
		mm.set_instance_color(i, Color(lit * _rng.randf_range(0.94, 1.06), lit, lit * 0.94, _rng.randf()))
	var hung := MultiMeshInstance3D.new()
	hung.multimesh = mm
	add_child(hung)


## A tapering, slightly knobbly tube through `points`.
func _tube(st: SurfaceTool, points: Array[Vector3], thick: float, thin: float) -> void:
	const SIDES := 9
	const STEPS := 12
	var rings: Array[PackedVector3Array] = []
	for i in STEPS + 1:
		var k := float(i) / STEPS
		var at := _curve(points, k)
		var along := (_curve(points, minf(k + 0.03, 1.0)) - _curve(points, maxf(k - 0.03, 0.0))).normalized()
		var across := along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
		var up := across.cross(along)
		var ring := PackedVector3Array()
		for s in SIDES + 1:
			var a := TAU * (s % SIDES) / SIDES
			var r := lerpf(thick, thin, sqrt(k)) * (1.0 + 0.10 * sin(a * 3.0 + k * 5.0))
			ring.append(at + (across * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i in STEPS:
		for s in SIDES:
			var shade := 0.82 + 0.18 * sin(s * 2.4 + i * 0.8)
			for v: Vector3 in [rings[i][s], rings[i + 1][s + 1], rings[i + 1][s], rings[i][s], rings[i][s + 1], rings[i + 1][s + 1]]:
				st.set_smooth_group(0)
				st.set_color(Color(0.47 * shade, 0.35 * shade, 0.29 * shade))
				st.add_vertex(v)


func _curve(points: Array[Vector3], k: float) -> Vector3:
	var s := clampf(k, 0.0, 1.0) * (points.size() - 1)
	var i := mini(int(s), points.size() - 2)
	return points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], s - i)
