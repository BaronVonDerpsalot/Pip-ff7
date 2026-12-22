class_name ZorbOutfit
extends RefCounted
## What Pip wears to be photographed: a 1990s ski jacket and wraparound shades. The jacket is cut from his own body
## mesh (the triangles the trunk and arm bones move), puffed out along its normals and skinned as he is, so it
## follows any pose without touching the rig. The shades are a curved strip hung on his head bone.

const JACKET := preload("res://scripts/minigames/zorb_jacket.gdshader")
const SHADES := preload("res://scripts/minigames/zorb_shades.gdshader")
const BONES := ["spine", "chest", "shoulder.L", "shoulder.R", "upper_arm.L", "upper_arm.R", "forearm.L", "forearm.R"]
const PUFF := 0.14
## The jacket stops between these heights on the model (the waistband and the collar).
const HEM := 1.25
const NECK := 3.0


static func build(skeleton: Skeleton3D) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	for node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var body := node as MeshInstance3D
		if body.skin == null:
			continue
		var mesh := _cut(body, skeleton)
		if mesh == null:
			continue
		var jacket := MeshInstance3D.new()
		jacket.mesh = mesh
		jacket.skin = body.skin
		var mat := ShaderMaterial.new()
		mat.shader = JACKET
		jacket.material_override = mat
		body.get_parent().add_child(jacket)
		jacket.transform = body.transform
		jacket.skeleton = body.skeleton
		parts.append(jacket)
	parts.append(_shades(skeleton))
	return parts


static func _cut(body: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var wanted := {}
	for i in body.skin.get_bind_count():
		var bone_name := String(body.skin.get_bind_name(i))
		if bone_name == "":
			bone_name = skeleton.get_bone_name(body.skin.get_bind_bone(i))
		if bone_name in BONES:
			wanted[i] = true
	var out := ArrayMesh.new()
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if arrays[Mesh.ARRAY_BONES] == null:
			continue
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(verts.size(), 1)
		var covered := PackedByteArray()
		covered.resize(verts.size())
		var rest := PackedVector2Array()
		rest.resize(verts.size())
		var puffed := verts.duplicate()
		for v in verts.size():
			var share := 0.0
			for k in per:
				if wanted.has(bones[v * per + k]):
					share += weights[v * per + k]
			covered[v] = 1 if share > 0.45 else 0
			rest[v] = Vector2(verts[v].x, verts[v].y)
			puffed[v] = verts[v] + normals[v] * PUFF
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if covered[index[i]] + covered[index[i + 1]] + covered[index[i + 2]] >= 1:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		if kept.is_empty():
			continue
		var cut: Array = []
		cut.resize(Mesh.ARRAY_MAX)
		cut[Mesh.ARRAY_VERTEX] = puffed
		cut[Mesh.ARRAY_NORMAL] = normals
		cut[Mesh.ARRAY_TEX_UV2] = rest
		cut[Mesh.ARRAY_BONES] = bones
		cut[Mesh.ARRAY_WEIGHTS] = weights
		cut[Mesh.ARRAY_INDEX] = kept
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cut, [], {}, flags)
	return out if out.get_surface_count() > 0 else null


## One curved lens from temple to temple, with a frame along the top and an arm back to each ear.
static func _shades(skeleton: Skeleton3D) -> Node3D:
	var hang := BoneAttachment3D.new()
	hang.bone_name = "head"
	skeleton.add_child(hang)
	var head := skeleton.find_bone("head")
	var holder := Node3D.new()
	hang.add_child(holder)
	holder.transform = skeleton.get_bone_global_rest(head).affine_inverse()  # so points below are model points
	var lens := ShaderMaterial.new()
	lens.shader = SHADES
	_band(holder, lens, 3.40, 3.76, 1.09)
	var frame := StandardMaterial3D.new()
	frame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame.albedo_color = Color(0.95, 0.16, 0.55)
	frame.cull_mode = BaseMaterial3D.CULL_DISABLED
	_band(holder, frame, 3.75, 3.83, 1.105)
	return hang


static func _band(parent: Node3D, mat: Material, low: float, high: float, radius: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 28
	const SWEEP := 1.3
	for i in STEPS:
		var quad: Array = []
		for j in [i, i + 1]:
			var u := float(j) / STEPS
			var a := lerpf(-SWEEP, SWEEP, u)
			# The bridge: the lower edge lifts over his nose.
			var lift := maxf(1.0 - absf(a) / 0.22, 0.0) * 0.18 if low < 3.5 else 0.0
			var out := radius * (1.0 - 0.06 * absf(a))
			var at := Vector3(sin(a) * out, 0.0, cos(a) * out - 0.02)
			quad.append([at + Vector3(0, low + lift, 0), Vector2(u, 1.0)])
			quad.append([at + Vector3(0, high, 0), Vector2(u, 0.0)])
		for k in [0, 1, 2, 2, 1, 3]:
			st.set_uv(quad[k][1])
			st.add_vertex(quad[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
