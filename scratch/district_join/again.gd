extends Node
## Builds The Divide over and over while Pip walks up to it from the middle of the Strand road, and says where it had got to if one build never ends.
## godot --headless --path . res://scratch/district_join/again.tscn -- --check-again   (about a minute; anything that starts with --check keeps the foes away)


func _ready() -> void:
	GameState.towns["tidesend"] = {"at": "strand_road"}
	var place := (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate() as Node3D
	place.set("_probe", true)
	add_child(place)
	var bad := 0
	for n in 14:
		var here: Node3D = place.get("here")
		var g: TownGround = here.get("ground")
		if n % 3 == 2:   # a second Tidesend for a moment, as the check makes when it loads a save
			var other := (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate() as Node3D
			other.set("_probe", true)
			add_child(other)
			other.free()
		here.call("put_pip", (here.call("clearings") as Array)[1]["at"] + Vector2(26, 0))
		await _until(func() -> bool: return place.get("next") == null, 5.0)
		if n % 2 == 0:   # with the last one all gone, and with it still being taken down
			await _until(func() -> bool: return get_tree().get_node_count() < 1200, 10.0)
		here.call("put_pip", g.pin("xDivide") + Vector2(30, -2))
		var t0 := Time.get_ticks_msec()
		var done: bool = await _until(func() -> bool: return place.get("ready_next"), 45.0)
		var next: Node3D = place.get("next")
		print("%s %d: %.1f s, here %s, next %s" % ["ok" if done else "STUCK", n, (Time.get_ticks_msec() - t0) / 1000.0, place.get("here_id"), place.get("next_id")])
		if not done:
			bad += 1
			print("  load %d, held %s, next %s, built %s, task %s, children %s" % [ResourceLoader.load_threaded_get_status("res://scenes/grey/the_divide.tscn"), here.get("held"), next, next.get("built") if next != null else null, next.get("_task") if next != null else null, next.get_child_count() if next != null else -1])
			break
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(bad)


func _until(done: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call():
		await get_tree().physics_frame
		if not is_inside_tree() or Time.get_ticks_msec() - t0 > secs * 1000.0:
			return false
	return true
