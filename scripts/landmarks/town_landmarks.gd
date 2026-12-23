class_name TownLandmarks
extends RefCounted
## Which square has which landmark, and where in it (THE-321). District3D calls `build` last, when everything a landmark must
## keep clear of is there. Reed Row's (washing_lane.gd) comes with the board's own posts instead; the Steam Baths have their steam.

const ROAD := 3.0              ## metres each side of the middle of a road that stay open
const PIPES_AT: Array[float] = [-107.0, 75.0, 171.0]   ## degrees; the gap between roads each of these falls in gets a rank


static func has(square: String) -> bool:
	return square in ["A", "BG.c", "OC.c", "CH.c"]


static func build(host: Node3D, square: String, c: Vector2, r: float, dirs: Array[float]) -> void:
	match square:
		"A":
			_one(host, LanternTree.new(), c, dirs, -50.0, r * 0.6, 1.3)
		"BG.c":
			_one(host, Maypole.new(), c, dirs, -22.0, r * 0.88, Maypole.FOOT_R + 0.2)
		"OC.c":
			_pipes(host, c, r, dirs)
		"CH.c":
			_flags(host, c, r, dirs)


## One thing on the free ground nearest to where it is wanted.
static func _one(host: Node3D, what: Landmark, c: Vector2, dirs: Array[float], angle: float, out: float, room: float) -> void:
	var want := c + Vector2.from_angle(deg_to_rad(angle)) * out
	var best := Vector2.INF
	for i in 48:
		for k in 7:
			var p := c + Vector2.from_angle(TAU * i / 48.0) * (out + (k - 3) * 1.0)
			if p.distance_to(want) < best.distance_to(want) and _off_roads(p, c, dirs, room) and host._room_for(p, room):
				best = p
	if best == Vector2.INF:
		push_warning("No room for the landmark %s" % what.get_script().resource_path)
		what.free()
		return
	what.stand(host, Vector3(best.x, 0, best.y), atan2(c.x - best.x, c.y - best.y))


static func _off_roads(p: Vector2, c: Vector2, dirs: Array[float], room: float) -> bool:
	for d in dirs:
		var way := Vector2.from_angle(d)
		if (p - c).dot(way) > 0.0 and absf((p - c).cross(way)) < room + ROAD:
			return false
	return true


## Three ranks of pipes spread round the courtyard's rim, facing the pond, each the widest that fits between its two roads.
static func _pipes(host: Node3D, c: Vector2, r: float, dirs: Array[float]) -> void:
	var roads := dirs.duplicate()
	roads.sort()
	for g in roads.size():
		var gap := fposmod(roads[(g + 1) % roads.size()] - roads[g], TAU)
		if not PIPES_AT.any(func(a: float) -> bool: return fposmod(deg_to_rad(a) - roads[g], TAU) < gap):
			continue
		for n: int in [9, 7, 5]:
			var rank := OrganPipes.new(n)
			var at := Vector2.INF
			var turn := 0.0
			for i in 13:
				var angle: float = roads[g] + gap * (0.5 + 0.035 * ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0))
				var p := c + Vector2.from_angle(angle) * (r - 1.6)
				turn = atan2(c.x - p.x, c.y - p.y)
				var clear := true
				for s: Vector3 in rank.solids():
					var q := Basis(Vector3.UP, turn) * Vector3(s.x, 0, s.y)
					var foot := p + Vector2(q.x, q.z)
					clear = clear and _off_roads(foot, c, dirs, s.z) and host._room_for(foot, s.z - 0.3)
				if clear:
					at = p
					break
			if at != Vector2.INF:
				rank.stand(host, Vector3(at.x, 0, at.y), turn)
				break
			rank.free()


## A pole each side of every road out, where there is room for it.
static func _flags(host: Node3D, c: Vector2, r: float, dirs: Array[float]) -> void:
	var poles: Array[Vector3] = []
	for d in dirs:
		var way := Vector2.from_angle(d)
		for side: float in [-1.0, 1.0]:
			for wide: float in [4.4, 5.2, 6.2]:
				var p := way * (r - 1.8) + way.orthogonal() * side * wide
				if _off_roads(p, Vector2.ZERO, dirs, 0.4) and host._room_for(c + p, 0.4) \
						and poles.all(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(p) > 3.0):
					poles.append(Vector3(p.x, p.y, atan2(-way.x, -way.y)))
					break
	HallFlags.new(poles).stand(host, Vector3(c.x, 0, c.y))
