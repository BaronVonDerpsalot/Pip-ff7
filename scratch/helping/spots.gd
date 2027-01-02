extends Node3D
## Where somebody in trouble could stand in a district: godot --headless --path . res://scratch/helping/spots.tscn -- --town=reach --at=x,z,x,z
func _ready() -> void:
	var town := ""
	var at: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--town="): town = a.trim_prefix("--town=")
		if a.begins_with("--at="): at = a.trim_prefix("--at=").split(",")
	var t: Node3D = (load("res://scenes/grey/%s.tscn" % town) as PackedScene).instantiate()
	add_child(t)
	while not t.built: await get_tree().process_frame
	var g: TownGround = t.ground
	if OS.get_cmdline_user_args().has("--low"): t.set_tide("low", true)
	if OS.get_cmdline_user_args().has("--flat"):   # flat dry places beside a way, all over the map
		for x in range(20, int(g.size.x) - 20, 3):
			for z in range(20, int(g.size.y) - 20, 3):
				var c := Vector2(x, z)
				var h := g.height(c)
				var ok := h > g.level + 0.6 and g.house_at(c, 4.0) < 0
				for a in 12:
					if not ok: break
					for r: float in [2.0, 4.0]:
						var p := c + Vector2.from_angle(a * TAU / 12) * r
						ok = ok and absf(g.height(p) - h) < 0.35 and g.can_walk(p) and g.house_at(p, 1.0) < 0 and not g.ways.any(func(w: Dictionary) -> bool: return r < 3.0 and g.deck(w, p) > -INF)
				if ok and g.ways.any(func(w: Dictionary) -> bool:
					for a in 12:
						if g.deck(w, c + Vector2.from_angle(a * TAU / 12) * 6.0) > -INF: return true
					return false): print("  flat ", c, " %.1f" % h)
	for i in range(0, at.size(), 2):
		var c := Vector2(float(at[i]), float(at[i + 1]))
		var out := "%s: height %.1f stand %.1f house %d" % [c, g.height(c), g.stand(c), g.house_at(c, 1.5)]
		for w in g.ways:
			if g.deck(w, c, 0.5) > -INF: out += " on " + String(w["name"])
		print(out)
		if OS.get_cmdline_user_args().has("--heights"):
			for z in range(-10, 11, 2):
				var line := "   "
				for x in range(-12, 13, 2): line += "%6.1f" % g.stand(c + Vector2(x, z))
				print(line)
		# the free spots round it, a mark a metre: . open, # a house or a thing, ~ where he can't walk, = a way
		for z in range(-9, 10, 1):
			var row := ""
			for x in range(-12, 13):
				var p := c + Vector2(x, z)
				var way := g.ways.any(func(w: Dictionary) -> bool: return g.is_open(w) and g.deck(w, p) > -INF)
				row += "X" if x == 0 and z == 0 else "#" if g.house_at(p, 0.6) >= 0 else "=" if way else "." if g.can_walk(p) else "~"
			print("  ", row)
	get_tree().quit()
