class_name WildRoads
extends RefCounted
## The roads between Tidesend's districts, for finding the way along them: every way out of a district, and the roads over the wild country from one
## to another (data/town_maps/world_ground.json), in the world's metres. The two low ones are only there while the tide is out.

const DRY := -0.35           ## the water is under a low road when it stands lower than this
const JUNCTION := 4.0        ## metres apart at which two roads meet

static var _net: AStar2D
static var _exits := {}      ## district -> {exit: its point}
static var _low: Array[int] = []
static var _of := {}         ## point of a road -> which road


static func _lay() -> void:
	if _net != null:
		return
	var net := AStar2D.new()
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	for j: Dictionary in maps["joins"]:
		var ends: Array[int] = []
		for end: Array in [j["a"], j["b"]]:
			for p: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % end[0])) as Dictionary)["pins"]:
				if p["id"] == end[1]:
					var id := net.get_point_count()
					net.add_point(id, WildGround.corner(end[0]) + Vector2(p["x"], p["y"]))
					(_exits.get_or_add(end[0], {}) as Dictionary)[end[1]] = id
					ends.append(id)
		if net.get_point_position(ends[0]).distance_to(net.get_point_position(ends[1])) < TownGround.MARGIN * 2.0 + 8.0:   # one runs straight into the other
			net.connect_points(ends[0], ends[1])
	for id: String in _exits:
		var all: Array = (_exits[id] as Dictionary).values()
		for i in all.size():
			for k in i:
				net.connect_points(all[i], all[k])
	var doors: Array = range(net.get_point_count())
	var over := {}
	for r: Dictionary in WildGround.roads():
		var last := -1
		var line: Array = r["line"]
		for i in line.size():
			var at := Vector2(line[i][0], line[i][1])
			var id := net.get_point_count()
			if i > 0 and i < line.size() - 1:
				for other: int in _of:   # a crossroads, but not a bridge over the other
					if _of[other] != r["name"] and not over.has(other) and not _on_bridge(r, i) and net.get_point_position(other).distance_to(at) < JUNCTION:
						net.add_point(id, at)
						net.connect_points(id, other)
						break
			net.add_point(id, at)
			_of[id] = r["name"]
			if _on_bridge(r, i):
				over[id] = true
			if r["low"]:
				_low.append(id)
			if last >= 0:
				net.connect_points(last, id)
			if i == 0 or i == line.size() - 1:
				for door: int in doors:
					if net.get_point_position(door).distance_to(at) < TownGround.MARGIN + 4.0:
						net.connect_points(door, id)
			last = id
	_net = net


static func _on_bridge(r: Dictionary, i: int) -> bool:
	return r.has("bridge") and i >= int(r["bridge"][0]) and i <= int(r["bridge"][1])


static func _tide(level: float) -> void:
	_lay()
	for id in _low:
		_net.set_point_disabled(id, level > DRY)


static func _long(path: PackedVector2Array) -> float:
	var far := 0.0
	for i in range(1, path.size()):
		far += path[i].distance_to(path[i - 1])
	return far


## The shortest way by road from one point of the net to any way into `there`, or nothing.
static func _way(from: int, there: String) -> PackedVector2Array:
	var best := PackedVector2Array()
	for door: int in (_exits.get(there, {}) as Dictionary).values():
		var path := _net.get_point_path(from, door)
		if not path.is_empty() and (best.is_empty() or _long(path) < _long(best)):
			best = path
	return best


## The ways out of `here` that lead to `there`, the shortest first.
static func exits_towards(here: String, there: String, level := 0.0) -> Array[String]:
	_tide(level)
	var mine: Dictionary = _exits.get(here, {})
	var found: Array[Array] = []
	for exit: String in mine:
		for other: String in mine:   # straight out, not back through the district and out by another
			_net.set_point_disabled(mine[other], other != exit)
		var path := _way(mine[exit], there)
		if not path.is_empty():
			found.append([_long(path), exit])
	for exit: String in mine:
		_net.set_point_disabled(mine[exit], false)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[String] = []
	for f in found:
		out.append(f[1])
	return out


## How long the road from `here` to `there` would be at low tide, when the low roads are dry and the one there is now is over twice as long; else 0.
static func shorter_when_dry(here: String, there: String, level: float) -> float:
	var now := _shortest(here, there, level)
	var dry := _shortest(here, there, float(TownGround.LEVELS["low"]))
	return dry if dry < INF and dry * 2.0 < now else 0.0


static func _shortest(here: String, there: String, level: float) -> float:
	var ways := exits_towards(here, there, level)
	return INF if ways.is_empty() else _long(_way(_exits[here][ways[0]], there))


## Every district, the nearest by road first, with `here` before them all.
static func order_from(here: String) -> Array[String]:
	_tide(TownGround.LEVELS["low"])
	var far := {}
	for id: String in _exits:
		if id != here:
			far[id] = INF
			for exit: int in (_exits.get(here, {}) as Dictionary).values():
				far[id] = minf(far[id], _long(_way(exit, id)))
	var out: Array[String] = []
	out.assign(far.keys())
	out.sort_custom(func(a: String, b: String) -> bool: return far[a] < far[b])
	if _exits.has(here):
		out.push_front(here)
	return out


## The way from anywhere out in the wild to `there`: to the nearest road, and along it to where the district begins.
static func trail(from: Vector2, there: String, level: float) -> PackedVector2Array:
	_tide(level)
	var near := _net.get_closest_point(from)
	var out := _way(near, there) if near >= 0 else PackedVector2Array()
	if out.is_empty():
		return out
	if out.size() > 1 and Geometry2D.get_closest_point_to_segment(from, out[0], out[1]).distance_to(from) < out[0].distance_to(from) - 0.1:
		out.remove_at(0)   # he is past it already
	out.insert(0, from)
	return out
