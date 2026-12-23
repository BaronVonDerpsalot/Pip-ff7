class_name Graffiti
extends RefCounted
## Jokes and memories scribbled on the town's walls. Each is a stencil in assets/graffiti (its alpha is the writing) and an
## entry in data/graffiti.json saying which house and which wall. How to add one: docs/recipes/graffiti.md.
## Entries: "id", "image", "house" [x, z] (the middle of the house), "side" (0 front, 1, 2 back, 3: quarter turns from the
## front), "along" and "up" (metres from the wall's middle and from the house's foot to the writing's middle), "out" (metres
## from the house's middle to the wall's face), "width" (metres), and if wanted "tilt" (degrees), "ink" (colour), "strength".

const LIST := "res://data/graffiti.json"
const SHADER := preload("res://scripts/graffiti.gdshader")
const NEAR_M := 0.6    # a house this close to an entry's spot is the one it means
const DEEP_M := 0.5    # how far in and out of the wall's face the writing looks for plaster

static var _list: Array = []


static func all() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(LIST))["walls"]
	return _list


## Everything written on the house standing at `p`, or null. The node goes where the house goes: same spot, same turn.
static func on_house(p: Vector2, yaw: float, lift: float) -> Node3D:
	var holder: Node3D = null
	for it: Dictionary in all():
		var h: Array = it["house"]
		if Vector2(h[0], h[1]).distance_to(p) > NEAR_M:
			continue
		if holder == null:
			holder = Node3D.new()
			holder.position = Vector3(p.x, lift, p.y)
			holder.rotation_degrees.y = yaw
		holder.add_child(_writing(it))
	return holder


static func _writing(it: Dictionary) -> MeshInstance3D:
	var tex := load(str(it["image"])) as Texture2D
	var width := float(it["width"])
	var box := BoxMesh.new()
	box.size = Vector3(width, width * tex.get_height() / tex.get_width(), DEEP_M)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.render_priority = Look3DAtmosphere.OVERLAY_PRIORITY   # after the fog quad, or it paints over the writing
	mat.set_shader_parameter("stencil", tex)
	mat.set_shader_parameter("size_m", box.size)
	if it.has("ink"):
		mat.set_shader_parameter("ink", Color(str(it["ink"])))
	if it.has("strength"):
		mat.set_shader_parameter("strength", float(it["strength"]))
	var mi := MeshInstance3D.new()
	mi.name = "Graffiti_" + str(it["id"])
	mi.mesh = box
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group(&"graffiti")
	mi.transform = wall_spot(int(it["side"]), float(it["along"]), float(it["up"]), float(it["out"]))
	mi.rotate_object_local(Vector3.BACK, deg_to_rad(float(it.get("tilt", 0.0))))
	return mi


## A spot on a house's wall, facing out, in the house's own frame.
static func wall_spot(side: int, along: float, up: float, out: float) -> Transform3D:
	var turn := Basis(Vector3.UP, side * PI / 2.0)
	return Transform3D(turn, turn * Vector3(along, up, out))
