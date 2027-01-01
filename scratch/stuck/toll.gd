extends Node
## Pip comes up the causeway as a player would: where does Mr Tolliver's talk start, and does he walk up?
func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(town)
	while town.get("here") == null or not town.here.built or town.here.folk == null:
		await get_tree().process_frame
	var here: Node3D = town.here
	var folk: Variant = here.folk
	folk.set("_arrived", true)
	var pip: TownWalker = here.pip
	for route: Array in [[Vector2(22, 230), Vector2(29.7, 216.4), Vector2(34.4, 205.6), Vector2(38.2, 196.7), Vector2(39.5, 192), Vector2(55, 192)], [Vector2(60, 200), Vector2(45, 200)]]:
		folk.heard.erase("dv_tolliver_gate")
		folk.set("talking", false)
		here.put_pip(route[0])
		for i in 20:
			await get_tree().physics_frame
		var k := 1
		var t := 0
		while k < route.size() and t < 2000 and not folk.talking:
			var gap: Vector2 = route[k] - Vector2(pip.position.x, pip.position.z)
			if gap.length() < 0.4:
				k += 1
				continue
			pip.walk(gap, 6.9, 1.0 / 60.0)
			await get_tree().physics_frame
			t += 1
		print("route ", route[0], ": talk starts at ", pip.position, " talking ", folk.talking)
		for i in 360:
			await get_tree().physics_frame
		print("   after 6 s he is at ", pip.position, ", counter spot ", folk._at_counter(), " walking ", folk.walking_him)
	get_tree().quit()
