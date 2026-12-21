extends SceneTree
func _init() -> void:
	var tot := {}
	for piece in ["Grass_Common_Short","Grass_Common_Tall","Grass_Wispy_Short","Grass_Wispy_Tall","Flower_3_Group","Flower_4_Group","Flower_3_Single","Clover_1","Clover_2","Plant_7","Plant_1","Bush_Common","Bush_Common_Flowers","Fern_1","Pebble_Round_1","Pebble_Round_2","Pebble_Round_3","Pebble_Square_1","Pebble_Square_2","Rock_Medium_1","Rock_Medium_2","Mushroom_Common"]:
		var inst := (load("res://assets/nature_kit/%s.gltf" % piece) as PackedScene).instantiate()
		var mesh: Mesh = (inst.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var t := 0
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			t += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("TRIS %s %d surfaces %d lods %s" % [piece, t, mesh.get_surface_count(), mesh.get_class()])
	quit()
