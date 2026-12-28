class_name TadKit
extends RefCounted
## Tad's things from the plank kit (tools/plank_kit/tad.py, `build.py tad`), in the same paint, toon light and ink line as The Divide's houses.

const FOLDER := "res://assets/houses/tad/"
const PICTURE := "res://assets/houses/tidesend/plank_kit_base.png"

static var _paint: ShaderMaterial
static var _line: ShaderMaterial


## One of them, ready to hang anywhere: its paint is the first child, and its ink line, if it has one, the second.
static func make(model: String, line := 0.012, folder := FOLDER) -> Node3D:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = PlankHouses.FILL
		_paint.set_shader_parameter("picture", load(PICTURE))
		_line = ShaderMaterial.new()
		_line.shader = PlankHouses.HULL
	var scene := (load(folder + model + ".glb") as PackedScene).instantiate()
	var whole := Node3D.new()
	whole.name = model.to_pascal_case()
	for part: String in ["fill", "ink"]:
		var from := scene.get_node_or_null(part) as MeshInstance3D
		if from == null:
			continue
		var m := MeshInstance3D.new()
		m.name = part
		m.mesh = from.mesh
		m.material_override = _paint
		if part == "ink":
			var ink := _line
			if not is_equal_approx(line, 0.012):
				ink = _line.duplicate()
			ink.set_shader_parameter("width", line)
			m.material_override = ink
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Quality.tag_ink(m)
		whole.add_child(m)
	scene.free()
	return whole
