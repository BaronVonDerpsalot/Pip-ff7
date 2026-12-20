extends SceneTree
## Headless probe (THE-108): every Pip level loads and builds. Run:
## godot --headless --path . -s res://tools/pip_levels/probe.gd
const L := preload("res://scripts/pip_levels/pip_levels.gd")
const MODEL := preload("res://assets/pip/live3d/pip_live.glb")

func _init() -> void:
	var fails := 0
	var model := MODEL.instantiate()
	var meshes: Array[MeshInstance3D] = []
	_collect(model, meshes)
	for id in L.LEVELS:
		var total := 0
		var ok := true
		var skinned_ok := true
		for mi in meshes:
			var m := L.build(mi.mesh, id, 4.8)
			if m.get_surface_count() != mi.mesh.get_surface_count():
				ok = false
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				var n: int = (a[ArrayMesh.ARRAY_VERTEX] as PackedVector3Array).size()
				total += n
				var src := mi.mesh.surface_get_arrays(s)
				var had_bones: bool = src[ArrayMesh.ARRAY_BONES] != null and (src[ArrayMesh.ARRAY_BONES] as PackedInt32Array).size() > 0
				if had_bones:
					var b: PackedInt32Array = a[ArrayMesh.ARRAY_BONES]
					skinned_ok = skinned_ok and n > 0 and b.size() % n == 0 and b.size() > 0
		var pass_ := ok and total > 0 and skinned_ok
		print("%s %s: surfaces_match=%s verts=%d skin_ok=%s" % ["PASS" if pass_ else "FAIL", id, ok, total, skinned_ok])
		if not pass_:
			fails += 1
	# Voxel solidity: every voxel is a full cube, or its missing faces are hidden by a cube that moves with it.
	for id in L.VOXEL:
		var bad := 0
		var cells := 0
		for mi in meshes:
			var r := L.voxel_report(mi.mesh, id, 4.8)
			bad += int(r["non_cube_faces"]) + int(r["bad_quads"])
			cells += int(r["cells"])
		print("%s %s: voxels=%d non_cube_faces_or_bad_quads=%d" % ["PASS" if bad == 0 and cells > 0 else "FAIL", id, cells, bad])
		if bad > 0 or cells == 0:
			fails += 1
	# The picker scene itself must start and cycle through every level.
	var picker: Node3D = load("res://scenes/pip_level_picker.tscn").instantiate()
	root.add_child(picker)
	await process_frame
	for i in L.LEVELS.size() + 1:
		picker.call("_set_level", i)
	var cyc_ok: bool = picker.call("level_id") == L.LEVELS[(L.LEVELS.size()) % L.LEVELS.size()]
	print("%s picker scene cycled all levels, last=%s" % ["PASS" if cyc_ok else "FAIL", picker.call("level_id")])
	if not cyc_ok:
		fails += 1
	print("RESULT %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)

func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
