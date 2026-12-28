extends SceneTree
func _init() -> void:
	var h := (load("res://assets/pip/hat/pip_hat.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false): print("hat ", mi.mesh.get_aabb())
	h.free()
	var m := (load("res://assets/pip/live3d/pip_live.glb") as PackedScene).instantiate() as Node3D
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var t := mi.transform
		var box := t * mi.mesh.get_aabb()
		print(mi.name, " ", mi.get_parent().name, " ", box)
		if box.size.y < 2.0: continue
		var vs: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for s in 30:
			var y0 := 2.3 + s * 0.1
			var bb := [9e9, -9e9, 9e9, -9e9]
			for v0 in vs:
				var v := t * v0
				if v.y >= y0 and v.y < y0 + 0.1 and absf(v.x) < 0.95: bb = [minf(bb[0], v.x), maxf(bb[1], v.x), minf(bb[2], v.z), maxf(bb[3], v.z)]
			print("  y%.2f x %.2f..%.2f z %.2f..%.2f" % [y0, bb[0], bb[1], bb[2], bb[3]])
	quit()
