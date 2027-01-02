class_name TownLights
extends Node3D
## Every lamp in a dressed district, as two meshes (THE-486): a soft ball of light that faces the camera, and a pool of it on the ground below. They come
## on one after another as the night comes in, by each one's own place in the order. No real lights, so a hundred cost a phone no more than one.

const LOOK := preload("res://scripts/towns/town_lights.gdshader")

var _paints: Array[ShaderMaterial] = []


func _init(_town: Node3D) -> void:
	name = "TownLights"


## `lamps`: [{at, colour, big, order, floor, core}] (looks_district.gd, `_lamp`).
func lit(lamps: Array[Dictionary]) -> void:
	_lay(lamps, false)
	_lay(lamps.filter(func(l: Dictionary) -> bool: return l["floor"] < INF), true)


func _lay(lamps: Array, flat: bool) -> void:
	if lamps.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	if flat:
		quad.orientation = PlaneMesh.FACE_Y
	mm.mesh = quad
	mm.instance_count = lamps.size()
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		var at: Vector3 = l["at"]
		var big: float = l["big"]
		if flat:
			at.y = float(l["floor"]) + 0.07
			big *= 1.5
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big), at))
		mm.set_instance_color(i, l["colour"])
		mm.set_instance_custom_data(i, Color(l["order"], fposmod(at.x * 0.37 + at.z * 0.71, 1.0), big, l["core"]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("flat_", 1.0 if flat else 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paints.append(m)
	add_child(mi)


func tick(night: float) -> void:
	visible = night > 0.01
	for m in _paints:
		m.set_shader_parameter("night", night)
