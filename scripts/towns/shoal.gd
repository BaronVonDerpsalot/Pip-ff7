class_name Shoal
extends MultiMeshInstance3D
## Nobody has told the fish that the tide went out (THE-486). They go on swimming through the streets at head height, hundreds of them, round every corner the
## way they always have, and open round Pip when he walks through. One draw call; the card swims them all (shoal.gdshader).

const LOOK := preload("res://scripts/towns/shoal.gdshader")
const POINTS := 256

var town: Node3D
var _paint := ShaderMaterial.new()
var _clock := 0.0


## `loop`: where they go, closed: x and z, and y over the ground. `groups`: how many shoals there are on it.
func _init(for_town: Node3D, loop: Array[Vector3], many: int, groups: int, colours: Array[Color]) -> void:
	town = for_town
	name = "Shoal"
	var ground: TownGround = town.get("ground")
	var curve := Curve3D.new()
	for i in loop.size() + 1:
		var p := loop[i % loop.size()]
		var d := (loop[(i + 1) % loop.size()] - loop[posmod(i - 1, loop.size())]) * 0.16
		var y := maxf(ground.height(Vector2(p.x, p.z)), 0.0) + p.y
		curve.add_point(Vector3(p.x, y, p.z), -Vector3(d.x, 0, d.z), Vector3(d.x, 0, d.z))
	var long := curve.get_baked_length()
	var img := Image.create(POINTS, 1, false, Image.FORMAT_RGBAF)
	var box := AABB(curve.sample_baked(0.0), Vector3.ZERO)
	for i in POINTS:
		var p := curve.sample_baked(long * (i + 0.5) / POINTS, true)
		img.set_pixel(i, 0, Color(p.x, p.y, p.z))
		box = box.expand(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 486
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _fish()
	mm.instance_count = many
	for i in many:
		var g := i % groups
		var spread := clampf(rng.randfn(0.0, 0.4), -1.0, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.6, 1.1) * (1.9 if i % 41 == 0 else 1.0)), box.get_center()))
		mm.set_instance_color(i, colours[g % colours.size()].lerp(colours[rng.randi() % colours.size()], 0.3 * rng.randf()))
		mm.set_instance_custom_data(i, Color(fposmod((g + 0.5) / groups + spread * 13.0 / long, 1.0), clampf(rng.randfn(0.5, 0.2), 0, 1), clampf(rng.randfn(0.5, 0.2), 0, 1), rng.randf()))
	multimesh = mm
	_paint.shader = LOOK
	_paint.set_shader_parameter("route", ImageTexture.create_from_image(img))
	_paint.set_shader_parameter("long_", long)
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = box.grow(9.0)


## Nose to -z, two flat sides with a little belly to them, a tail, and a fin on top.
static func _fish() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.22, 0.19), Vector2(0.55, 0.17), Vector2(0.85, 0.04)]     # back from the nose, up
	for s: float in [-1.0, 1.0]:
		for i in 3:
			for up: float in [1.0, -1.0]:
				var a := Vector3(0, top[i].y * up, top[i].x - 0.5)
				var b := Vector3(0, top[i + 1].y * up, top[i + 1].x - 0.5)
				var ma := Vector3(s * top[i].y * 0.42, 0, top[i].x - 0.5)
				var mb := Vector3(s * top[i + 1].y * 0.42, 0, top[i + 1].x - 0.5)
				for v: Vector3 in [a, b, mb, a, mb, ma]:
					st.set_uv(Vector2(v.z + 0.5, 0.5 - v.y * 2.4))
					st.add_vertex(v)
	for t: Array in [[Vector3(0, 0, 0.32), Vector3(0, 0.24, 0.62), Vector3(0, 0.02, 0.50)], [Vector3(0, 0, 0.32), Vector3(0, -0.24, 0.62), Vector3(0, -0.02, 0.50)], [Vector3(0, 0.16, -0.24), Vector3(0, 0.34, 0.06), Vector3(0, 0.15, 0.12)]]:
		for v: Vector3 in t:
			st.set_uv(Vector2(v.z + 0.5, 0.0))
			st.add_vertex(v)
	return st.commit()


func tick(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
	_paint.set_shader_parameter("pip", (town.get("pip") as Node3D).position)
