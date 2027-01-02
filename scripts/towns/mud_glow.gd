class_name MudGlow
extends MeshInstance3D
## The basin at low tide after dark (docs/plans/quay-story.md, "The visual surprises"): the mud glows, its pools hold the stars, and Pip's steps light up
## and fade behind him. One sheet over the mud and no more to work out than where his last steps were.

const LOOK := preload("res://scripts/towns/mud_glow.gdshader")
const CELL := 1.0
const STEPS := 24
const FADES := 9.0          ## seconds a step shines
const STRIDE := 0.5

var town: Node3D
var night := 0.0
var _paint := ShaderMaterial.new()
var _steps: PackedVector4Array = []
var _age: PackedFloat32Array = []
var _next := 0
var _last := Vector2.INF
var _left := 1.0


func _init(for_town: Node3D, box: Rect2) -> void:
	town = for_town
	name = "MudGlow"
	var ground: TownGround = town.get("ground")
	_steps.resize(STEPS)
	_age.resize(STEPS)
	_age.fill(1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet := func(p: Vector2) -> float: return smoothstep(0.0, 2.6, ground.water_at(p)) * smoothstep(TownGround.LEVELS["low"] - 0.05, TownGround.LEVELS["low"] + 0.2, ground.height(p))
	var n := Vector2i((box.size / CELL).floor())
	for z in n.y:
		for x in n.x:
			var at := box.position + Vector2(x, z) * CELL
			var spots: Array[Vector2] = [at, at + Vector2(CELL, 0), at + Vector2(CELL, CELL), at + Vector2(0, CELL)]
			var much := spots.map(wet)
			if much.max() <= 0.0:
				continue
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(much[i], 0, 0))
				st.add_vertex(Vector3(spots[i].x, ground.height(spots[i]) + 0.05, spots[i].y))
	mesh = st.commit()
	_paint.shader = LOOK
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _process(delta: float) -> void:
	var ground: TownGround = town.get("ground")
	var dry := smoothstep(-0.45, -0.85, ground.level)
	visible = night > 0.01 and dry > 0.01
	if not visible:
		return
	var pip: TownWalker = town.get("pip")
	_paint.set_shader_parameter("dry", dry)
	_paint.set_shader_parameter("night", night)
	_paint.set_shader_parameter("pip", pip.position)
	var at := Vector2(pip.position.x, pip.position.z)
	if pip.under != null and pip.position.y < 0.4 and (_last == Vector2.INF or at.distance_to(_last) > STRIDE):
		var way := (at - _last).normalized() if _last != Vector2.INF else Vector2.DOWN
		var foot := at + way.orthogonal() * 0.13 * _left
		_steps[_next] = Vector4(foot.x, pip.position.y, foot.y, 0.0)
		_age[_next] = 0.0
		_next = (_next + 1) % STEPS
		_left = -_left
		_last = at
	for i in STEPS:
		_age[i] = minf(1.0, _age[i] + delta / FADES)
		_steps[i].w = _age[i]
	_paint.set_shader_parameter("steps", _steps)
