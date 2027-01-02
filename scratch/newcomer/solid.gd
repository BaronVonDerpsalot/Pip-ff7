extends Node
## What is solid round a spot of a district that the trail goes over: -- --in=strand --at=194,91 [--to=203,92]
func _ready() -> void:
	_go.call_deferred()
func _arg(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k): return a.trim_prefix(k)
	return ""
func _go() -> void:
	var t: Node3D = (load("res://scenes/grey/%s.tscn" % _arg("--in=")) as PackedScene).instantiate()
	get_tree().root.add_child(t)
	while not bool(t.get("built")):
		await get_tree().process_frame
	for i in 5:
		await get_tree().physics_frame
	var g: TownGround = t.get("ground")
	var at := Vector2(float(_arg("--at=").get_slice(",", 0)), float(_arg("--at=").get_slice(",", 1)))
	var to := Vector2(float(_arg("--to=").get_slice(",", 0)), float(_arg("--to=").get_slice(",", 1)))
	var paths := (t.get("way") as TownTrail).paths
	while not paths.ready():
		paths.work(5.0)
	var r := paths.route(Vector3(at.x, g.stand(at, INF), at.y), Vector3(to.x, g.stand(to, INF), to.y))
	print("row route ", r)
	var on := {}
	for p in r:
		on[Vector2i(p.round())] = true
	for z in range(int(at.y) - 9, int(at.y) + 10):
		var row := ""
		for x in range(int(at.x) - 10, int(at.x) + 18):
			var p := Vector2(x, z)
			var y := g.stand(p, INF)
			var q := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new()
			s.radius = 0.3
			q.shape = s
			q.collision_mask = 7
			q.transform.origin = Vector3(x, y + 0.85, z)
			var hit := t.get_world_3d().direct_space_state.intersect_shape(q, 1)
			var c := "." if g.can_walk(p, y) else "~"
			if not hit.is_empty(): c = "X" if c == "." else "#"
			row += ("*" if on.has(Vector2i(x, z)) else " ") + c
			if c == "X" and p.distance_to(at) < 4.0:
				var b: Node = hit[0]["collider"]
				print("row X ", p, " ", y, " ", t.get_path_to(b), " ", b.get_parent().get_class(), " ", (b.get_parent() as Node3D).position, " ", (b.get_parent() as MeshInstance3D).get_aabb() if b.get_parent() is MeshInstance3D else "")
		print("row %4d %s" % [z, row])
	get_tree().quit()
