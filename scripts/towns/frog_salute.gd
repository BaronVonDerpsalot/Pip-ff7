class_name FrogSalute
extends Node3D
## Golden frogs down both sides of a road who spit an arch of water over whoever walks along it, one pair after another, and leave off behind him
## (THE-486). Each jet is a tube that the shader throws: all that goes to the card is how far its two ends have got.

const LOOK := preload("res://scripts/towns/frog_salute.gdshader")
const AHEAD := 30.0          ## metres off at which a frog begins
const BEHIND := 16.0         ## and, once he has gone by, leaves off
const FLY := 1.25            ## seconds for the water to come down
const OVER := 15.5           ## metres it goes, across the road and down into the lagoon
const TURNS := 26
const SIDES := 7

var town: Node3D
var _mm := MultiMesh.new()
var _at: Array[Transform3D] = []
var _head: PackedFloat32Array = []   ## how far each jet's first water has got, 0 to 1,
var _tail: PackedFloat32Array = []   ## and its last
var _on: Array[bool] = []
var _since: PackedFloat32Array = []
var _paint := ShaderMaterial.new()
var _last_x := INF


## `jets`: where each mouth is, looking along its own z.
func _init(for_town: Node3D, jets: Array[Transform3D]) -> void:
	town = for_town
	name = "FrogSalute"
	_at = jets
	_head.resize(jets.size())
	_tail.resize(jets.size())
	_since.resize(jets.size())
	_on.resize(jets.size())
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _tube()
	_mm.instance_count = jets.size()
	for i in jets.size():
		_mm.set_instance_transform(i, jets[i])
		_mm.set_instance_custom_data(i, Color(0, 0, fposmod(i * 0.37, 1.0), 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	_paint.shader = LOOK
	_paint.set_shader_parameter("over", OVER)
	mi.material_override = _paint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 30.0
	add_child(mi)


## A tube a metre long that the shader bends: x and y are round it, z is how far along.
static func _tube() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in TURNS + 1:
		for i in SIDES + 1:
			var a := TAU * i / SIDES
			v.append(Vector3(cos(a), sin(a), float(k) / TURNS))
			uv.append(Vector2(float(i) / SIDES, float(k) / TURNS))
	for k in TURNS:
		for i in SIDES:
			var a := k * (SIDES + 1) + i
			idx.append_array([a, a + SIDES + 1, a + 1, a + 1, a + SIDES + 1, a + SIDES + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func tick(delta: float) -> void:
	var pip: Vector3 = (town.get("pip") as Node3D).position
	var going := 0.0 if _last_x == INF else pip.x - _last_x
	_last_x = pip.x
	var any := false
	for i in _at.size():
		var to := _at[i].origin - pip
		var near := absf(to.y) < 6.0 and absf(to.z) < 9.0 and absf(to.x) < (BEHIND if going * to.x < 0.0 else AHEAD)
		if near and not _on[i] and _tail[i] <= 0.0:
			_since[i] += delta
			if _since[i] > absf(to.x) * 0.045:             # the nearest first, and so on down the road
				_on[i] = true
				_head[i] = 0.0
		elif not near:
			_since[i] = 0.0
			_on[i] = false
		if _on[i]:
			_head[i] = minf(1.0, _head[i] + delta / FLY)
		elif _head[i] > 0.0:                               # the last of it goes over after the rest
			_head[i] = minf(1.0, _head[i] + delta / FLY)
			_tail[i] += delta / FLY
			if _tail[i] >= 1.0:
				_head[i] = 0.0
				_tail[i] = 0.0
		any = any or _head[i] > 0.0
		_mm.set_instance_custom_data(i, Color(_head[i], _tail[i], fposmod(i * 0.37, 1.0), 0))
	visible = any
	_paint.set_shader_parameter("night", float(town.get("night")))
