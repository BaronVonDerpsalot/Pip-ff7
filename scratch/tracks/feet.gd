extends Node
## Prints where Pip's feet go in a run (scratch).
func _ready() -> void:
	var t: Node3D = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(t)
	while not t.built:
		await get_tree().process_frame
	t._auto = true
	t.set_tide("low", true)
	t.put_pip(Vector2(230, 130))
	var sk: Skeleton3D = t.pip.look.find_children("*", "Skeleton3D", true, false)[0]
	var n := PackedStringArray()
	for i in sk.get_bone_count(): n.append(sk.get_bone_name(i))
	print(n)
	for run: bool in [true, false]:
		t._run = run
		for i in 70:
			t.step(Vector2(1, 0), 1.0 / 60.0)
			await get_tree().physics_frame
			if i < 34: continue
			var s := ""
			for b in ["foot.L", "toe.L", "foot.R", "toe.R"]:
				var k := sk.find_bone(b)
				if k < 0: k = sk.find_bone(b.replace(".", "_"))
				var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(k).origin - t.pip.global_position
				s += "%5.2f %5.2f %5.2f | " % [p.x, p.y, p.z]
			print(i, " ", s)
	get_tree().quit()
