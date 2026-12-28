extends "res://scripts/towns/the_divide.gd"
## The walk-through fixes: rails, the raised gate, the mud and the balcony walkers.
##   godot --headless --fixed-fps 60 --path . res://scratch/divide_walk/probe.tscn
var _fails := 0


func _raise() -> void:
	await super()
	_go.call_deferred()


func _say(ok: bool, what: String) -> void:
	_fails += 0 if ok else 1
	print("PASS " if ok else "FAIL ", what)


## Walks `dir` for `secs` from where he is; returns how far he got.
func _push(dir: Vector2, secs: float) -> float:
	var from := Vector2(pip.position.x, pip.position.z)
	for i in int(secs * 60):
		await get_tree().physics_frame
		step(dir, 1.0 / 60.0)
	return from.distance_to(Vector2(pip.position.x, pip.position.z))


func _go() -> void:
	await _settle()
	set_physics_process(false)
	# the causeway's fences, from both sides, all the way along
	var w := ground.way("w0")
	var tried := 0
	var through := 0
	var s := 30.0
	while s < float(w["at"][-1]) - 8.0:
		var here: Dictionary = _boards._along(w, s)
		for side: float in [-1.0, 1.0]:
			var out: Vector2 = (here["side"] as Vector2) * side
			if ground.ways.any(func(o: Dictionary) -> bool: return o["id"] != "w0" and ground.deck(o, (here["p"] as Vector2) + out * 4.0) > -INF):
				continue
			put_pip(here["p"], float(here["y"]) + 0.5)
			await _push(out, 2.0)
			tried += 1
			if (here["p"] as Vector2).x > 2.0 and (Vector2(pip.position.x, pip.position.z) - (here["p"] as Vector2)).dot(out) > float(w["w"]) * 0.5:
				through += 1
				print("  through at s %.0f side %.0f: from %s to %s, y %.2f deck %.2f" % [s, side, (here["p"] as Vector2).round(), pip.position, pip.position.y, here["y"]])
		s += 4.0
	_say(tried > 15 and through == 0, "the causeway's fences stop him: %d of %d pushes got through" % [through, tried])
	# the raised gate, from either bank
	for i in 2:
		var h := _hinges[i]
		var dir: Vector2 = h["dir"]
		var worst := -INF
		for across: float in [-3.0, 0.0, 3.0]:
			var from: Vector2 = (h["foot"] as Vector2) - dir * 3.5 + Vector2(-dir.y, dir.x) * across
			put_pip(from, float(h["y"]) + 0.5)
			await _push(dir, 2.5)
			worst = maxf(worst, (Vector2(pip.position.x, pip.position.z) - (h["foot"] as Vector2)).dot(dir))
		_say(worst < -0.6, "the raised gate stops him at hinge %d: he gets to %.2f m of it" % [i, worst])
		put_pip((h["foot"] as Vector2) - dir * 2.0, float(h["y"]) + 0.5)
		_say(_near() in ["jammed", "quest"], "talking under it answers: '%s' (foot %s)" % [_offer(_near()), h["foot"]])
	# the mud, at low tide
	set_tide("low", true)
	await _settle()
	var cells: Dictionary = {}
	for x in range(0, int(ground.size.x)):
		for y in range(0, int(ground.size.y)):
			if ground.soft(Vector2(x, y)) and ground.house_at(Vector2(x, y), 0.6) < 0:
				cells[Vector2i(x, y)] = true
	_say(cells.size() > 500, "%d square metres of bare mud to cross at low tide" % cells.size())
	var start := Vector2(78, 145)
	_say(ground.soft(start), "the middle of the harbour is mud")
	put_pip(start)
	await _push(Vector2.ZERO, 0.5)
	var said := _said.text
	await _push(Vector2(1, 0), 1.0)
	var went := await _push(Vector2(1, 0), 4.0)
	_say(went > 0.8 and went < 2.8, "he crosses it, slowly: %.1f m in 4 s ('%s'), sunk %.2f" % [went, said, -(pip.look.get_child(0) as Node3D).position.y])
	# from every 12th metre of it, can he get back to firm ground?
	var seen := {}
	var queue: Array[Vector2i] = []
	for x in range(0, int(ground.size.x)):   # flood in from the firm shore, stepping only as he can
		for y in range(0, int(ground.size.y)):
			var p := Vector2i(x, y)
			if cells.has(p):
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var q: Vector2i = p + d
				if cells.has(q) and not seen.has(q) and ground.firm(Vector2(p)) and absf(ground.height(Vector2(p)) - ground.height(Vector2(q))) < 0.8:
					seen[q] = true
					queue.append(q)
	while not queue.is_empty():
		var p: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p + d
			if cells.has(q) and not seen.has(q) and absf(ground.height(Vector2(p)) - ground.height(Vector2(q))) < 0.8:
				seen[q] = true
				queue.append(q)
	_say(seen.size() == cells.size(), "no mud is a trap: %d of %d join firm ground" % [seen.size(), cells.size()])
	set_tide("high", true)
	await _settle()
	_say(not ground.soft(Vector2(pip.position.x, pip.position.z)) and ground.water_at(Vector2(pip.position.x, pip.position.z)) < 0.6, "the tide coming in puts him ashore")
	set_tide("mid", true)
	# the balcony walkers
	await _settle()
	var up: Array = folk.folk.filter(func(f: Dictionary) -> bool: return f.has("lo"))
	var stopped := {}
	var downstairs := false
	for i in 4000:
		folk.tick(0.1, cam, Vector3(-50, 0, -50))
		for k in up.size():
			if up[k].has("doing"):
				stopped[k] = true
			if (up[k]["body"] as Node3D).position.y < TownGround.LAND + 0.8:
				downstairs = true
	_say(up.size() >= 1 and stopped.size() == up.size(), "%d balcony walkers, and each has stopped to look out" % up.size())
	_say(downstairs, "and one has been down the stairs")
	print("PASS all" if _fails == 0 else "FAIL %d" % _fails)
	get_tree().quit()
