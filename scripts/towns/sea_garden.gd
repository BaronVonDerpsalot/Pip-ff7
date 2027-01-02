class_name SeaGarden
extends Node3D
## Anemones along the edges of drowned streets, which shut as Pip comes near and open behind him, and beds of kelp taller than the houses (THE-486).
## Two draw calls. After dark the anemones give off their own light.

const LOOK := preload("res://scripts/towns/sea_garden.gdshader")

var town: Node3D
var _paint := ShaderMaterial.new()
var _clock := 0.0


## `beds`: x, z and radius of each bed of kelp, and how many ribbons.
func _init(for_town: Node3D, many: int, ways: Array[String], colours: Array[Color], beds: Array[Vector4]) -> void:
	town = for_town
	name = "SeaGarden"
	_paint.shader = LOOK
	var ground: TownGround = town.get("ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var at: Array[Vector2] = []
	for i in many * 6:
		if at.size() >= many:
			break
		var w: Dictionary = ground.way(ways[rng.randi() % ways.size()] if rng.randf() < 0.35 else ways[0])
		var line: PackedVector2Array = w["line"]
		var k := rng.randi_range(1, line.size() - 1)
		var out := (line[k] - line[k - 1]).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var c := line[k - 1].lerp(line[k], rng.randf()) + out * (float(w["w"]) * 0.5 + 0.5 + 6.0 * pow(rng.randf(), 1.7))
		for m in rng.randi_range(3, 8):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.5
			if Rect2(Vector2.ZERO, ground.size).grow(-2.0).has_point(p) and ground.house_at(p, 0.1) < 0 and not ground.ways.any(func(o: Dictionary) -> bool: return (o["box"] as Rect2).grow(1.0).has_point(p) and ground.deck(o, p, 0.1) > -INF):
				at.append(p)
	var rows: Array = []
	for p in at:
		var big := rng.randf_range(0.5, 1.0) * (1.7 if rng.randf() < 0.1 else 1.0)
		rows.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(p.x, ground.height(p) - 0.04, p.y)), colours[int(p.x / 13.0 + p.y / 9.0) % colours.size()].lerp(colours[rng.randi() % colours.size()], 0.3), Color(rng.randf(), 0, 0, 0)])
	_grow(_anemone(), rows)
	rows = []
	for b in beds:
		for i in int(b.w):
			var p := Vector2(b.x, b.y) + Vector2.from_angle(rng.randf() * TAU) * b.z * sqrt(rng.randf())
			if ground.house_at(p, 0.4) >= 0:
				continue
			var tall := rng.randf_range(4.5, 10.0)
			rows.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.7, 1.2), tall, rng.randf_range(0.7, 1.2))), Vector3(p.x, ground.height(p) - 0.1, p.y)),
					[Color("5f9a4d"), Color("7fae4e"), Color("3f8a66"), Color("b3a548")][rng.randi() % 4], Color(rng.randf(), 1, 0, 0)])
	_grow(_ribbon(), rows)


func _grow(what: ArrayMesh, rows: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = what
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, rows[i][0])
		mm.set_instance_color(i, rows[i][1])
		mm.set_instance_custom_data(i, rows[i][2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	add_child(mi)


static func _anemone() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := Vector3(cos(TAU * i / 6), 0, sin(TAU * i / 6))
		var b := Vector3(cos(TAU * (i + 1) / 6), 0, sin(TAU * (i + 1) / 6))
		for v: Vector3 in [a * 0.34, b * 0.34, b * 0.26 + Vector3.UP * 0.4, a * 0.34, b * 0.26 + Vector3.UP * 0.4, a * 0.26 + Vector3.UP * 0.4]:
			st.set_uv(Vector2(0, 0))
			st.add_vertex(v)
	for i in 13:
		var g := TAU * i * 0.382
		var out := Vector3(cos(g), 0, sin(g))
		var side := Vector3(-out.z, 0, out.x) * 0.075
		var far := 0.25 + 0.5 * (i / 13.0)
		var p: Array[Vector3] = [out * 0.16 * (0.3 + i / 13.0) + Vector3.UP * 0.38, out * far * 0.7 + Vector3.UP * (0.80 - 0.22 * i / 13.0), out * far + Vector3.UP * (1.0 - 0.45 * i / 13.0)]
		for k in 2:
			var w0 := 1.0 if k == 0 else 0.9
			var w1 := 0.9 if k == 0 else 0.55
			for v: Array in [[p[k] - side * w0, k], [p[k] + side * w0, k], [p[k + 1] + side * w1, k + 1], [p[k] - side * w0, k], [p[k + 1] + side * w1, k + 1], [p[k + 1] - side * w1, k + 1]]:
				st.set_uv(Vector2(float(v[1]) / 2.0, 1))
				st.add_vertex(v[0])
	return st.commit()


static func _ribbon() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var wide := func(k: int) -> Vector3:
			return Vector3((0.10 + 0.30 * sin(PI * minf(k / 9.0 + 0.08, 1.0))) * (0.75 if k % 2 == 1 else 1.0), 0, 0)
		var a := Vector3(0, i / 9.0, 0.10 * sin(i * 1.3))
		var b := Vector3(0, (i + 1) / 9.0, 0.10 * sin((i + 1) * 1.3))
		for v: Array in [[a - wide.call(i), i], [a + wide.call(i), i], [b + wide.call(i + 1), i + 1], [a - wide.call(i), i], [b + wide.call(i + 1), i + 1], [b - wide.call(i + 1), i + 1]]:
			st.set_uv(Vector2(float(v[1]) / 9.0, 1))
			st.add_vertex(v[0])
	return st.commit()


func tick(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
	_paint.set_shader_parameter("pip", (town.get("pip") as Node3D).position)
