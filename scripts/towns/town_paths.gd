class_name TownPaths
extends RefCounted
## The way on foot from anywhere to anywhere in a town from the map tool, for the trail on its map (TownGuide): a spot a metre wherever Pip can
## stand, joined to its neighbours where he can step between them, streets and boards before grass, mud last, and the ferry. It is worked out a
## little every frame (`work`), again whenever the tide or the gate has changed what can be walked, and the old one serves meanwhile.

const CLIMB := 0.75          ## metres up or down in one of walking: steps, not a quay wall
const GRASS := 1.15          ## how much longer than a street each kind of ground counts as: he runs as fast on it, so a street only wins a near thing
const MUD := 6.0
const OVER := 1.0            ## this far over what is under it, a deck is a floor of its own
const ENOUGH := 12.0         ## a trail that can't get closer than this to where it is going is no use
const BLOCK := 8.0           ## metres of town looked over for rails at once
const TILE := 8              ## metres a side of the bit done at once. A whole row across The Divide took 12 ms, every frame for eight seconds

var ground: TownGround
var town: Node3D              ## the district, for its solid rails: the plan the trail is made from has none of them
var made := 0                ## how many times it has been worked out
var _graph: AStar3D          ## the one in use
var _next: AStar3D           ## the one being made
var _key := []
var _making := []
var _level := INF
var _lies := Vector3.INF      ## where the district lay when this one was begun: moved half way, its rails would be looked for in the wrong place
var _bit := 0                ## tiles done
var _joining := false
var _wide := 0
var _high := 0
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, TownWalker.RAILS | TownWalker.EDGE)
var _box := PhysicsShapeQueryParameters3D.new()
var _railed := {}             ## block of the town -> has it any rails?


func _init(of: TownGround, in_town: Node3D = null) -> void:
	ground = of
	town = in_town
	var block := BoxShape3D.new()
	block.size = Vector3(BLOCK + 3.0, 40.0, BLOCK + 3.0)
	_box.shape = block
	_box.collision_mask = _ray.collision_mask
	_wide = int(ground.size.x) + 1
	_high = int(ground.size.y) + 1


func ready() -> bool:
	return _graph != null


## Gets on with it for `ms` milliseconds.
func work(ms: float) -> void:
	var still := is_equal_approx(ground.level, _level)   # the water is where it is going to be
	_level = ground.level
	var key := [ground.tide, ground.freed, snappedf(ground.level, 0.05)]
	if not still:
		return
	if _next == null:
		if key == _key:
			return
		_begin(key)
	elif key != _making or (town != null and town.position != _lies):
		_begin(key)
		return   # and a step later, when whatever is solid has come along
	var until := Time.get_ticks_usec() + int(ms * 1000.0)
	while _next != null and Time.get_ticks_usec() < until:
		if _joining:
			_join(_tile(_bit))
		else:
			_stand(_tile(_bit))
		_bit += 1
		if _bit < _tiles():
			continue
		_bit = 0
		if _joining:
			_ferry()
			_graph = _next
			_next = null
			_key = _making
			made += 1
		_joining = not _joining


func _begin(key: Array) -> void:
	_making = key
	_lies = town.position if town != null else Vector3.INF
	_next = AStar3D.new()
	_next.reserve_space(_wide * _high)
	_bit = 0
	_joining = false


func _tiles() -> int:
	return ceili(float(_wide) / TILE) * ceili(float(_high) / TILE)


func _tile(i: int) -> Rect2i:
	var across := ceili(float(_wide) / TILE)
	return Rect2i(i % across * TILE, i / across * TILE, TILE, TILE).intersection(Rect2i(0, 0, _wide, _high))


func _stand(tile: Rect2i) -> void:
	ground.lane_at(Vector2.ZERO)   # the first time, it is made from all the ways
	var all := ground.ways
	var box := Rect2(tile).grow(2.0)   # only those that come near: asking every one of them at every spot was most of the work
	ground.ways = all.filter(func(w: Dictionary) -> bool: return (w["box"] as Rect2).intersects(box))
	for z in range(tile.position.y, tile.end.y):
		for x in range(tile.position.x, tile.end.x):
			var p := Vector2(x, z)
			var low := ground.stand(p, -INF)
			if ground.can_walk(p, low):
				_next.add_point(x + z * _wide, Vector3(x, low, z), _slow(p, low))
			var high := ground.stand(p, INF)
			if high > low + OVER and ground.can_walk(p, high):
				_next.add_point(x + z * _wide + _wide * _high, Vector3(x, high, z), 1.0)
	ground.ways = all


