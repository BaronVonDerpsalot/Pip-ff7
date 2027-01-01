extends Node
## Round Tolliver's counter: from every spot he can walk to, can he get away again?
func _ready() -> void:
	SaveGame.autosave_enabled = false
	var tide: Node = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(tide)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = tide
	while tide.here == null or not tide.here.built or not tide.here.folk.settled:
		await get_tree().process_frame
	var town: Node = tide.here
	town.set("_auto", true)
	var pip: TownWalker = town.pip
	var tol: Dictionary = town.folk.who("tolliver")
	var c: Vector3 = town.folk._counter
	var way: Vector3 = town.folk._counter_way
	print("counter ", c, " out ", way, " tolliver ", tol["pos"])
	# the walk up to the counter, from everywhere that can set it off
	var side := Vector3(way.z, 0, -way.x)
	town.set("_auto", false)
	var tried := 0
	var slow := []
	for u: float in [-9.0, -7.0, -5.5, -4.2, -3.0, -2.0, -1.2, 0.0, 1.2, 2.0, 3.0, 4.2, 5.5, 7.0, 9.0]:
		for v: float in [-2.5, -1.5, -0.5, 0.5, 1.1, 2.0, 4.0, 7.0]:
			var p := c + side * u + way * v
			if not town.ground.can_walk(Vector2(p.x, p.z)):
				continue
			town.put_pip(Vector2(p.x, p.z), p.y)
			for i in 3:
				await get_tree().physics_frame
			if not town.folk._open_to_counter(pip.position):
				continue
			tried += 1
			var started := pip.position
			var t0 := Engine.get_physics_frames()
			await town.folk._walk_up()
			var secs := (Engine.get_physics_frames() - t0) / 60.0
			var left := Vector2(town.folk._at_counter().x - pip.position.x, town.folk._at_counter().z - pip.position.z).length()
			if left > 0.5 or secs > 5.0:
				slow.append([u, v, started, pip.position, secs])
	print("walked up from %d spots, stuck on %d" % [tried, slow.size()])
	for s in slow:
		print(s)
	get_tree().quit()
