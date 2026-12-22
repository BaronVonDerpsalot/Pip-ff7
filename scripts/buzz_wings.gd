class_name BuzzWings
extends RefCounted
## Wings that beat like a hummingbird's, for the small flying people (Firefly, Mistle). Their models are one still piece
## with the wings built in, so `give` cuts the wings out of the mesh once (by where they are and their colour in the
## texture) and shows them as a few see-through copies strung out along the beat (buzz_wings.gdshader): a soft blur.

const SHADER := preload("res://scripts/buzz_wings.gdshader")
## The copies: how far behind the first one each is in the beat (radians), and how solid.
const GHOSTS := [[0.0, 0.42], [-0.45, 0.30], [-0.9, 0.24], [-1.4, 0.18], [-2.0, 0.13]]

## mesh -> [the body without wings, the wings alone]
static var _cut := {}


## Swaps `mi`'s wings for beating ones and returns their materials. `is_wing(position, colour) -> bool` picks the wing's
## triangles; `spec` holds the shader's root, lift, sweep and rate. Nothing changes if the mesh can't be read.
static func give(mi: MeshInstance3D, tex: Texture2D, is_wing: Callable, spec: Dictionary) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	if mi.mesh == null or tex == null:
		return out
	if not _cut.has(mi.mesh):
		_cut[mi.mesh] = _split(mi.mesh, tex, is_wing)
	var parts: Array = _cut[mi.mesh]
	if parts.is_empty():
		return out
	var dressed: Array[Material] = []
	for i in mi.get_surface_override_material_count():
		dressed.append(mi.get_surface_override_material(i))
	mi.mesh = parts[0]
	for i in mini(dressed.size(), mi.get_surface_override_material_count()):
		mi.set_surface_override_material(i, dressed[i])
	for ghost: Array in GHOSTS:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("base_tex", tex)
		mat.set_shader_parameter("phase", ghost[0])
		mat.set_shader_parameter("strength", ghost[1])
		for key: String in spec:
			mat.set_shader_parameter(key, spec[key])
		var wing := MeshInstance3D.new()
		wing.name = "Wing"
		wing.mesh = parts[1]
		wing.skin = mi.skin
		wing.transform = mi.transform
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.extra_cull_margin = 1.0
		mi.add_sibling(wing, true)
		wing.skeleton = mi.skeleton
		wing.set_surface_override_material(0, mat)
		out.append(mat)
	return out


static func _split(mesh: Mesh, tex: Texture2D, is_wing: Callable) -> Array:
	var image := tex.get_image()
	if image == null or image.is_empty() or mesh.get_surface_count() != 1:
		return []
	if image.is_compressed():
		if image.decompress() != OK:
			return []
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if index.is_empty() or uvs.is_empty():
		return []
	var size := Vector2(image.get_size())
	var body := PackedInt32Array()
	var wings := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var a := index[t]
		var b := index[t + 1]
		var c := index[t + 2]
		var uv := (uvs[a] + uvs[b] + uvs[c]) / 3.0
		var px := Vector2i((uv.posmod(1.0) * size).clamp(Vector2.ZERO, size - Vector2.ONE))
		if is_wing.call((points[a] + points[b] + points[c]) / 3.0, image.get_pixelv(px)):
			wings.append_array([a, b, c])
		else:
			body.append_array([a, b, c])
	if wings.is_empty() or body.is_empty():
		return []
	var custom: int = mesh.surface_get_format(0) & (((1 << 12) - 1) << Mesh.ARRAY_FORMAT_CUSTOM_BASE)
	var out := []
	for part: PackedInt32Array in [body, wings]:
		var piece := arrays.duplicate()
		piece[Mesh.ARRAY_INDEX] = part
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece, [], {}, custom)
		made.surface_set_material(0, mesh.surface_get_material(0))
		out.append(made)
	return out
