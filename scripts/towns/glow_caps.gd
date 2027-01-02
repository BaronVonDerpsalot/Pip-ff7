class_name GlowCaps
extends MultiMeshInstance3D
## Toadstools by the hundred along the edges of the lanes. By day they duck as Pip runs by; after dark each step he takes sends a ring of light out
## through them, as far as they go (THE-486). glow_caps.gdshader does it from the last few places he trod.

const LOOK := preload("res://scripts/towns/glow_caps.gdshader")
const RINGS := 8            ## as many as the shader's
const STRIDE := 2.6         ## metres between one ring and the next

var town: Node3D
var _paint := ShaderMaterial.new()
var _rings := PackedVector4Array()
var _next := 0
var _last := Vector2.INF


## `many` at the most, in clumps; `near` metres at the most from the edge of a way.
func _init(for_town: Node3D, many: int, colours: Array[Color], near := 7.0) -> void:
	town = for_town
	name = "GlowCaps"
	var ground: TownGround = town.get("ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(ground.data["id"]) + "caps")
	var at: Array[Vector2] = []
	var ways := ground.ways.filter(func(w: Dictionary) -> bool: return w["kind"] == "street")
	var long := 0.0
	for w in ways:
		long += float(w["at"][-1])
	for i in many * 12:
		if at.size() >= many:
			break
		var s := rng.randf() * long                # as many to the metre on a long way as on a short one
		var w: Dictionary = ways[0]
		for o in ways:
			w = o
			if s < float(o["at"][-1]):
				break
			s -= float(o["at"][-1])
		var line: PackedVector2Array = w["line"]
		var k := 1
		while k < line.size() - 1 and float(w["at"][k]) < s:
			k += 1
		var out := (line[k] - line[k - 1]).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
		var c := line[k - 1].lerp(line[k], rng.randf()) + out * (float(w["w"]) * 0.5 + 0.3 + near * pow(rng.randf(), 1.6))
		for m in rng.randi_range(4, 11):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 1.3
			if not Rect2(Vector2.ZERO, ground.size).grow(-2.0).has_point(p) or ground.water_at(p) > -0.4 or ground.house_at(p, 0.1) >= 0 or ground.space_at(p) >= 0 or ground.ways.any(func(o: Dictionary) -> bool: return (o["box"] as Rect2).grow(1.0).has_point(p) and ground.deck(o, p, 0.1) > -INF):
				continue
			at.append(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _cap()
	mm.instance_count = at.size()
	for i in at.size():
		var big := rng.randf_range(0.42, 0.95) * (1.8 if rng.randf() < 0.12 else 1.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.0, 0.3))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3(1, rng.randf_range(0.8, 1.5), 1) * big), Vector3(at[i].x, ground.height(at[i]) - 0.03, at[i].y)))
		mm.set_instance_color(i, colours[int(at[i].x / 14.0 + at[i].y / 11.0) % colours.size()].lerp(colours[rng.randi() % colours.size()], 0.25))
		mm.set_instance_custom_data(i, Color(rng.randf(), big, 0, 0))
	multimesh = mm
	_rings.resize(RINGS)
	_rings.fill(Vector4(0, 0, 99, 0))
	_paint.shader = LOOK
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _cap() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = [[0.16, 0.0, 0.0], [0.11, 0.62, 0.0], [0.56, 0.52, 1.0], [0.5, 0.72, 1.0], [0.28, 0.9, 1.0], [0.0, 0.97, 1.0]]   # how wide, how high, which part
	for r in rings.size() - 1:
		for i in 7:
			var q: Array[Vector3] = []
			for k: Array in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i + 1]]:
				var a: float = TAU * k[1] / 7.0
				q.append(Vector3(cos(a) * rings[k[0]][0], rings[k[0]][1], sin(a) * rings[k[0]][0]))
			var mid := (q[0] + q[1] + q[2] + q[3]) * 0.25
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal((Vector3(mid.x, (mid.y - 0.5) if r > 1 else 0.0, mid.z)).normalized())
				st.set_uv(Vector2(rings[r + 1][2], float(i) / 7.0))
				st.add_vertex(q[k])
	return st.commit()


func tick(delta: float) -> void:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	var here := Vector2(pip.x, pip.z)
	for i in RINGS:
		_rings[i].z += delta
	if here.distance_to(_last) > STRIDE:
		_last = here
		_rings[_next] = Vector4(here.x, here.y, 0.0, 1.0)
		_next = (_next + 1) % RINGS
	_paint.set_shader_parameter("rings", _rings)
	_paint.set_shader_parameter("night", float(town.get("night")))
