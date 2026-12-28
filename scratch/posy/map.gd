extends Node
func _ready() -> void:
	var g := TownGround.read("divide")
	for w in g.ways: print(w.get("id"), " ", w.get("name"), " ", w.get("kind"), " half ", w.get("half"), " ", w["line"][0], w["line"][-1])
	for y in range(196, 246, 1):
		var s := "%3d " % y
		for x in range(2, 84, 1):
			var p := Vector2(x, y)
			var c := "."
			if g.house_at(p) >= 0: c = "H"
			elif g.lane_at(p) < 0.0: c = "="
			else:
				var h := g.height(p)
				c = "~" if h < -1.5 else "m" if h < -0.3 else "s" if h < 1.0 else "."
			s += c
		print(s)
	for y in range(200, 244, 4):
		var s := "%3d " % y
		for x in range(4, 84, 4): s += "%6.2f" % g.height(Vector2(x, y))
		print(s)
	print("levels ", TownGround.LEVELS, " land ", TownGround.LAND, " lift ", TownGround.LIFT)
	get_tree().quit()
