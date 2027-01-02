extends "res://scripts/towns/the_divide.gd"
## Every level, dry, empty patch of ground beside a path, for props: pipe it through find.py to drop the ones on the kart lap.
func _ready() -> void:
	super()
	_auto = true
	folk.hurry()
	for x in range(20, 200, 2):
		for z in range(120, 226, 2):
			var p := Vector2(x, z)
			var road: float = _houses._off_paths(p)
			if road < 1.0 or road > 6.0: continue
			var ok := true
			var lo := INF
			var hi := -INF
			for k in 9:
				var q := p + (Vector2.from_angle(k * TAU / 8.0) * 2.0 if k < 8 else Vector2.ZERO)
				if not ground.can_walk(q) or ground.house_at(q, 1.2) >= 0 or ground.water_at(q) > -0.3: ok = false; break
				lo = minf(lo, ground.height(q)); hi = maxf(hi, ground.height(q))
			if not ok or hi - lo > 0.35: continue
			var folk_near := INF
			for n in folk.folk:
				if not n.has("stops"): continue
				for s: Dictionary in n["stops"]: folk_near = minf(folk_near, Vector2(s["at"].x, s["at"].z).distance_to(p))
			if folk_near < 5.0: continue
			var door := INF
			for d in _houses.doors: door = minf(door, Vector2(d["at"].x, d["at"].z).distance_to(p))
			var wet := INF
			for r in range(1, 14):
				for k in 12:
					if ground.water_at(p + Vector2.from_angle(k * TAU / 12.0) * r) > 0.1: wet = minf(wet, r)
			print("PATCH %d %d road %.1f slope %.2f door %.1f folk %.1f water %s" % [x, z, road, hi - lo, door, folk_near, wet])
	get_tree().quit()
