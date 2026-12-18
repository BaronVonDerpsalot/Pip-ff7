extends SceneTree
func _init() -> void:
	for n in ["frog","badger","rabbit","goat","donkey","newt","owl","squirrel","old_mole","goose"]:
		var p := "res://assets/creatures/%s/%s_live.glb" % [n, n]
		if not ResourceLoader.exists(p):
			print(n, " MISSING"); continue
		var node: Node = (load(p) as PackedScene).instantiate()
		var sk := node.find_children("*", "Skeleton3D", true, false)
		var names := []
		if sk.size() > 0:
			for i in (sk[0] as Skeleton3D).get_bone_count():
				names.append((sk[0] as Skeleton3D).get_bone_name(i))
		print(n, " ", names.size(), " ", ",".join(names) if n == "frog" else "")
	quit()
