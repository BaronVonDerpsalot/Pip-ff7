@tool
class_name KitEyes
extends RefCounted
## Where a kit creature's eyes are, for the fill shader (pip_toon.gdshader): tint by area leaves the eyes
## alone (their whites are the same cream as a frog's belly), and the hypnotised swirls are drawn on them.
## The shader finds the eyes on the body itself: each vertex carries its rest position (bind pose, the
## model's own units, as KitCreature.KIT gives the eyes) in CUSTOM0, baked here once per mesh, so whatever
## the bones do, the eyes stay where they are on the surface.

static var _baked := {}


## The eyes of a kit creature (KitCreature.KIT): {"eyes", "facing", "eye_size", "eye_guard"}, or empty if none are listed.
static func of(creature: String) -> Dictionary:
	var data: Dictionary = KitCreature.KIT.get(creature, {})
	return data if data.has("eyes") else {}


## Swaps a copy of the mesh in with each vertex's rest position in CUSTOM0 (every instance of a body shares
## the copy).
static func bake(mi: MeshInstance3D) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null or _baked.values().has(src):
		return
	if _baked.has(src):
		mi.mesh = _baked[src]
		return
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var rest := PackedFloat32Array()
		rest.resize(verts.size() * 4)
		for v in verts.size():
			rest[v * 4] = verts[v].x
			rest[v * 4 + 1] = verts[v].y
			rest[v * 4 + 2] = verts[v].z
			rest[v * 4 + 3] = 1.0
		arrays[Mesh.ARRAY_CUSTOM0] = rest
		var flags := src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
		out.surface_set_name(s, src.surface_get_name(s))
	_baked[src] = out
	mi.mesh = out


## Tells a fill material where the eyes are (up to two) and how big.
static func mark(mat: ShaderMaterial, eyes: Dictionary) -> void:
	var at: Array = eyes.get("eyes", [])
	var facing: Array = eyes.get("facing", [])
	var centres := PackedVector3Array()
	var looks := PackedVector3Array()
	for i in mini(at.size(), 2):
		centres.append(at[i])
		looks.append(((facing[i] if i < facing.size() else Vector3.BACK) as Vector3).normalized())
	while centres.size() < 2:
		centres.append(Vector3(1e6, 1e6, 1e6))
		looks.append(Vector3.BACK)
	mat.set_shader_parameter("eye_count", mini(at.size(), 2))
	mat.set_shader_parameter("eye_at", centres)
	mat.set_shader_parameter("eye_facing", looks)
	mat.set_shader_parameter("eye_size", float(eyes.get("eye_size", 0.08)))
	mat.set_shader_parameter("eye_guard", float(eyes.get("eye_guard", 0.62)))
