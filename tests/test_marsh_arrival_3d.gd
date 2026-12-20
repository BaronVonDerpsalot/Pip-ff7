extends SmokeTest
## The 3D marsh arrival after the fakeout (THE-88): Pip can walk from the landing to the glow at the far end,
## and the glow hands on to the painted marsh. Geometry only.


func test_walk_to_the_exit() -> void:
	var world := (load("res://scenes/marsh_arrival_3d.tscn") as PackedScene).instantiate() as MarshArrival3D
	add_child(world)
	await frames(2)
	var found := false
	var dir := Vector2.UP
	for i in 900:
		var target := Vector2(world.road_x(MarshArrival3D.EXIT_Z), MarshArrival3D.EXIT_Z)
		var here := Vector2(world._pip.position.x, world._pip.position.z)
		dir = (target - here).normalized()
		world.step(dir, 8.0, 0.05)
		if world.at_gate():
			found = true
			break
	check(found, "Pip couldn't walk to the exit; ended at %s" % world._pip.position)
	check(not world._firefly.visible, "Firefly shouldn't be here yet")
	check(ResourceLoader.exists(MarshArrival3D.NEXT_SCENE), "the hand-on scene is missing")
	world.queue_free()
	await frames(2)
