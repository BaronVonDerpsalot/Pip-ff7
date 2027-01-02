extends Node
## What solid thing stands at a spot (scratch): godot --headless --path . res://scratch/looks/near.tscn -- --town=reach --at=226.7,214.9
func _ready() -> void:
	var say := {"town": "reach", "at": "0,0"}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			say[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var town: Node3D = (load("res://scenes/grey/%s.tscn" % say["town"]) as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	var xz: PackedStringArray = say["at"].split(",")
	var p := Vector2(float(xz[0]), float(xz[1]))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	(q.shape as SphereShape3D).radius = 0.7
	for up: float in [0.5, 1.2]:
		q.transform.origin = Vector3(p.x, town.ground.height(p) + up, p.y)
		await get_tree().physics_frame
		for hit in town.get_world_3d().direct_space_state.intersect_shape(q):
			var c: CollisionObject3D = hit["collider"]
			var own := c.shape_owner_get_owner(c.shape_find_owner(hit["shape"])) as Node3D
			print("NEAR %.1f: %s, %s, %s at %s" % [up, c.name, own.name, hit["collider"].get_parent().name, own.global_position])
	for s_: Node in town.get("shows") if town.get("shows") != null else []:
		if s_ is MultiMeshInstance3D:
			print("SHOW %s: %d, first at %s" % [s_.name, (s_ as MultiMeshInstance3D).multimesh.instance_count, (s_ as MultiMeshInstance3D).multimesh.get_instance_transform(0).origin])
	print("HOUSE ", town.ground.house_at(p, 0.5), " stand ", town.ground.stand(p), " height ", town.ground.height(p))
	get_tree().quit()
