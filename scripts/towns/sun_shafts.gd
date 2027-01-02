class_name SunShafts
extends MultiMeshInstance3D
## Sunlight coming down in bars between big trees, by day only (THE-486): flat cards that turn to whoever looks, one draw call for all of them.

const LOOK := preload("res://scripts/towns/sun_shafts.gdshader")

var town: Node3D
var _paint := ShaderMaterial.new()


## `at`: where each comes down, on the ground.
func _init(for_town: Node3D, at: Array[Vector3], tall := 19.0) -> void:
	town = for_town
	name = "SunShafts"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var card := QuadMesh.new()
	card.center_offset = Vector3(0, 0.5, 0)
	mm.mesh = card
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.6 + fposmod(i * 0.83, 2.4), tall, 1)), at[i]))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0, 0, 0))
	multimesh = mm
	_paint.shader = LOOK
	material_override = _paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 12.0


func tick(_delta: float) -> void:
	var night := float(town.get("night"))
	visible = night < 0.95
	_paint.set_shader_parameter("day", 1.0 - night)
