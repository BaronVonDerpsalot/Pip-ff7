class_name ShadowHorse
extends Node3D
## The horse Pip makes by the fire (THE-444, WoodCamp). His own shadow was a fine shadow of Pip and nobody saw a horse in it, so this is one:
## flat dark shapes on the mist, which look the same whatever the renderer and the picture quality. It faces its own +x, feet at 0.
## `trot`, `rear` and `up` are for the scene to move.

const DARK := Color(0.1, 0.13, 0.18)
const BODY: Array[Vector2] = [Vector2(-1.0, 1.35), Vector2(-0.97, 1.68), Vector2(-0.62, 1.86), Vector2(-0.1, 1.74), Vector2(0.45, 1.82),
		Vector2(0.88, 1.74), Vector2(1.0, 1.42), Vector2(0.78, 1.1), Vector2(0.2, 0.98), Vector2(-0.35, 1.04), Vector2(-0.8, 1.1)]
const HEAD: Array[Vector2] = [Vector2(0.38, 1.74), Vector2(0.68, 2.2), Vector2(0.92, 2.62), Vector2(1.12, 2.8), Vector2(1.34, 2.7), Vector2(1.6, 2.4),
		Vector2(1.84, 2.14), Vector2(1.84, 1.97), Vector2(1.68, 1.9), Vector2(1.5, 2.02), Vector2(1.3, 2.16), Vector2(1.16, 2.12), Vector2(1.06, 1.8),
		Vector2(0.98, 1.42), Vector2(0.7, 1.35)]
const TAIL: Array[Vector2] = [Vector2(-0.9, 1.72), Vector2(-1.2, 1.84), Vector2(-1.5, 1.62), Vector2(-1.62, 1.15), Vector2(-1.56, 0.68),
		Vector2(-1.4, 0.98), Vector2(-1.26, 1.3), Vector2(-0.98, 1.46)]
const NECK := Vector2(0.7, 1.55)       ## what each part turns about
const RUMP := Vector2(-0.95, 1.65)
const HIPS: Array[Vector2] = [Vector2(0.72, 1.3), Vector2(0.5, 1.28), Vector2(-0.68, 1.34), Vector2(-0.84, 1.36)]   ## two front, two back
const HIND := Vector2(-0.76, 0.0)      ## he goes up on these

var trot := 0.0      ## 0 standing, 1 trotting on the spot
var rear := 0.0      ## 1 up on his hind legs
var up := 0.0:       ## how far it has come up out of the ground
	set(to):
		up = to
		scale = Vector3(lerpf(0.55, 1.0, to), maxf(to, 0.001), 1.0) * tall
		visible = to > 0.01
var tall := 1.0
var _paint := StandardMaterial3D.new()
var _all := Node3D.new()
var _head := Node3D.new()
var _tail := Node3D.new()
var _legs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _t := 0.0


func _init(size: float, mist: Color) -> void:
	tall = size
	_paint.albedo_color = DARK
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.disable_fog = true
	add_child(_all)
	_shape(_all, _round(BODY), Vector2.ZERO, _paint)
	_all.add_child(_head)
	_head.position = _flat(NECK)
	_shape(_head, _round(HEAD), NECK, _paint)
	for ear: Array in [[Vector2(1.0, 2.7), Vector2(1.06, 3.1), Vector2(1.2, 2.76)], [Vector2(1.14, 2.74), Vector2(1.28, 3.06), Vector2(1.32, 2.68)]]:
		_shape(_head, PackedVector2Array(ear), NECK, _paint)
	for i in 6:   # his mane, in tufts down the back of his neck
		var at := Vector2(1.0, 2.76).lerp(Vector2(0.42, 1.8), i / 5.0)
		_shape(_head, PackedVector2Array([at + Vector2(0.1, 0.08), at + Vector2(-0.3, 0.02), at + Vector2(0.0, -0.22)]), NECK, _paint)
	var eye := StandardMaterial3D.new()   # a hole for the firelight to come through
	eye.albedo_color = mist
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.cull_mode = BaseMaterial3D.CULL_DISABLED
	eye.disable_fog = true
	var ring := PackedVector2Array()
	for i in 10:
		ring.append(Vector2(1.33, 2.5) + Vector2.from_angle(TAU * i / 10.0) * 0.055)
	_shape(_head, ring, NECK, eye, 0.03)
	_all.add_child(_tail)
	_tail.position = _flat(RUMP)
	_shape(_tail, _round(TAIL), RUMP, _paint)
	for hip in HIPS:
		var leg := Node3D.new()
		leg.position = _flat(hip)
		_all.add_child(leg)
		_shape(leg, PackedVector2Array([Vector2(-0.2, 0.1), Vector2(0.2, 0.1), Vector2(0.1, -0.64), Vector2(-0.08, -0.64)]), Vector2.ZERO, _paint)
		var shin := Node3D.new()
		shin.position = Vector3(0.0, -0.6, 0.0)
		leg.add_child(shin)
		var foot := 0.6 - hip.y
		_shape(shin, PackedVector2Array([Vector2(-0.09, 0.06), Vector2(0.1, 0.06), Vector2(0.07, foot + 0.16), Vector2(0.17, foot), Vector2(-0.1, foot),
				Vector2(-0.06, foot + 0.18)]), Vector2.ZERO, _paint)
		_legs.append(leg)
		_shins.append(shin)
	up = 0.0


func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, p.y, 0.0)


## A soft line through all of `points`.
func _round(points: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in n:
		for k in 4:
			out.append(points[i].cubic_interpolate(points[(i + 1) % n], points[(i - 1 + n) % n], points[(i + 2) % n], k / 4.0))
	return out


func _shape(to: Node3D, points: PackedVector2Array, about: Vector2, paint: Material, nearer := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in Geometry2D.triangulate_polygon(points):
		st.add_vertex(Vector3(points[i].x - about.x, points[i].y - about.y, nearer))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	var step := _t * 7.0
	for i in 4:
		var beat := step + (0.0 if i == 0 or i == 3 else PI)   # a trot goes corner to corner
		var swing := 0.42 * trot * sin(beat)
		var bend := -0.75 * trot * maxf(0.0, cos(beat))
		if i < 2:   # his front legs paw the air
			swing = lerpf(swing, 1.15 + 0.25 * sin(_t * 9.0 + i * 2.0), rear)
			bend = lerpf(bend, -1.5 + 0.3 * sin(_t * 9.0 + i * 2.0), rear)
		else:
			swing = lerpf(swing, -0.5, rear)   # and his back ones stay under him
			bend = lerpf(bend, 0.0, rear)
		_legs[i].rotation.z = swing
		_shins[i].rotation.z = bend
	_all.rotation.z = 0.62 * rear
	_all.position = _flat(HIND - HIND.rotated(0.62 * rear)) + Vector3.UP * 0.06 * trot * absf(sin(step))
	_head.rotation.z = 0.07 * sin(_t * 3.5) * (1.0 - rear) - 0.12 * rear
	_tail.rotation.z = 0.2 * sin(_t * 4.3) + 0.25 * rear
