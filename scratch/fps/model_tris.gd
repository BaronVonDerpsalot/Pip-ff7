extends SceneTree
func _count(n: Node) -> int:
	var t := 0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				if a[Mesh.ARRAY_INDEX] != null:
					t += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				elif a[Mesh.ARRAY_VERTEX] != null:
					t += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t
func _init() -> void:
	for dir in ["res://assets/town3d_trellis/", "res://assets/creatures/", "res://assets/mole/live3d/", "res://assets/town3d/", "res://assets/houses/"]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		var stack: Array[String] = [dir]
		while not stack.is_empty():
			var cur: String = stack.pop_back()
			var dd := DirAccess.open(cur)
			for sub in dd.get_directories():
				stack.append(cur + sub + "/")
			for f in dd.get_files():
				if f.ends_with(".glb") or f.ends_with(".gltf"):
					var ps := load(cur + f) as PackedScene
					if ps:
						var inst := ps.instantiate()
						print("MT %s %d" % [cur + f, _count(inst)])
						inst.free()
	quit()
