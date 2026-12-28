class_name TownFall
extends Node3D
## A waterfall with a body to it (the user, 28 Dec 2026): a thick bundle of water with loose strands before it, foam heaped where it lands, rings
## that spread over the pool, drops that leap and mist that hangs. All of it is meshes and shaders that go by the clock, with no particles, so it
## costs the same everywhere and shows in a still. Only to look at: nothing here is solid.

const WATER := preload("res://scripts/towns/tidesend_fall_body.gdshader")
const POOL := preload("res://scripts/towns/tidesend_fall_pool.gdshader")
const SPRAY := preload("res://scripts/towns/tidesend_fall_spray.gdshader")
const PAINT := preload("res://assets/houses/tidesend/ground_paint_base.png")
const ROUND := 20            ## corners round the bundle
const DOWN := 16
const RINGS := 5.2           ## metres the rings run out
const DROPS := 110
const PUFFS := 16

var _from: Vector2           ## where it leaves the rock
var _to: Vector2             ## and lands
var _head: float
var _foot: float
var _wide: float
var _dir: Vector2


func _init(rock: TownRock, ground: TownGround) -> void:
	name = "TownFall"
	var line: PackedVector2Array = rock.brook["line"]
	_from = line[-1]
	_to = rock.brook["to"]
	_wide = rock.brook["w"]
	_head = rock.top(_from) + 0.12
	_foot = ground.still_at(_to)
	_dir = (_to - _from).normalized()
	_show(_bundle(0.0, 1.0, 1.0, 0.0), _water(0.0))
	for s: Array in [[-0.62, 0.30, 0.42, 0.7], [-0.12, 0.36, 0.5, 2.1], [0.5, 0.32, 0.46, 3.9]]:   # strands before it: how far along, how wide, how thick, which pattern
		_show(_bundle(s[0], s[1], s[2], 0.34), _water(s[3]))
	_show(_heap(), _water(9.0, 1.0))
	var rings := ShaderMaterial.new()
	rings.shader = POOL
	rings.set_shader_parameter("paint", PAINT)
	rings.set_shader_parameter("middle", _to)
	rings.set_shader_parameter("reach", RINGS)
	rings.set_shader_parameter("body", _wide * 0.85)
	rings.render_priority = 1   # over the water it lies on
	_show(_pool(ground), rings)
	_scatter(DROPS, 0.0)
	_scatter(PUFFS, 1.0)


func _show(mesh: Mesh, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.5
	add_child(mi)


func _water(which: float, heap := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WATER
	m.set_shader_parameter("paint", PAINT)
	m.set_shader_parameter("which", which)
	m.set_shader_parameter("heap", heap)
	m.set_shader_parameter("tall", _head - _foot)
	return m


## A closed tube of water from the lip to the pool, thicker and wider as it comes down. UV: round it, and metres it has come.
func _bundle(along: float, wide: float, thick: float, before: float) -> ArrayMesh:
	var side := Vector2(-_dir.y, _dir.x)
	var rows := []
	for k in DOWN + 1:
		var t := float(k) / DOWN
		var half := _wide * lerpf(0.48, 0.80, t)
		var deep := lerpf(0.10, 0.62, sqrt(t)) * thick
		var mid := _from.lerp(_to, sqrt(t)) + side * along * half + _dir * before * sqrt(t) * 1.4
		var row := []
		for i in ROUND + 1:
			var a := TAU * i / ROUND
			var out := side * cos(a) * half * wide + _dir * sin(a) * deep
			var way := (side * cos(a) / maxf(half * wide, 0.01) + _dir * sin(a) / deep).normalized()
			row.append([Vector3(mid.x + out.x, lerpf(_head, _foot - 0.15, t), mid.y + out.y), Vector3(way.x, 0.1, way.y).normalized(), Vector2(float(i) / ROUND, t * (_head - _foot))])
		rows.append(row)
	return _skin(rows)


## Foam heaped round the foot.
func _heap() -> ArrayMesh:
	var side := Vector2(-_dir.y, _dir.x)
	var rows := []
	for k in 7:
		var up := PI * 0.5 * (1.0 - k / 6.0)
		var row := []
		for i in ROUND + 1:
			var a := TAU * i / ROUND
			var out := (side * cos(a) * (_wide * 0.8 + 0.75) + _dir * sin(a) * 1.35) * cos(up)
			var way := Vector3(out.x, sin(up) * 1.2 + 0.1, out.y).normalized()
			var mid := _to + _dir * 0.3
			row.append([Vector3(mid.x + out.x, _foot - 0.08 + sin(up) * 0.75, mid.y + out.y), way, Vector2(float(i) / ROUND, k / 6.0)])
		rows.append(row)
	return _skin(rows)


func _skin(rows: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in rows:
		for p: Array in row:
			st.set_normal(p[1])
			st.set_uv(p[2])
			st.add_vertex(p[0])
	var n: int = (rows[0] as Array).size()
	for k in rows.size() - 1:
		for i in n - 1:
			var at := k * n + i
			for q: int in [at, at + n, at + 1, at + 1, at + n, at + n + 1]:
				st.add_index(q)
	return st.commit()


## The water round the foot, as far as the pool goes.
func _pool(ground: TownGround) -> ArrayMesh:
	const CELL := 0.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ceili(RINGS / CELL)
	for x in range(-n, n):
		for z in range(-n, n):
			var quad: Array[Vector2] = []
			for c: Vector2 in [Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]:
				quad.append(_to + c * CELL)
			if quad.any(func(q: Vector2) -> bool: return ground.still_at(q) < -90.0):
				continue
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(quad[i].x, _foot + 0.025, quad[i].y))
	return st.commit()


## Drops (0) or mist (1): cards that face the camera and that the shader throws, by four numbers each has of its own.
func _scatter(count: int, mist: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = SPRAY
	m.set_shader_parameter("mist", mist)
	m.set_shader_parameter("paint", PAINT)
	m.render_priority = 2
	var card := QuadMesh.new()
	card.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 377 + int(mist)
	var side := Vector2(-_dir.y, _dir.x)
	for i in count:
		var along := rng.randf_range(-1.0, 1.0)
		var p := _to + side * along * _wide * 0.85 + _dir * rng.randf_range(0.1, 0.9)
		var way := (side * along * 0.9 + _dir * rng.randf_range(0.1, 1.0)).angle()
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, _foot, p.y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), way / TAU + 0.5, rng.randf(), rng.randf()))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(_to.x - 5.0, _foot - 0.5, _to.y - 5.0), Vector3(10.0, 6.0, 10.0))
	mmi.visibility_range_end = 70.0 if mist < 0.5 else 0.0
	add_child(mmi)
