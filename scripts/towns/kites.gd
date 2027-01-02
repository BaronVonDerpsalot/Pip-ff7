class_name Kites
extends Node3D
## Every boat in the market flies something, so that you can find it from the shore (THE-486): kites with tails, and bunting from mast to mast. Two draw calls.

const LOOK := preload("res://scripts/towns/kites.gdshader")

var _paint := ShaderMaterial.new()
var _clock := 0.0
var town: Node3D


## `tied`: where each kite's string is made fast. `lines`: pairs of ends for bunting, one after another.
func _init(for_town: Node3D, tied: Array[Vector3], lines: Array[Vector3], colours: Array[Color]) -> void:
	town = for_town
	name = "Kites"
	_paint.shader = LOOK
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _kite()
	mm.instance_count = tied.size()
	var box := AABB(tied[0], Vector3.ZERO)
	for i in tied.size():
		box = box.expand(tied[i])
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, tied[i]))
		mm.set_instance_color(i, colours[i % colours.size()])
		mm.set_instance_custom_data(i, Color(rng.randf_range(13.0, 27.0), rng.randf(), 0, 0))
	var kites := MultiMeshInstance3D.new()
	kites.multimesh = mm
	kites.custom_aabb = box.grow(30.0)
	_hang(kites)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in lines.size() / 2:
		var a := lines[i * 2]
		var b := lines[i * 2 + 1]
		var n := maxi(4, int(a.distance_to(b) / 0.85))
		var along := (b - a).normalized()
		var sag := func(t: float) -> Vector3:
			return a.lerp(b, t) - Vector3.UP * sin(t * PI) * a.distance_to(b) * 0.09
		for k in n:
			var p: Vector3 = sag.call(float(k) / n)
			var q: Vector3 = sag.call(float(k + 1) / n)
			var c := colours[(k + i) % colours.size()]
			_tri(st, [p, q, p - Vector3.UP * 0.05], [0, 0, 0], Color("6f453b"))
			_tri(st, [p + along * 0.06, q - along * 0.06, (p + q) * 0.5 - Vector3.UP * 0.85], [0, 0, 1], c)
	if not lines.is_empty():
		var flags := MeshInstance3D.new()
		flags.mesh = st.commit()
		_hang(flags)


func _hang(what: GeometryInstance3D) -> void:
	what.material_override = _paint
	what.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(what)


static func _tri(st: SurfaceTool, at: Array, free: Array, c: Color) -> void:
	for i in 3:
		st.set_color(c)
		st.set_uv(Vector2(0, free[i]))
		st.set_uv2(Vector2(3, 0))
		st.add_vertex(at[i])


static func _kite() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector3] = [Vector3(0, 0.75, 0), Vector3(0.8, 0, 0), Vector3(0, -1.15, 0), Vector3(-0.8, 0, 0)]
	for i in 4:
		for v: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % 4]]:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(v.x, v.y))
			st.set_uv2(Vector2(0, 0))
			st.add_vertex(v)
	for part: int in [1, 2]:
		var n := 10 if part == 1 else 6
		for i in n:
			for k: Array in [[i, -1], [i, 1], [i + 1, 1], [i, -1], [i + 1, 1], [i + 1, -1]]:
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(0, float(k[0]) / n))
				st.set_uv2(Vector2(part, 0))
				st.add_vertex(Vector3(k[1], k[1] * (1.0 if int(k[0]) % 2 == 0 else 0.45), 0))
	return st.commit()


func tick(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