func _slow(p: Vector2, y: float) -> float:
	if y > ground.height(p) + 0.12 or ground.lane_at(p) > -0.4:
		return 1.0
	return MUD if ground.soft(p) else GRASS


func _join(tile: Rect2i) -> void:
	for n in tile.get_area():
		var x := tile.position.x + n % tile.size.x
		var z := tile.position.y + n / tile.size.x
		for up in 2:
			var id := x + z * _wide + up * _wide * _high
			if not _next.has_point(id):
				continue
			var y := _next.get_point_position(id).y
			for to: Vector2i in [Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
				if x + to.x < 0 or x + to.x >= _wide or z + to.y >= _high:
					continue
				for there in 2:
					var other := x + to.x + (z + to.y) * _wide + there * _wide * _high
					if _next.has_point(other) and absf(_next.get_point_position(other).y - y) < CLIMB and not _shut(_next.get_point_position(id), _next.get_point_position(other)):
						_next.connect_points(id, other)


## A handrail or a fence between two spots, as wide as he is and at the height of his middle. Most of a town has none, so each block of it is
## asked once whether it is worth looking.
func _shut(a: Vector3, b: Vector3) -> bool:
	if town == null or not town.is_inside_tree():
		return false
	var space := town.get_world_3d().direct_space_state
	var at := town.global_transform
	var block := Vector3i(floori(a.x / BLOCK), floori(a.z / BLOCK), int(ground.freed))
	if not _railed.has(block):
		_box.transform = at * Transform3D(Basis.IDENTITY, Vector3((block.x + 0.5) * BLOCK, 10.0, (block.y + 0.5) * BLOCK))
		_railed[block] = not space.intersect_shape(_box, 1).is_empty()
	if not _railed[block]:
		return false
	var side := Vector3(a.z - b.z, 0, b.x - a.x).normalized() * TownWalker.WIDE
	for s: float in [0.0, -1.0, 1.0]:   # his middle too: a fence askew can pass between his two sides
		_ray.from = at * (a + Vector3.UP * 0.75 + side * s)
		_ray.to = at * (b + Vector3.UP * 0.75 + side * s)
		if not space.intersect_ray(_ray).is_empty():
			return true
	return false


func _ferry() -> void:
	var line: PackedVector2Array = ground.way("ferry").get("line", PackedVector2Array())
	if line.size() < 2 or _next.get_point_count() < 2:
		return
	var a := _next.get_closest_point(Vector3(line[0].x, TownGround.LAND, line[0].y))
	var b := _next.get_closest_point(Vector3(line[-1].x, TownGround.LAND, line[-1].y))
	if a != b:
		_next.connect_points(a, b)


## The way from a to b, on the map. Empty when there is none, or it isn't known yet.
func route(a: Vector3, b: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _graph == null or _graph.get_point_count() < 2:
		return out
	var path := _graph.get_point_path(_graph.get_closest_point(a), _graph.get_closest_point(b), true)
	if path.is_empty() or Vector2(path[-1].x - b.x, path[-1].z - b.z).length() > ENOUGH:
		return out
	var last := 0
	for i in path.size():
		var p := Vector2(path[i].x, path[i].z)
		if i % 3 == 0 or i == path.size() - 1 or p.distance_to(Vector2(path[i + 1].x, path[i + 1].z)) > 3.0 or p.distance_to(Vector2(path[i - 1].x, path[i - 1].z)) > 3.0 or _shut(path[last], path[i + 1]):
			out.append(p)   # every third will do, both ends of the ferry, and every corner of a rail
			last = i
	var goal := Vector2(b.x, b.z)
	var short := out[-1].distance_to(goal)
	if short < 3.0 or ground.can_walk(out[-1].lerp(goal, 0.5)):   # never a last stride out over the water
		out.append(goal)
	return out


## Which stretch of a route is the ferry ride, as the index of its first end, or -1.
func ferry_in(way: PackedVector2Array) -> int:
	var line: PackedVector2Array = ground.way("ferry").get("line", PackedVector2Array())
	if line.size() < 2:
		return -1
	for i in way.size() - 1:
		if way[i].distance_to(way[i + 1]) < 20.0:
			continue
		for ends: Array in [[line[0], line[-1]], [line[-1], line[0]]]:
			if way[i].distance_to(ends[0]) < 5.0 and way[i + 1].distance_to(ends[1]) < 5.0:
				return i
	return -1
