extends "res://scripts/towns/the_divide.gd"
## Can Pip get stuck on the rocks, or a kart hit one? (docs/recipes/town-scatter.md)
##   godot --headless --path . res://scratch/scatter/check.tscn -- [--only=rocks,low,mid,high,freed] [--bare: with nothing strewn]


func _scatter() -> Dictionary:
	return {} if "--bare" in OS.get_cmdline_user_args() else super()


func _raise() -> void:
	await super()
	_try.call_deferred()


func _here() -> Vector2:
	return Vector2(pip.position.x, pip.position.z)


func _push(way: Vector2, secs: float) -> void:
	for i in int(secs * 60.0):
		pip.walk(way, RUN, 1.0 / 60.0)


## Every road the map promises, run at this tide from the first bend of the town. (`--check=low` and the rest start on the causeway, where the
## greeters' own things stand in the way of that run.)
func _roads(state: Array) -> void:
	ground.freed = state[2]
	set_tide(state[1], true)
	await _settle()
	var from: Vector2 = ground.way("West Front")["line"][3]
	var f := _flood(from)
	var line := PackedStringArray()
	var ok := true
	for id: String in ground.data["walks"][state[0]]:
		var c := _close_to(f, ground.pin(id))
		var path := PackedVector2Array()
		while f["back"].has(c):
			path.append(Vector2(c.x, c.y))
			c = f["back"][c]
		path.reverse()
		put_pip(from)
		var t := _run_along(path) if not path.is_empty() else -1.0
		if t < 0.0 and not path.is_empty():   # what is in his way?
			for k in 8:
				var way := Vector2.from_angle(k * TAU / 8.0)
				var hit := pip.move_and_collide(Vector3(way.x, 0, way.y) * 0.4, true)
				if hit != null:
					print("  %s in the way: %s at %s" % [way.snappedf(0.1), (hit.get_collider() as Node).get_path(), hit.get_position()])
		ok = ok and t > 0.0
		line.append("%s %.0f s" % [id.trim_prefix("x"), t])
	print("%s %s: he runs every road from %s: %s" % ["PASS" if ok else "FAIL", state[0], from, ", ".join(line)])


func _try() -> void:
	set_process(false)
	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for state: Array in [["low", "low", false], ["mid", "mid", false], ["high", "high", false], ["freed", "high", true]]:
		if only == "" or state[0] in only.split(","):
			await _roads(state)
	if only != "" and not "rocks" in only.split(","):
		get_tree().quit()
		return
	var stuck := 0
	var over := 0
	var runs := 0
	for s in scatter.solids:
		var p := Vector2(s.x, s.y)
		for k in 6:
			var out := Vector2.from_angle(k * TAU / 6.0 + s.x)
			var from := p + out * (s.z + 1.6)
			if not ground.can_walk(from) or ground.house_at(from, 0.45) >= 0 or scatter._foot(from) == INF:
				continue
			put_pip(from)
			runs += 1
			_push(-out, 0.6)
			_push(-out.rotated(0.8), 0.5)
			_push(-out.rotated(-0.8), 0.5)
			if pip.position.y > scatter._foot(_here()) + 1.2:
				over += 1
			var at := _here()
			var best := 0.0   # can he leave again, some way or other?
			var was := pip.position
			for j in 8:
				pip.put(was)
				_push(Vector2.from_angle(j * TAU / 8.0), 0.5)
				best = maxf(best, _here().distance_to(at))
			if best < 1.0:
				stuck += 1
				print("  stuck at %s by the rock at %s" % [at, p])
	print("%s he always gets away from a rock: %d stuck of %d tries at %d rocks" % ["PASS" if stuck == 0 else "FAIL", stuck, runs, scatter.solids.size()])
	print("%s he doesn't climb them: %d" % ["PASS" if over == 0 else "FAIL", over])
	var track: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kart/divide.json"))
	var worst := INF
	var where := ""
	for q: Array in (track["points"] as Array) + (track["cut"]["points"] as Array):
		for s in scatter.solids:
			var d := Vector2(q[0], q[1]).distance_to(Vector2(s.x, s.y)) - s.z - float(q[3] if q.size() > 3 else 4.0) * 0.5
			if d < worst:
				worst = d
				where = str(s)
	print("%s nearest rock to the edge of the race: %.1f m, %s" % ["PASS" if worst > 1.0 else "FAIL", worst, where])
	get_tree().quit()
