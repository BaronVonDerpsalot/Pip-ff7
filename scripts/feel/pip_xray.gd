class_name PipXray
extends RefCounted
## Pip shows through as a soft gold shape when buildings or scenery stand between him and the camera.

const SHADER := preload("res://scripts/feel/pip_xray.gdshader")

static var _paint: ShaderMaterial


## Puts it on his model, or takes it off (for a film, say).
static func on(model: Node, yes := true) -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if yes and mi.material_overlay == null:
			mi.material_overlay = _paint
		elif not yes and mi.material_overlay == _paint:
			mi.material_overlay = null
