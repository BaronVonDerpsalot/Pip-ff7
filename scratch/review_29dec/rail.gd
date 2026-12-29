extends "res://scripts/towns/the_divide.gd"
func _raise() -> void:
	await super()
	for w: Dictionary in ground.ways:
		if w["id"] != "w0":
			continue
		print("kind ", w["kind"], " over ", w["over"], " up ", w["up"], " open ", w["open"], " len ", w["at"][-1], " w ", w["w"])
		var s := 0.0
		while s <= w["at"][-1]:
			var here: Dictionary = _boards._along(w, s)
			var line := "s %.0f at (%.1f, %.1f) y %.2f" % [s, here["p"].x, here["p"].y, here["y"]]
			for side: float in [-1.0, 1.0]:
				var p: Vector2 = here["p"] + here["side"] * side * (float(w["w"]) * 0.5 + 1.2)
				line += " | %.0f: (%.1f,%.1f) h %.2f water %.2f space %d" % [side, p.x, p.y, ground.height(p), ground.water_at(p), ground.space_at(p)]
			print(line)
			s += 3.0
	get_tree().quit()
