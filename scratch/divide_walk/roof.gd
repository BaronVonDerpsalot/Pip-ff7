extends "res://scripts/towns/the_divide.gd"
## The roof's height above each spot along Pell's perch, in the tenement's own metres.
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	var block: Node3D
	for p in _houses.placed:
		if p["model"] == "tenement":
			block = p["node"]
	var tris := PackedVector3Array()
	for m: MeshInstance3D in block.find_children("*", "MeshInstance3D", true, false):
		var t := block.global_transform.affine_inverse() * m.global_transform
		for v in m.mesh.get_faces():
			tris.append(t * v)
	for x: float in [1.2, 2.0]:
		for i in 20:
			var z := 1.2 + i * 0.15
			var best := -INF
			for k in range(0, tris.size(), 3):
				var h: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, 14.0, z), Vector3.DOWN, tris[k], tris[k + 1], tris[k + 2])
				if h != null:
					best = maxf(best, (h as Vector3).y)
			print("x %.1f z %.2f roof %.2f" % [x, z, best])
	get_tree().quit()
