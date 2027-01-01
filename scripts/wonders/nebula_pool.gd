class_name NebulaPool
extends MeshInstance3D
## One nebula pool: its surface, the rings he leaves in it and the flashes off it by day. The pool's edge is wherever `shore` says.
## The flashes are one draw, and only the few that are lit at any moment have any size.

const PAINT := preload("res://assets/houses/tidesend/ground_paint_base.png")
const SURFACE := preload("res://scripts/wonders/nebula_pool.gdshader")
const GLINT := preload("res://scripts/wonders/nebula_glint.gdshader")
const FLASHES := 260
const RINGS := 8

var shore := Callable()       ## (at: Vector2) -> float: metres in from the edge, below 0 outside
var flashes: MultiMeshInstance3D
var _paint := ShaderMaterial.new()
var _glint := ShaderMaterial.new()
var _rings: Array[Vector4] = []
var _next := 0
var _now := 0.0


## `reach`: metres from its middle that hold all of it.
static func make(reach: float, edge: Callable) -> NebulaPool:
	var p := NebulaPool.new()
	p.shore = edge
	p._paint.shader = SURFACE
	p._paint.set_shader_parameter("clouds", PAINT)
	p._glint.shader = GLINT
	p.mesh = p._sheet(reach)
	p.material_override = p._paint
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in RINGS:
		p._rings.append(Vector4.ZERO)
	p._scatter(reach)
	return p


func _sheet(reach: float) -> Mesh:
	const CELL := 0.3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(reach / CELL)
	for x in range(-n, n):
		for z in range(-n, n):
			var c: Array[Vector2] = [Vector2(x, z) * CELL, Vector2(x + 1, z) * CELL, Vector2(x + 1, z + 1) * CELL, Vector2(x, z + 1) * CELL]
			var d := c.map(func(at: Vector2) -> float: return shore.call(at))
			if d.max() < 0.0:
				continue
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(d[i], 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(c[i].x, 0.0, c[i].y))
	return st.commit()


func _scatter(reach: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = FLASHES
	for i in FLASHES:
		var at := Vector2.ZERO
		for tries in 60:
			at = Vector2(rng.randf_range(-reach, reach), rng.randf_range(-reach, reach))
			if float(shore.call(at)) > 0.15:
				break
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, 0.01, at.y)))
		var big := rng.randf()
		mm.set_instance_custom_data(i, Color(rng.randf(), 0.45 + 1.5 * big * big * big, 0.0, 0.0))
	flashes = MultiMeshInstance3D.new()
	flashes.multimesh = mm
	flashes.material_override = _glint
	flashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flashes)


func set_night(n: float, sun_way: Vector3) -> void:
	for m: ShaderMaterial in [_paint, _glint]:
		m.set_shader_parameter("night", n)
		m.set_shader_parameter("sun_way", sun_way)
	flashes.visible = n < 0.99


## A step into it, or something dropped in.
func splash(at: Vector2, hard := 1.0) -> void:
	_rings[_next] = Vector4(at.x, at.y, 0.0, hard)
	_next = (_next + 1) % RINGS


func _process(delta: float) -> void:
	_now += delta
	for i in RINGS:
		_rings[i].z += delta
		if _rings[i].z > 4.0:
			_rings[i].w = 0.0
	_paint.set_shader_parameter("rings", PackedVector4Array(_rings))
	_glint.set_shader_parameter("now", _now)
