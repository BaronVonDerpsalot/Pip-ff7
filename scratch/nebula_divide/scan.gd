extends "res://scripts/towns/the_divide.gd"
## Where in The Divide a nebula pool of `--r` metres could lie: flat enough, dry, clear of ways, walls, trees and race.   godot --headless scratch/nebula_divide/scan.tscn -- --r=5

func _raise() -> void:
	await super()
	var r := 5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--r="):
			r = float(a.trim_prefix("--r="))
	var got: Array = []
	for z in range(8, int(ground.size.y) - 8, 2):
		for x in range(8, int(ground.size.x) - 8, 2):
			var p := Vector2(x, z)
			if ground.house_at(p, r + 2.0) >= 0 or ground.water_at(p) > -(r + 3.5) or ground.rocks.any(func(k: TownRock) -> bool: return k.inside(p) > -(r + 3.0)):
				continue
			var near := INF
			var which := ""
			for w in ground.ways:
				for i in (w["line"] as PackedVector2Array).size() - 1:
					var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, w["line"][i], w["line"][i + 1])) - float(w["w"]) * 0.5
					if d < near:
						near = d
						which = w["name"]
			if near < r + 1.2 or near > r + 9.0 or ground.space_at(p) >= 0:
				continue
			var lo := INF
			var hi := -INF
			for k in 16:
				var h := ground.height(p + Vector2.from_angle(k * TAU / 16.0) * (r + 1.0))
				lo = minf(lo, h)
				hi = maxf(hi, h)
			if hi - lo > 1.3:
				continue
			var trees := dressing.trees.filter(func(t: Vector2) -> bool: return t.distance_to(p) < r + 1.5).size()
			got.append([trees, hi - lo, p, which, near, ground.height(p)])
	got.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[1] < b[0] + b[1])
	var kept: Array[Vector2] = []
	for g: Array in got:
		if kept.any(func(k: Vector2) -> bool: return k.distance_to(g[2]) < 8.0):
			continue
		kept.append(g[2])
		print("SCAN %s by %s %.1f m  rise %.2f  trees %d  y %.2f" % [g[2], g[3], g[4], g[1], g[0], g[5]])
	print("SCAN warren %s" % [(folk._blocks["warren"]["node"] as Node3D).position])
	get_tree().quit()
