class_name LightSwarm
extends MultiMeshInstance3D
## A few hundred loose lights, each with somewhere to go (THE-444): what comes out of the old one's jar. The graphics card moves them
## (light_swarm.gdshader), so all it costs each frame is one number. `fly` sets them off; `t` is how long they've been at it.

const LOOK := preload("res://scripts/towns/light_swarm.gdshader")

var t := 0.0
var lasts := 0.0
var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = LOOK
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 80, 120))


## `ways`: [from, to, when it sets off, how long it takes, how high it goes on the way], in this node's own metres.
func fly(ways: Array, across := 0.3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mm.mesh = quad
	mm.instance_count = ways.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	t = 0.0
	lasts = 0.0
	for i in ways.size():
		var w: Array = ways[i]
		var way: Vector3 = w[1] - w[0]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, w[0]))
		mm.set_instance_custom_data(i, Color(way.x, way.y, way.z, w[2]))
		mm.set_instance_color(i, Color(rng.randf(), float(w[3]) / 10.0, float(w[4]) / 20.0))
		lasts = maxf(lasts, float(w[2]) + float(w[3]))
	multimesh = mm
	_paint.set_shader_parameter("big", across)
	_paint.set_shader_parameter("t", 0.0)


func _process(delta: float) -> void:
	t += delta
	_paint.set_shader_parameter("t", t)
	if t > lasts:
		visible = false
