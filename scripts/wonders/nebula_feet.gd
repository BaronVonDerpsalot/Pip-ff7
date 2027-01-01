class_name NebulaFeet
extends Node3D
## Nebula paint on Pip (the wonders, docs/plans/tidesend-wilds.md): it coats his legs while he wades, then runs down and drips off for about
## five minutes, and every step leaves a print a little further along the rainbow than the last. By night all of it glows; by day it glints.
## Put it in the world (not on him), give it his model, and call `dip` while he stands in a pool. Nothing of Pip's own is changed but one more
## pass on his body's paint. Four draws in all while he wears it, none when he is dry.

const COAT := preload("res://scripts/wonders/nebula_coat.gdshader")
const MARK := preload("res://scripts/wonders/nebula_mark.gdshader")
const GLINT := preload("res://scripts/wonders/nebula_glint.gdshader")
const WEARS := 300.0          ## seconds till his feet are clean
const TRAIL := 45.0           ## seconds a print lies there
const PRINTS := 420           ## the oldest makes way
const DRIPS := 20
const PRINT := 0.50           ## metres across a print's square, which is mostly its glow
const ALONG := 0.045          ## how far round the rainbow each step takes it
const SPARKS := 10            ## glints on his legs
const GRAVITY := 7.0
const HUES := 0.86            ## red to violet, and no further: the rest of the way round is back to red

var height := Callable()      ## (at: Vector2) -> float: the ground there
var in_pool := Callable()     ## (at: Vector2) -> bool: no prints under water
var steps := 0
var age := INF                ## seconds since he was last in
var _skin: Skeleton3D
var _anim: AnimationPlayer
var _bones: Array[PackedInt32Array] = []
var _leg: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]   # thigh, knee, ankle, toe of each
var _coat := ShaderMaterial.new()
var _mark := ShaderMaterial.new()
var _glint := ShaderMaterial.new()
var _toons: Array[ShaderMaterial] = []
var _marks: MultiMesh
var _sparks: MultiMesh        # those left in the prints
var _worn: MultiMesh          # those on his legs
var _blobs: MultiMesh
var _blob := ShaderMaterial.new()
var _next := 1                # mark 0 is the light round his feet
var _now := 1.0
var _phase := 0.0
var _reach := 0.0             # how high it has come up his legs, 0 to 1
var _drops: Array[Dictionary] = []
var _drip_in := 0.0
var _night := 1.0
var _drift := 0.0
var _length := 0.2


static func on(model: Node3D, to: Node) -> NebulaFeet:
	var f := NebulaFeet.new()
	f.name = "NebulaFeet"
	f._skin = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	f._anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for side: String in ["L", "R"]:
		f._bones.append(PackedInt32Array(["thigh.", "shin.", "ankle.", "toe_end."].map(func(b: String) -> int: return f._skin.find_bone(b + side))))
	f._coat.shader = COAT
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.get_surface_override_material_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null or m.shader != PipLive3D.TOON:
				continue
			f._toons.append(m)
			if m.next_pass != null:      # only his body has the ink pass; the coat goes on after it
				m.next_pass.next_pass = f._coat
	to.add_child(f)
	return f


func _ready() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE
	_mark.shader = MARK
	_mark.set_shader_parameter("lasts", TRAIL)
	_marks = _many(flat, _mark, PRINTS)
	_glint.shader = GLINT
	_glint.set_shader_parameter("turning", 4.0)
	_glint.set_shader_parameter("share", 0.45)
	var square := QuadMesh.new()
	_sparks = _many(square, _glint, PRINTS)
	_worn = _many(square, _glint, SPARKS)
	var drop := SphereMesh.new()
	drop.radius = 0.5
	drop.height = 1.0
	drop.radial_segments = 10
	drop.rings = 6
	_blob.shader = Shader.new()
	_blob.shader.code = """shader_type spatial;
render_mode unshaded;
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
varying flat float hue;
void vertex() { hue = INSTANCE_CUSTOM.y; }
void fragment() {
	vec3 colour = rainbow(hue);
	float edge = pow(1.0 - clamp(NORMAL.z, 0.0, 1.0), 1.5);
	float hot = smoothstep(0.90, 0.97, dot(NORMAL, normalize(vec3(-0.4, 0.6, 0.7))));
	ALBEDO = shown(mix(colour * 0.6 + 0.12 * edge, colour * (0.55 + 1.1 * edge), night) + hot, OUTPUT_IS_SRGB);
}
"""
	_blobs = _many(drop, _blob, DRIPS)


func _many(mesh: Mesh, paint: Material, count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.DOWN * 50.0))
		mm.set_instance_custom_data(i, Color(0.0, 0.0, 0.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-300, -60, -300), Vector3(600, 120, 600))
	mi.visible = false
	add_child(mi)
	return mm


## 1 is night, when it glows; 0 is day, when it glints.
func set_night(n: float, sun_way: Vector3) -> void:
	_night = n
	for m: ShaderMaterial in [_coat, _mark, _glint, _blob]:
		m.set_shader_parameter("night", n)
		m.set_shader_parameter("sun_way", sun_way)


