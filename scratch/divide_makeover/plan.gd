extends "res://scripts/towns/the_divide.gd"
## For placing The Divide's people, headless: what each spot asked about is like.  -- x,z ...
func _ready() -> void:
	super()
	_auto = true
	folk.hurry()
	for a in OS.get_cmdline_user_args():
		var p := Vector2(float(a.get_slice(",", 0)), float(a.get_slice(",", 1)))
		var door := INF
		for d in _houses.doors: door = minf(door, Vector2(d["at"].x, d["at"].z).distance_to(p))
		var folk_near := INF
		for n in folk.folk:
			for s: Dictionary in n.get("stops", [{"at": n["pos"]}]): folk_near = minf(folk_near, Vector2(s["at"].x, s["at"].z).distance_to(p))
		print("SPOT %s walk %s house %d water %.2f h %.2f road %.1f free %s door %.1f folk %.1f" % [p, ground.can_walk(p), ground.house_at(p, 1.0), ground.water_at(p), ground.height(p), _houses._off_paths(p), folk._free(p), door, folk_near])
	for d in _houses.doors:
		if d["at"].x < 84 and d["at"].z > 160: print("DOOR ", d["at"], " ", d["out"], " ", d["house"].get_meta("model"))
	get_tree().quit()
