extends "res://scripts/wickwater_3d.gd"
## Can Pip walk from one place to another, with every house, prop and villager built? Flood-fills with the same `_free` his
## steps ask, so a "dead end" is settled by geometry and not by how clever a bot is (THE-239).
##   godot --headless --path . res://tools/ground_match/reach.tscn -- --nocap --from=0,-60 --to=53.6,-202.5 [--near=2.0]
## Prints the walk's length and how far the nearest point it reached is from the goal.

const CELL := 0.4


func _run_flags(_args: PackedStringArray) -> void:
	_walkable.call_deferred()


func _spot(prefix: String) -> Vector2:
	var parts := _arg_value(prefix).split(",")
	return Vector2(float(parts[0]), float(parts[1]))


func _walkable() -> void:
	var from := _spot("--from=")
	var to := _spot("--to=")
	var near := float(_arg_value("--near=")) if _arg_value("--near=") != "" else 2.0
	_auto = true
	_pip.position = Vector3((from.x + to.x) * 0.5, 0, (from.y + to.y) * 0.5)
	load_dist = from.distance_to(to) * 0.5 + 25.0
	unload_dist = load_dist + 100.0
	_update_stream(true)
	get_viewport().disable_3d = true
	var t0 := Time.get_ticks_msec()
	while (_building or not _queue.is_empty()) and Time.get_ticks_msec() - t0 < 140000:
		await get_tree().process_frame
	var waiting := _chunks.values().filter(func(ch: Dictionary) -> bool: return ch["state"] != "ready").size()
	if waiting > 0:
		print("FAIL  %d of %d pieces of the area never finished building, so the answer below may be wrong" % [waiting, _chunks.size()])
	for n: Dictionary in _active_npcs:
		if n["pos"] is Vector3 and Vector2(n["pos"].x, n["pos"].z).distance_to(to) < 15.0:
			print("  someone near the goal: %s at %.1f, %.1f" % [n.get("story", n.get("id", "villager")), n["pos"].x, n["pos"].z])
	var start := Vector2i((from / CELL).round())
	var came := {start: start}
	var todo: Array[Vector2i] = [start]
	var best := start
	var i := 0
	while i < todo.size():
		var c := todo[i]
		i += 1
		var p := Vector2(c) * CELL
		if p.distance_to(to) < Vector2(best).distance_to(to / CELL) * CELL:
			best = c
		if p.distance_to(to) < near:
			break
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if came.has(n) or (Vector2(n) * CELL).distance_to((from + to) * 0.5) > load_dist or not _free(Vector2(n) * CELL, p):
				continue
			came[n] = c
			todo.append(n)
	var off := (Vector2(best) * CELL).distance_to(to)
	var steps := 0
	var at := best
	while at != start:
		at = came[at]
		steps += 1
	print("%s  walked %.0f m, ended %.1f m from the goal at %s, %d spots reached" % ["PASS" if off < near else "FAIL", steps * CELL, off, Vector2(best) * CELL, came.size()])
	get_tree().quit(0 if off < near else 1)