## He is standing in it, up to `deep` metres.
func dip(deep: float) -> void:
	_read_legs()
	_reach = maxf(_reach, clampf(deep / _length, 0.35, 1.0))
	age = 0.0


func wet() -> float:          ## 1 fresh out of the pool, 0 clean
	return clampf(1.0 - age / WEARS, 0.0, 1.0) if _reach > 0.0 else 0.0


func wash() -> void:
	_reach = 0.0
	age = INF


func _process(delta: float) -> void:
	_now += delta
	_drift += delta * 0.5
	age += delta
	var left := wet()
	if left <= 0.0:
		_reach = 0.0
	for i in get_child_count():
		(get_child(i) as Node3D).visible = (left > 0.0 or age < WEARS + TRAIL) and (i == 0 or i == 3 or _night < 0.99)
	_mark.set_shader_parameter("now", _now)
	_glint.set_shader_parameter("now", _now)
	if left > 0.0:
		_read_legs()
	_dress(left)
	_footfalls(left)
	_drip(left, delta)


func _read_legs() -> void:
	var at := _skin.global_transform
	for side in 2:
		_leg[side].resize(4)
		for b in 4:
			_leg[side][b] = at * _skin.get_bone_global_pose(_bones[side][b]).origin
	_length = maxf(0.05, _leg[0][0].distance_to(_leg[0][1]) + _leg[0][1].distance_to(_leg[0][2]))


func _dress(left: float) -> void:
	# it runs down fast at first, then a film of it hangs on round his feet till the end
	var level := _length * _reach * 1.05 * (0.34 + 0.66 * exp(-age / 75.0)) * smoothstep(0.0, 0.12, left) if left > 0.0 else 0.0
	_coat.set_shader_parameter("level", level)
	if left <= 0.0:
		_shine(0.0)
		_marks.set_instance_custom_data(0, Color(0, 0, 0, 0))
		return
	var right := _skin.global_basis.x.normalized()
	for b in 4:
		_coat.set_shader_parameter(["thigh", "knee", "ankle", "toe"][b], PackedVector3Array([_leg[0][b], _leg[1][b]]))
	_coat.set_shader_parameter("leg", _length)
	_coat.set_shader_parameter("pip_at", _skin.global_position)
	_coat.set_shader_parameter("pip_right", right)
	_coat.set_shader_parameter("drift", _drift)
	_shine(left)
	# the light his feet throw on the ground
	var mid := (_leg[0][2] + _leg[1][2]) * 0.5
	var bright := (0.45 + 0.55 * left) * (0.0 if _wading(mid) else 1.0)
	var up := _slope(Vector2(mid.x, mid.z), 0.4)
	var along := (right - up * right.dot(up)).normalized() * 1.2
	_marks.set_instance_transform(0, Transform3D(Basis(along, up, along.cross(up)), Vector3(mid.x, _ground(mid), mid.z) + up * 0.03))
	_marks.set_instance_custom_data(0, Color(_now, 0.0, 2.0, bright))
	for i in SPARKS:
		var side := i % 2
		var spot := _up_leg(side, fmod(float(i) * 0.381, 1.0) * level / _length) + right * (0.035 * (1.0 if side == 0 else -1.0) * sin(float(i) * 2.4))
		_worn.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot + _skin.global_basis.z.normalized() * 0.03 * cos(float(i) * 2.4)))
		_worn.set_instance_custom_data(i, Color(fmod(float(i) * 0.618, 1.0), 0.15 + 0.12 * fmod(float(i) * 0.37, 1.0), 0.0, 0.0))


## His body catches the colour of his feet, red from one side and blue from the other.
func _shine(left: float) -> void:
	for m in _toons:
		if left * _night <= 0.0:
			m.set_shader_parameter("point_count", 0)
			continue
		var at := PackedVector4Array()
		var colours := PackedVector4Array()
		for side in 2:
			var p := _leg[side][2]
			at.append(Vector4(p.x, p.y, p.z, 0.75))
			var c := (Color(0.35, 0.10, 1.0) if side == 0 else Color(1.0, 0.25, 0.02)) * (0.35 + 0.4 * left) * _night
			colours.append(Vector4(c.r, c.g, c.b, 1.0))
		m.set_shader_parameter("point_pos", at)
		m.set_shader_parameter("point_col", colours)
		m.set_shader_parameter("point_count", 2)


## His left foot lands as a loop starts and his right one half way through (PipLoops).
func _footfalls(left: float) -> void:
	var clip := String(_anim.current_animation)
	if PipLoops.numbers(clip).is_empty():
		_phase = -1.0
		return
	var phase := _anim.current_animation_position / _anim.current_animation_length
	if _phase >= 0.0 and left > 0.0:
		if phase < _phase:
			_print(0, left)
		elif _phase < 0.5 and phase >= 0.5:
			_print(1, left)
	_phase = phase


