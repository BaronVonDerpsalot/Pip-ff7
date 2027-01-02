extends "res://scripts/towns/the_divide.gd"
## Where the puddles and the boats are, and how far the water is from a spot, each way.  -- x,z ...
func _ready() -> void:
	super()
	_auto = true
	folk.hurry()
	for c in find_children("*", "TownPuddles", true, false) + get_children().filter(func(n: Node) -> bool: return n is TownPuddles):
		for s in c.spots: print("PUDDLE ", s["at"].round(), " ", s["r"])
	for b in _houses._afloat: print("BOAT ", b.get_meta("model"), " ", b.position.round())
	var f: PackedVector2Array = ground.way("ferry")["line"]
	print("FERRY ", f[0], f[-1])
	for a in OS.get_cmdline_user_args():
		var p := Vector2(float(a.get_slice(",", 0)), float(a.get_slice(",", 1)))
		for l in ["low", "mid", "high"]:
			set_tide(l, true)
			var row := ""
			for k in 16:
				var far := 99.0
				for r in range(1, 40):
					if ground.water_at(p + Vector2.from_angle(k * TAU / 16.0) * r * 0.5) > 0.15: far = r * 0.5; break
				row += " %.1f" % far
			print("WATER ", p, " ", l, row)
	get_tree().quit()
