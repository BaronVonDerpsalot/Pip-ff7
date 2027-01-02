extends Node
## Level or high places in the wilds near some others, clear of roads, districts and the wood (scratch): -- --at=name,x,y,reach,flat|top  (world metres; prints the same)
func _ready() -> void:
	var g := WildGround.whole()
	var holes: Array = g.spots.values().map(func(r: Rect2) -> Rect2: return r.grow(40.0))
	holes.append(Rect2(SwampWood.BOUNDS).grow(25.0))
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--at="): continue
		var w := a.trim_prefix("--at=").split(",")
		var mid := Vector2(float(w[1]), float(w[2])) - g.origin
		var best := INF; var where := Vector2.ZERO
		var reach := float(w[3]); var clear := float(w[5]) if w.size() > 5 else 6.0
		for dx in range(-int(reach), int(reach) + 1, 3):
			for dy in range(-int(reach), int(reach) + 1, 3):
				var p := mid + Vector2(dx, dy)
				if holes.any(func(r: Rect2) -> bool: return r.has_point(p)) or not g.firm(p) or g.height(p) < g.LEVELS["high"] + 1.0: continue
				var off := INF   # from any road
				for r: Dictionary in WildGround.roads():
					for i in range(1, (r["line"] as Array).size()):
						var a_ := Vector2(r["line"][i - 1][0], r["line"][i - 1][1]) - g.origin; var b_ := Vector2(r["line"][i][0], r["line"][i][1]) - g.origin
						off = minf(off, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a_, b_)))
				if off < (float(w[6]) if w.size() > 6 else 14.0): continue
				var h := g.height(p); var rough := 0.0; var over := 0.0
				for k in 12:
					var q := g.height(p + Vector2.from_angle(k * TAU / 12) * clear)
					rough = maxf(rough, absf(q - h))
					over += h - g.height(p + Vector2.from_angle(k * TAU / 12) * 40.0)
				var score := rough - (over / 12.0 * 0.6 if w[4] == "top" else 0.0)
				if score < best: best = score; where = p
		print("SPOT %s world %s wild %s height %.1f score %.2f rough" % [w[0], where + g.origin, where, g.height(where), best])
	get_tree().quit()