func _print(side: int, left: float) -> void:
	var heel := _leg[side][2]
	var way := _skin.global_basis.z
	way.y = 0.0
	way = way.normalized()
	var at := heel + way * 0.05
	if _wading(at):
		return
	steps += 1
	_lay(at, way, PRINT, 0.0, fposmod(float(steps) * ALONG, 1.0), 0.45 + 0.55 * sqrt(left))


func _lay(at: Vector3, way: Vector3, size: float, kind: float, hue: float, strong: float) -> void:
	var up := _slope(Vector2(at.x, at.z), 0.12)
	var right := way.cross(up).normalized()
	var spot := Vector3(at.x, _ground(at), at.z) + up * (0.014 + 0.004 * fmod(float(_next) * 0.37, 1.0))
	_marks.set_instance_transform(_next, Transform3D(Basis(right * size, up, right.cross(up) * size), spot))
	_marks.set_instance_custom_data(_next, Color(_now, hue, kind, strong))
	_sparks.set_instance_transform(_next, Transform3D(Basis.IDENTITY, spot + up * 0.02 + way * randf_range(-0.06, 0.06) + right * randf_range(-0.05, 0.05)))
	_sparks.set_instance_custom_data(_next, Color(randf(), 0.42 if kind < 0.5 else 0.26, _now, TRAIL))
	_next = _next % (PRINTS - 1) + 1


func _drip(left: float, delta: float) -> void:
	_drip_in -= delta
	if left > 0.0 and _drip_in <= 0.0 and _drops.size() < DRIPS and not _wading(_leg[0][2]):
		_drip_in = lerpf(0.75, 0.10, pow(left, 3.0)) * randf_range(0.6, 1.5)
		var high := _length * _reach * (0.34 + 0.66 * exp(-age / 75.0)) / _length
		_drops.append({"side": randi() % 2, "up": randf_range(0.15, maxf(0.2, high * 0.9)), "out": Vector2.from_angle(randf() * TAU) * 0.055,
				"t": 0.0, "hang": randf_range(0.35, 0.8), "big": randf_range(0.022, 0.040), "at": Vector3.ZERO, "v": Vector3.ZERO, "hue": 0.0})
	var right := _skin.global_basis.x.normalized()
	for d: Dictionary in _drops.duplicate():
		d["t"] += delta
		if d["t"] < d["hang"]:          # it swells where it hangs, and creeps down
			var was: Vector3 = d["at"]
			d["at"] = _up_leg(d["side"], maxf(0.0, float(d["up"]) - 0.15 * d["t"])) + Vector3(d["out"].x, 0.0, d["out"].y)
			if was != Vector3.ZERO and delta > 0.0:
				d["v"] = ((d["at"] - was) / delta * 0.35).limit_length(2.2)
			d["hue"] = clampf((d["at"] - _skin.global_position).dot(right) * 2.7 + 0.42, 0.0, HUES)
			continue
		d["v"] += Vector3.DOWN * GRAVITY * delta
		d["at"] += d["v"] * delta
		if (d["at"] as Vector3).y <= _ground(d["at"]) + 0.01:
			_drops.erase(d)
			if not _wading(d["at"]):
				_lay(d["at"], Vector3(d["out"].x, 0.0, d["out"].y).normalized(), float(d["big"]) * randf_range(7.0, 11.0), 1.0, d["hue"], 0.9)
	for i in DRIPS:
		if i >= _drops.size():
			_blobs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.DOWN * 50.0))
			continue
		var d := _drops[i]
		var grown := minf(1.0, d["t"] / d["hang"])
		var long := 1.0 + 0.9 * grown if grown < 1.0 else clampf(1.3 + (d["v"] as Vector3).length() * 0.5, 1.3, 2.6)
		var wide: float = d["big"] * (0.35 + 0.65 * grown) / sqrt(long) * 1.2
		_blobs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, wide * long, wide)), d["at"]))
		_blobs.set_instance_custom_data(i, Color(0.0, d["hue"], 0.0, 0.0))


## A spot on a leg, `share` of the way from the ankle to the hip.
func _up_leg(side: int, share: float) -> Vector3:
	var l := _leg[side]
	return l[2].lerp(l[1], share / 0.42) if share < 0.42 else l[1].lerp(l[0], minf(1.0, (share - 0.42) / 0.58))


## Which way the ground faces there, over `wide` metres.
func _slope(at: Vector2, wide: float) -> Vector3:
	if not height.is_valid():
		return Vector3.UP
	return Vector3(height.call(at - Vector2(wide, 0)) - height.call(at + Vector2(wide, 0)), wide * 2.0,
			height.call(at - Vector2(0, wide)) - height.call(at + Vector2(0, wide))).normalized()


func _ground(at: Vector3) -> float:
	return height.call(Vector2(at.x, at.z)) if height.is_valid() else 0.0


func _wading(at: Vector3) -> bool:
	return in_pool.is_valid() and in_pool.call(Vector2(at.x, at.z))
