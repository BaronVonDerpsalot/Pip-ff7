class_name Steam
extends MultiMeshInstance3D
## All that comes out of a works (THE-486): smoke from its chimneys, sparks from them after dark, and, from the pipes along the way, a ring of coloured
## steam for everybody who goes by, one pipe after the next. One draw call; the card moves it, and only a ring that is let go is written to.

const LOOK := preload("res://scripts/towns/steam.gdshader")
const PUFFS := 7            ## to a chimney,
const ROUND := 16           ## to a ring,
const SPARKS := 9           ## and sparks to a hot one
const NEAR := 15.0          ## metres off at which a pipe lets go,
const AGAIN := 4.0          ## and seconds before it can again

var town: Node3D
var _paint := ShaderMaterial.new()
var _pipes: Array[Vector3] = []
var _first := 0             ## the first instance of the first ring
var _last: PackedFloat32Array = []
var _in: Array[bool] = []
var _size: PackedFloat32Array = []
var _clock := 0.0


## `smoke`: the tops of chimneys; `hot`: those that throw sparks; `pipes`: where rings come out, {at, colour, big}.
func _init(for_town: Node3D, smoke: Array[Vector3], hot: Array[Vector3], pipes: Array[Dictionary]) -> void:
	town = for_town
	name = "Steam"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = smoke.size() * PUFFS + hot.size() * SPARKS + pipes.size() * ROUND
	var n := 0
	for i in smoke.size():
		for k in PUFFS:
			_lay(mm, n, smoke[i], Color("f3ece0").lerp(Color("cfc6d2"), fposmod(i * 0.37, 1.0)), Color((k + fposmod(i * 0.618, 1.0)) / PUFFS, 0, 0, 0.8 + 0.5 * fposmod(i * 0.29, 1.0)))
			n += 1
	for i in hot.size():
		for k in SPARKS:
			_lay(mm, n, hot[i], Color(1.0, 0.72, 0.25).lerp(Color(1.0, 0.38, 0.12), fposmod(k * 0.43, 1.0)), Color(fposmod(k * 0.618 + i * 0.17, 1.0), 2, 0, 1.0 + 0.6 * fposmod(k * 0.77, 1.0)))
			n += 1
	_first = n
	for p in pipes:
		_pipes.append(p["at"])
		_size.append(p.get("big", 1.0))
		_last.append(-99.0)
		_in.append(false)
		for k in ROUND:
			_lay(mm, n, p["at"], p["colour"], Color(float(k) / ROUND, 1, -99, p.get("big", 1.0)))
			n += 1
	multimesh = mm
	_paint.shader = LOOK
	_paint.render_priority = 2
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 14.0


func _lay(mm: MultiMesh, i: int, at: Vector3, colour: Color, own: Color) -> void:
	mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	mm.set_instance_color(i, colour)
	mm.set_instance_custom_data(i, own)


## Lets one go, this many seconds from now.
func puff(i: int, later := 0.0) -> void:
	_last[i] = _clock + later
	for k in ROUND:
		multimesh.set_instance_custom_data(_first + i * ROUND + k, Color(float(k) / ROUND, 1, _clock + later, _size[i]))


func tick(delta: float) -> void:
	_clock += delta
	var pip: Vector3 = (town.get("pip") as Node3D).position
	for i in _pipes.size():
		var near := Vector2(_pipes[i].x - pip.x, _pipes[i].z - pip.z).length() < NEAR
		if near and not _in[i] and _clock - _last[i] > AGAIN:
			puff(i, 0.18 * (i % 4))
		_in[i] = near
	_paint.set_shader_parameter("clock", _clock)
	_paint.set_shader_parameter("night", float(town.get("night")))
