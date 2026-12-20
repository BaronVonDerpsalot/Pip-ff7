extends SceneTree
## Triangle counts of the filler houses before (Meshy and Kenney models in HOUSES) and after (free kit houses, ink line
## included). Run: godot --headless --path . -s tools/free_kit/house_tris.gd   THE-216.
const KH := preload("res://scripts/kit_house.gd")
const H := "res://assets/houses/wickwater/"
const TT := "res://assets/town3d/"
const PATHS := [H + "single.glb", H + "shop.glb", H + "inn.glb", H + "stilt.glb", TT + "house_a.glb", TT + "house_b.glb", TT + "shop.glb"]


func _tris(m: Mesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


func _init() -> void:
	var total := 0
	for p: String in PATHS:
		var inst := (load(p) as PackedScene).instantiate()
		var t := 0
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			t += _tris(mi.mesh)
		print("BEFORE %-32s %6d tris (x2 with the ink line)" % [p.get_file(), t])
		total += t
		inst.free()
	print("BEFORE average %d tris" % (total / PATHS.size()))
	total = 0
	var n := 0
	for cx in [3, 4]:
		for cz in [2, 3]:
			for storeys in [1, 2]:
				for seed_ in 6:
					var t := _tris(KH.build(cx, cz, storeys, seed_))
					total += t
					n += 1
	print("AFTER  kit houses: %d variants, average %d tris (x2 with the ink line)" % [n, total / n])
	for spec in [[3, 3, 1, 0], [4, 3, 2, 1]]:
		print("AFTER  example %s: %d tris" % [str(spec), _tris(KH.build(spec[0], spec[1], spec[2], spec[3]))])
	quit()
