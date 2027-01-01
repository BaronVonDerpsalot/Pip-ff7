class_name BeachThings
extends RefCounted
## The things bought for Spawnbury's Strand (THE-449, assets/houses/strand_things/, docs/recipes/new-models.md), with the creatures' toon light and ink
## line. Each comes standing on its foot, as tall as it is asked to be.

const FOLDER := "res://assets/houses/strand_things/"


## `line`: how thick the ink is, in metres. `seen`: how far off it is still drawn, 0 for always.
static func make(model: String, tall: float, line := 0.02, seen := 90.0) -> Node3D:
	var scene := (load(FOLDER + model + ".glb") as PackedScene).instantiate()
	var from := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var big := tall / box.size.y
	var whole := Node3D.new()
	whole.name = model.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.mesh = from.mesh
	mi.scale = Vector3.ONE * big
	mi.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * big
	var paint := ShaderMaterial.new()
	paint.shader = KitCreature.TOON
	var was := from.mesh.surface_get_material(0) as BaseMaterial3D
	paint.set_shader_parameter("base_tex", was.albedo_texture)
	var ink := ShaderMaterial.new()
	ink.shader = KitCreature.HULL
	ink.set_shader_parameter("thickness", line / big)
	paint.next_pass = ink
	mi.material_override = paint
	if seen > 0.0:
		mi.visibility_range_end = seen * Quality.reach()
	whole.add_child(mi)
	scene.free()
	return whole


static var _shades := {}

## One colour, in the same light, with an ink line.
static func shade(colour: Color) -> ShaderMaterial:
	if not _shades.has(colour):
		var m := ShaderMaterial.new()
		m.shader = KitCreature.TOON
		m.set_shader_parameter("use_texture", false)
		m.set_shader_parameter("base_colour", colour)
		var ink := ShaderMaterial.new()
		ink.shader = KitCreature.HULL
		ink.set_shader_parameter("thickness", 0.016)
		m.next_pass = ink
		_shades[colour] = m
	return _shades[colour]


static var _glows := {}

static func glow(colour: Color) -> StandardMaterial3D:
	if not _glows.has(colour):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = colour
		_glows[colour] = m
	return _glows[colour]
