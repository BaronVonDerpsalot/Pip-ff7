extends Node
## What a body is like for a tailor: joints, and its girth at each height.  bones.tscn -- frog
func _ready() -> void:
	var b := KitCreature.new()
	b.creature = OS.get_cmdline_user_args()[0]
	add_child(b)
	await get_tree().process_frame
	var mi := b._body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var o := KitOutfit.new()
	o._read(mi, b._skeleton)
	print("B tall ", o._tall, " low ", o._low, " verts ", o._verts.size(), " per ", o._per, " fmt ", mi.mesh.surface_get_format(0), " tris ", (o._arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	for i in b._skeleton.get_bone_count():
		var n := b._skeleton.get_bone_name(i)
		print("B ", n, " ", ((o._joint(n) - Vector3(0, o._low, 0)) / o._tall).snapped(Vector3.ONE * 0.001), " box ", o._round(n))
	for i in 26:
		print("B girth ", 0.05 + i * 0.03, " ", o._girth(0.05 + i * 0.03, 0.02))
	get_tree().quit()
