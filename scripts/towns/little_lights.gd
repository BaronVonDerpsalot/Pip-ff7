class_name LittleLights
extends MultiMeshInstance3D
## After dark the market puts a candle in a paper boat for every customer it has ever been rude to, and lets them go on the water (THE-486). One draw call.

const LOOK := preload("res://scripts/towns/little_lights.gdshader")
const ROOM := 1.6           ## how far each drifts round where it was let go

var town: Node3D
var _paint := ShaderMaterial.new()
var _clock := 0.0


func _init(for_town: Node3D, many: int, where: Rect2, colours: Array[Color]) -> void:
	town = for_town
	name = "LittleLights"
	var ground: TownGround = town.get("ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var at: Array[Vector2] = []
	var paths := ground.ways.filter(func(w: Dictionary) -> bool: return w["kind"] == "planks")
	var clear := func(p: Vector2) -> bool:   # of every way, open at this tide or not
		for w in ground.ways:
			var line: PackedVector2Array = w["line"]
			for i in line.size() - 1:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) < float(w["w"]) * 0.5 + ROOM * 1.4 + 0.6:
					return false
		return true
	for i in many * 30:
		if at.size() >= many:
			break
		var p := where.position + Vector2(rng.randf(), rng.randf()) * where.size
		if i % 4 != 0:                 # most of them along the floating ways, where they are seen
			var w: Dictionary = paths[rng.randi() % paths.size()]
			var line: PackedVector2Array = w["line"]
			var k := rng.randi_range(1, line.size() - 1)
			p = line[k - 1].lerp(line[k], rng.randf()) + Vector2.from_angle(rng.randf() * TAU) * (float(w["w"]) * 0.5 + 2.8 + rng.randf() * 7.0)
		if ground.height(p) > -0.5 or ground.house_at(p, ROOM) >= 0:
			continue
		if not clear.call(p):
			continue
		at.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _boat()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at[i].x, 0, at[i].y)))
		mm.set_instance_color(i, colours[rng.randi() % colours.size()])
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf_range(0.5, 1.0) * ROOM, 0))
	multimesh = mm
	_paint.shader = LOOK
	print_verbose("LittleLights: %d" % at.size())
	_paint.render_priority = 3
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0


static func _boat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(vs: Array, part: float) -> void:
		for v: Vector3 in vs:
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(v.x, v.y))
			st.set_uv2(Vector2(part, 0))
			st.add_vertex(v)
	for part: float in [2.0, 1.0]:
		put.call([Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)], part)
	for s: float in [-1.0, 1.0]:
		put.call([Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0.55, 0.3, s * 0.02)], 0.0)
		put.call([Vector3(-0.3, 0, 0), Vector3(0, 0.26, s * 0.24), Vector3(-0.55, 0.3, 0)], 0.0)
		put.call([Vector3(0.3, 0, 0), Vector3(0, 0.26, s * 0.24), Vector3(0.55, 0.3, 0)], 0.0)
		put.call([Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0, 0.26, s * 0.24)], 0.0)
		put.call([Vector3(-0.22, 0.2, s * 0.05), Vector3(0.22, 0.2, s * 0.05), Vector3(0, 0.55, 0)], 0.0)
	return st.commit()


func tick(delta: float) -> void:
	_clock += delta
	visible = float(town.get("night")) > 0.3
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
	_paint.set_shader_parameter("level", (town.get("ground") as TownGround).level)
