class_name TownGround
extends RefCounted
## The ground of a town drawn on the map tool (docs/recipes/town-map.md): land, water of any shape, mud, hills, and ways and
## open spaces of any shape on top. One place answers how high the ground is and where Pip may walk, at any tide.
## Reads data/town_maps/<id>.json, which tools/town_map/bake.js writes. Metres; x east, z south, as on the map.

const LAND := 1.4            ## how high the town stands over the middle tide
const LEVELS := {"low": -0.9, "mid": 0.0, "high": 0.75}
const BED := -2.6
const MUD := -0.35           ## bare at low tide, under water at the others
const BANK := 0.7            ## how steeply the shore drops, metres a metre
const HILL_RUN := 18.0       ## a hill takes this many metres to reach its height
const MARGIN := 28           ## land drawn beyond the map's edge
const FLOAT := 0.3           ## a floating path rides this far over the water
const RAMP := 6.0            ## and takes this long to come up to the land at each end
const OUT := 24.0            ## a road out is drawn this far past the map's edge
const STOP := 12.0          ## how far short of the edge a road that leads nowhere is stopped (_stop),
const STOP_DEEP := 1.6      ## and how far the thing in the way reaches to each side of its middle
const LIFT := 0.06           ## paving stands this far proud of the ground
const END := 3.0             ## and none for this far at each end, to walk on from the side
const RAIL := 0.7            ## a raised path has rails this high
const WET := 0.6             ## Pip may stand this far over the shoreline
const TILE := 32             ## metres a side of one solid piece of the ground

const BEACH := 0.052         ## how gently a beach goes down, metres a metre: 44 m from the top of it to the low tide's edge
const FLATS := -0.7          ## and how low it gets: all of a beach as drawn is bare at low tide
const APRON := 6.0           ## the sand goes on this far past its edge, under the low tide: shallows to paddle in
const PADDLE := 0.25         ## he may walk this deep in the sea on a beach

## Height a map gives its streets, squares and hills (docs/recipes/town-land.md, "Up and down").
const SHELF := 9.0           ## a graded street with houses is level this far out from its edge, for them to stand on; one with none, KERB
const KERB := 1.0
const FALL := 4.0            ## and is back to the ground's own height this many metres further on
const SHEER := 5.0           ## how steeply the bed drops beside a quay wall (`sheer` on a water or mud shape), metres a metre

const RIM := 0.3             ## a pond's bank stands this far over its water, whatever the ground was,
const RIM_RUN := 6.0         ## and is back to the ground's own height after this many metres
const NEBULA_DEEP := 0.19    ## a nebula pool comes up to his knees,
const NEBULA_RUN := 3.0      ## and the ground is its own height again this far from it
const STILL_BED := -1.0      ## how deep still water gets under its own surface

const HEM: Array[Vector2] = [Vector2(0.12, 0.05), Vector2(0.42, 0.4), Vector2(0.7, 1.0)]   ## how the drawn ground goes down past its edge (_hem)
const HALF := 5.0            ## metres from the middle of a road out to its sides, past the map's edge

var data: Dictionary
var size: Vector2
var tide := "mid"
var freed := false           ## the Jammed Gate, down and walkable
var level := 0.0             ## where the water is now; moves between LEVELS
var ways: Array[Dictionary] = []
var spaces: Array[Dictionary] = []
var pins: Array[Dictionary] = []
var stops: Array[Dictionary] = []   ## what stands in the way of a road out that leads nowhere yet: {id, a, b, y, says}, from a to b across it
var houses: Array[Dictionary] = []   ## {c, w, d, a, h, name}
var mown: Array[Vector3] = []        ## x, z and a radius: where somebody stands or sells, and no grass grows over it. Set before the town is raised
var joins: Array[Dictionary] = []    ## the ways through to other districts: {exit, half, at, out, along, z}
var _nx := 0
var _nz := 0
var _height := PackedFloat32Array()
var _drawn: PackedFloat32Array   # _under_ways
var _water := PackedFloat32Array()   ## metres inside the water; negative on land
var _isle := PackedFloat32Array()
var _mud := PackedFloat32Array()      ## how much each spot is mud
var _sand := PackedFloat32Array()     ## metres inside a beach; negative off it. Empty where a town has none
var rocks: Array[TownRock] = []      ## cliffs, and the caves in them (docs/recipes/town-land.md)
var ponds: Array[Dictionary] = []    ## water the tide never reaches: {id, name, line, h}, and {to, half} for a stream
var _pond := PackedFloat32Array()    ## metres inside still water; negative outside it. Empty where a town has none
var _still := PackedFloat32Array()   ## and how high that water stands
var nebulas: Array[Dictionary] = []  ## nebula pools (docs/recipes/nebula-pools.md): {id, name, line, mid, reach, y}. Shallow, so he walks in them: `water_at` leaves them out
var _nebula := PackedFloat32Array()  ## metres inside one; negative outside. Empty where a town has none
var graded := false                   ## its streets and squares have heights of their own (_grade)
var _wall := PackedFloat32Array()    ## metres inside water with quay walls; negative outside it. Empty where a town has none
var ways_before: Array[Dictionary] = []   ## the ways that aren't marked "late"
var _was := []                       ## _water and _isle before the shapes marked "late"
var _lane := PackedFloat32Array()    ## metres inside the nearest street; negative off it. Worked out when first asked for
var gravel: Array[Vector3] = []      ## patches of it: x, z and radius (TownScatter)
var _gravel := PackedFloat32Array()  ## metres inside a patch; negative off it. Empty where a town has none
var _bins := {}


## `through`: the exits that lead into another district here and now, each {exit}. The rest stop at the map's edge.
## `at`: where its corner is in the world, if it is one of the districts on the one map (WildGround): past its edge it is then the wild's ground.
static func read(id: String, through: Array = [], at := Vector2.INF) -> TownGround:
	var g := TownGround.new()
	g._through = through
	g.lies_at = at
	g._take(JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id)) as Dictionary)
	return g


var _through: Array = []
var lies_at := Vector2.INF   ## where its corner is in the world, on the one map; INF for a map that stands alone


## Which side of the map each way through is on.
func _find_joins(d: Dictionary) -> void:
	for t: Dictionary in _through:
		for p: Dictionary in d["pins"]:
			if p["id"] == t["exit"]:
				var at := Vector2(p["x"], p["y"])
				var out := Vector2.LEFT
				var near := at.x
				for side: Array in [[size.x - at.x, Vector2.RIGHT], [at.y, Vector2.UP], [size.y - at.y, Vector2.DOWN]]:
					if side[0] < near:
						near = side[0]
						out = side[1]
				var j := {"half": HALF}.merged(t, true)
				j["at"] = at + out * near
				j["out"] = out
				j["z"] = float(p.get("z", 0.0))   # how high over the town the road is where it leaves the map
				j["along"] = out.orthogonal()
				joins.append(j)


func join(exit: String) -> Dictionary:
	for j in joins:
		if j["exit"] == exit:
			return j
	return {}


## Metres past the map's edge on the way through, and metres to the side of its middle.
static func into(j: Dictionary, p: Vector2) -> Vector2:
	var d: Vector2 = p - (j["at"] as Vector2)
	return Vector2(d.dot(j["out"]), absf(d.dot(j["along"])))


## The way through p is on, past the map's edge and between the banks, or {}.
func passing(p: Vector2) -> Dictionary:
	for j in joins:
		var d := into(j, p)
		if d.x > -0.5 and d.x < MARGIN + 4.0 and d.y < float(j["half"]) + 0.6:
			return j
	return {}


## Brings the ground to the height of the streets and squares that have one of their own (`z` on a way, `h` on a space). Between two, the nearer
## says; where one goes out over the water it is filled in under it, as a wall.
func _grade() -> void:
	var off := PackedFloat32Array()    ## metres outside the nearest one's edge
	off.resize(_nx * _nz)
	off.fill(INF)
	var to := off.duplicate()
	var shelf := off.duplicate()
	for s in spaces:
		if float(s["h"]) == 0.0:
			continue
		var f := _blank()
		_stamp(f, s["line"], 0.0, SHELF + FALL)
		for i in f.size():
			if f[i] > -SHELF - FALL and -f[i] < off[i]:
				off[i] = -f[i]
				to[i] = LAND + float(s["h"])
				shelf[i] = KERB
	for w in ways:
		if not w.has("z") or w["open"] != "":   # one that comes and goes with the tide lies on the ground as it is
			continue
		var line: PackedVector2Array = w["line"]
		var half := float(w["w"]) * 0.5
		var flat: float = w["shelf"]
		var reach := half + flat + FALL
		for k in line.size() - 1:
			var a := line[k]
			var b := line[k + 1]
			for z in range(maxi(0, floori(minf(a.y, b.y) - reach) + MARGIN), mini(_nz, ceili(maxf(a.y, b.y) + reach) + MARGIN + 1)):
				for x in range(maxi(0, floori(minf(a.x, b.x) - reach) + MARGIN), mini(_nx, ceili(maxf(a.x, b.x) + reach) + MARGIN + 1)):
					var p := Vector2(x - MARGIN, z - MARGIN)
					var q := Geometry2D.get_closest_point_to_segment(p, a, b)
					var d := p.distance_to(q) - half
					var i := z * _nx + x
					if d < off[i] and d < flat + FALL:
						off[i] = d
						to[i] = LAND + lerpf(w["z"][k], w["z"][k + 1], a.distance_to(q) / maxf(a.distance_to(b), 0.001))
						shelf[i] = flat if w["kind"] == "street" else -INF
	for i in off.size():
		if off[i] == INF or shelf[i] == -INF:   # a bridge has a height, and leaves the ground alone
			continue
		var wet := _water[i] > 0.0
		var out := off[i] - (KERB if wet else shelf[i])
		if out >= FALL:
			continue
		if wet and out < 1.0:
			_water[i] = -1.0
		_height[i] = lerpf(to[i], _height[i], smoothstep(0.0, FALL, out))


## A path over the mud climbs to a raised street on a bank of its own, no steeper than one in three.
func _bank_up(w: Dictionary) -> void:
	var line: PackedVector2Array = w["line"]
	var z := _profile(w)
	for k in line.size() - 1:
		var box := _box(PackedVector2Array([line[k], line[k + 1]]), float(w["w"]) * 0.5 + 0.5 + FALL)
		for y in range(maxi(0, floori(box.position.y) + MARGIN), mini(_nz, ceili(box.end.y) + MARGIN + 1)):
			for x in range(maxi(0, floori(box.position.x) + MARGIN), mini(_nx, ceili(box.end.x) + MARGIN + 1)):
				var p := Vector2(x - MARGIN, y - MARGIN)
				var q := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])
				var out := p.distance_to(q) - float(w["w"]) * 0.5 - 0.5
				if out < FALL:
					var top := lerpf(z[k], z[k + 1], line[k].distance_to(q) / maxf(line[k].distance_to(line[k + 1]), 0.001))
					var i := y * _nx + x
					_height[i] = maxf(_height[i], lerpf(top, MUD, smoothstep(0.0, FALL, out)))
	for k in z.size():
		z[k] -= LAND
	w["z"] = z


## The hills round the map, cut down to a road between two banks. At the seam it is the same whichever side it is seen from.
## Past the map's edge the ground turns into the wild's within MERGE metres, and at the end of what is drawn it is the wild's exactly. A road out
## runs level across, from the height it leaves the map at.
func _join_the_wild() -> void:
	const MERGE := 16.0
	var roads := joins.filter(func(j: Dictionary) -> bool:
		return ways.any(func(w: Dictionary) -> bool: return w["kind"] == "street" and minf((w["line"] as PackedVector2Array)[0].distance_to(j["at"]), (w["line"] as PackedVector2Array)[-1].distance_to(j["at"])) < MARGIN + 3.0))
	for z in _nz:
		for x in _nx:
			var p := Vector2(x - MARGIN, z - MARGIN)
			var out := maxf(maxf(-p.x, p.x - size.x), maxf(-p.y, p.y - size.y))
			if out <= 0.0:
				continue
			var i := z * _nx + x
			var wild := WildGround.world_height(lies_at + p)
			var y := lerpf(_height[i], wild, smoothstep(0.0, MERGE, out))
			for j: Dictionary in roads:
				var d := into(j, p)
				var near := 1.0 - smoothstep(float(j["half"]), float(j["half"]) + 9.0, d.y)
				if d.x > 0.0 and near > 0.0:
					var there := WildGround.world_height(lies_at + (j["at"] as Vector2) + (j["out"] as Vector2) * MARGIN)
					y = lerpf(y, lerpf(LAND + float(j["z"]), there, d.x / MARGIN), near * (1.0 - smoothstep(MARGIN - 9.0, MARGIN, d.x)))
			_height[i] = y
			if out > 1.0:
				_water[i] = (WildGround.SHORE - y) / BANK


## Past its edge, on the one map: the wild's rules hold there.
func outside(p: Vector2) -> bool:
	return lies_at != Vector2.INF and (p.x < 0.0 or p.y < 0.0 or p.x > size.x or p.y > size.y)


func _take(d: Dictionary) -> void:
	data = d
	size = Vector2(d["size"][0], d["size"][1])
	_find_joins(d)
	graded = (d["ways"] as Array).any(func(w: Dictionary) -> bool: return w.has("z"))
	_nx = int(size.x) + MARGIN * 2 + 1
	_nz = int(size.y) + MARGIN * 2 + 1
	_water = _blank()
	_isle = _blank()
	_mud = _blank()
	var beach := (d["shapes"] as Array).any(func(s: Dictionary) -> bool: return s["layer"] == "sand")
	if beach:
		_sand = _blank()
	var high: Array[Array] = []   ## [height, metres it takes to get there, how far inside each spot is]
	var sheer := (d["shapes"] as Array).any(func(s: Dictionary) -> bool: return s.get("sheer", false))
	if sheer:
		_wall = _blank()
	for s: Dictionary in d["shapes"]:
		var line := _points(s["line"])
		if s.get("late", false) and _was.is_empty():   # whatever was placed by the shapes before these stays where it was
			for w: Dictionary in d["ways"]:
				if w["kind"] == "creek":
					_stamp(_water, _points(w["line"]), float(w["w"]) * 0.5, 8.0)
			_was = [_water.duplicate(), _isle.duplicate()]
		if s.get("sheer", false):
			_stamp(_wall, line, 0.0, 5.0)
		match String(s["layer"]):
			"water": _stamp(_water, line, 0.0, 42.0 if beach else 8.0)   # a beach goes down by how far out it is
			"sand": _stamp(_sand, line, 0.0, APRON + 4.0)
			"mud": _stamp(_mud, line, 0.0, 4.0)
			"land": _stamp(_isle, line, 0.0, 4.0)
			"high":
				var f := _blank()
				var run := float(s.get("run", HILL_RUN))
				_stamp(f, line, 0.0, run + 2.0)
				var like := high.filter(func(e: Array) -> bool: return e[0] == float(s["h"]) and e[1] == run)
				if like.is_empty():
					high.append([float(s["h"]), run, f])
				else:
					like[0][2] = _most(like[0][2], f)
			"pond": ponds.append({"id": s["id"], "name": s["name"], "line": line, "h": float(s["h"])})
			"nebula": nebulas.append({"id": s["id"], "name": s["name"], "line": line})
			"cliff": rocks.append(TownRock.new(self, s))
			"space": spaces.append({"id": s["id"], "name": s["name"], "line": line, "box": _box(line, 0.5), "h": float(s.get("h", 0.0))})
	for w: Dictionary in d["ways"]:
		var line := _points(w["line"])
		if w["kind"] == "creek":
			_stamp(_water, line, float(w["w"]) * 0.5, 8.0)
			continue
		if w["kind"] == "stream":
			ponds.append({"id": w["id"], "name": w["name"], "line": line, "h": float(w["h"]), "to": float(w["to"]), "half": float(w["w"]) * 0.5})
			continue
		for p: Dictionary in d["pins"]:   # the roads out run on past the edge, for looks: Pip stops at the map's edge
			if p["kind"] == "exit":
				var e := Vector2(p["x"], p["y"])
				var j := join(p["id"])
				if not j.is_empty():   # and one that leads somewhere goes straight to the seam
					var seam: Vector2 = (j["at"] as Vector2) + (j["out"] as Vector2) * MARGIN
					if line[0].distance_to(e) < 3.0:
						line.insert(0, seam)
					elif line[-1].distance_to(e) < 3.0:
						line.append(seam)
				elif line[0].distance_to(e) < 3.0:
					line.insert(0, line[0] + (line[0] - line[1]).normalized() * OUT)
				elif line[-1].distance_to(e) < 3.0:
					line.append(line[-1] + (line[-1] - line[-2]).normalized() * OUT)
		if graded and w["kind"] == "mud path":
			line = _meet_squares(line)
		var at := PackedFloat32Array([0.0])
		for i in range(1, line.size()):
			at.append(at[i - 1] + line[i].distance_to(line[i - 1]))
		ways.append({"id": w["id"], "name": w["name"], "kind": w["kind"], "w": float(w["w"]), "open": w["open"], "up": float(w.get("up", 0.0)), "late": w.get("late", false), "over": w.get("over", ""), "climb": float(w.get("climb", 0.0)), "line": line, "at": at,
				"box": _box(line, float(w["w"]) * 0.5 + 0.5)})
		if w.has("z"):
			var z := PackedFloat32Array(w["z"] as Array)
			if line.size() > z.size():   # the piece out past the map's edge is as high as the road where it leaves
				if line[0].distance_to(_points(w["line"])[0]) > 0.01:
					z.insert(0, z[0])
				while z.size() < line.size():
					z.append(z[-1])
			ways[-1]["z"] = z
			ways[-1]["shelf"] = float(w.get("shelf", KERB))
	ways_before = ways.filter(func(w: Dictionary) -> bool: return not w["late"])
	_height.resize(_nx * _nz)
	for i in _height.size():
		var y := LAND
		for e in high:
			y = maxf(y, LAND + float(e[0]) * smoothstep(0.0, float(e[1]), (e[2] as PackedFloat32Array)[i]))
		var wet := _water[i]
		if wet > 0.0:
			var dry := y
			y = maxf(y - (wet * BANK if not sheer or _wall[i] <= 0.0 else maxf(wet * BANK, _wall[i] * SHEER)), lerpf(BED, MUD, smoothstep(-1.0, 1.5, _mud[i])))
			if beach:
				var down := dry - wet * BEACH
				y = lerpf(y, maxf(down, FLATS), smoothstep(-4.0, 1.0, _sand[i]))
				if down < FLATS:
					y = maxf(y, lerpf(BED, FLATS - maxf(0.0, 1.0 - _sand[i]) * BEACH, smoothstep(-APRON - 3.0, -APRON, _sand[i])))
			y = maxf(y, minf(0.95, 0.95 + (_isle[i] - 1.0) * 0.5))
		else:   # low hills all round, so the land doesn't stop at the map's edge
			var x := float(i % _nx) - MARGIN
			var z := float(i / _nx) - MARGIN
			var out := maxf(maxf(-x, x - size.x), maxf(-z, z - size.y)) - 4.0
			if out > 0.0:
				y += pow(out, 1.3) * 0.1 * smoothstep(0.0, 6.0, -wet)
		_height[i] = y
	if graded:
		_grade()
		for w in ways:
			if w["kind"] == "mud path":
				_bank_up(w)
	for q in ponds:
		_fill(q)
	for q in nebulas:
		_hollow(q)
	if lies_at != Vector2.INF:
		_join_the_wild()
	for rock in rocks:
		if rock.sits:
			var foot := -INF   # over the high side of the slope it stands on
			for q in rock.line:
				for k in 8:
					foot = maxf(foot, height(q + Vector2.from_angle(k * TAU / 8.0) * TownRock.OUT))
			rock.tall += foot
		rock.lay()
	for p: Dictionary in d["pins"]:
		pins.append(p)
		if p["kind"] == "building":
			_add_house(Vector2(p["x"], p["y"]), float(p["w"]), float(p["d"]), deg_to_rad(float(p["a"])), float(p.get("h", 5.0)), String(p["name"]))
			houses[-1]["fixed"] = p.get("fixed", false)   # its door looks where `a` says, not at the nearest street
			for key: String in ["model", "skin", "wear", "roof"]:   # a pin may say which house stands here, and in what state and under which roof
				if p.has(key):
					houses[-1][key] = p[key]
	for h: Array in d["houses"]:
		_add_house(Vector2(h[0], h[1]), float(h[2]), float(h[3]), float(h[4]), 3.6 + fposmod(float(h[0]) * 1.7 + float(h[1]) * 2.3, 2.6), "")
	refit()
	for p in pins:
		if p["kind"] == "exit" and p["id"] != d["start"] and not _joined(d["id"], p["id"]):
			_stop(p)
	for rock in rocks:
		for w in ways:
			if float(w["climb"]) > 0.0 and rock.inside(w["line"][-1]) > 0.0:
				rock.climbs.append(w)


## Does this exit lead anywhere (joins.json), whether or not that is built just now?
static func _joined(map: String, exit: String) -> bool:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	return (all["joins"] as Array).any(func(j: Dictionary) -> bool: return j["a"] == [map, exit] or j["b"] == [map, exit])


## A road out that joins nothing has something solid in it, STOP metres short of the edge (the user, 2026-12-31: "they either need
## building or blocking with something more... In game").
func _stop(p: Dictionary) -> void:
	var at := Vector2(p["x"], p["y"])
	for w in ways:
		var line: PackedVector2Array = (w["line"] as PackedVector2Array).duplicate()
		var y: PackedFloat32Array = (w["y"] as PackedFloat32Array).duplicate()
		if line[-1].distance_to(at) < line[0].distance_to(at):
			line.reverse()
			y.reverse()
		for i in line.size() - 1:
			if line[i].distance_to(at) < 1.0:
				while i < line.size() - 2 and line[i].distance_to(at) < STOP:
					i += 1
				# `half` on the pin: how far to each side it is packed, where the ground beside the road has to be shut too
				var side := (line[i + 1] - line[i]).normalized().orthogonal() * float(p.get("half", float(w["w"]) * 0.5 + 0.8))
				stops.append({"id": p["id"], "a": line[i] - side, "b": line[i] + side, "y": y[i], "says": p.get("says", "There's no getting past that.")})
				return


## Metres from p to the nearest thing that stops a road.
func off_stop(p: Vector2) -> float:
	var best := INF
	for s in stops:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])))
	return best


## Would going straight from a to b take him through something that stops a road?
func past_stop(a: Vector2, b: Vector2) -> bool:
	return stops.any(func(s: Dictionary) -> bool: return Geometry2D.segment_intersects_segment(a, b, s["a"], s["b"]) != null)


## The same line with a corner wherever it goes in or out of a square, so that a path over the mud is up at its paving when it gets there.
func _meet_squares(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([line[0]])
	for i in range(1, line.size()):
		for s in spaces:
			var edge: PackedVector2Array = s["line"]
			for k in edge.size():
				var hit: Variant = Geometry2D.segment_intersects_segment(line[i - 1], line[i], edge[k], edge[(k + 1) % edge.size()])
				if hit != null:
					out.append((hit as Vector2) + (line[i] - line[i - 1]).normalized() * (0.05 if Geometry2D.is_point_in_polygon(line[i], edge) else -0.05))
					break
		out.append(line[i])
	return out


## Water that stays put: the ground is brought to just over its surface all round, and hollowed out inside. A stream only cuts down, and stops short of a street on each side.
func _fill(q: Dictionary) -> void:
	var stream := q.has("to")
	var line: PackedVector2Array = q["line"]
	var own := _blank()
	_stamp(own, line, float(q["half"]) if stream else 0.0, RIM_RUN)
	if stream:   # it goes under a street through a pipe, and the street's sides stay level
		var streets := ways.filter(func(w: Dictionary) -> bool: return w["kind"] == "street" and (w["box"] as Rect2).intersects(_box(line, RIM_RUN)))
		for i in own.size():
			if own[i] > 0.0:
				var p := Vector2(i % _nx - MARGIN, i / _nx - MARGIN)
				for w: Dictionary in streets:
					var l: PackedVector2Array = w["line"]
					for k in l.size() - 1:
						own[i] = minf(own[i], p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[k], l[k + 1])) - float(w["w"]) * 0.5 - 0.8)
	if _pond.is_empty():
		_pond = _blank()
		_still = _blank()
	for i in own.size():
		var d := own[i]
		if d <= -RIM_RUN or (_water[i] > 0.0 and not stream):
			continue
		var y: float = q["h"]
		if stream:   # level, and then down to the creek over its last few metres
			y = lerpf(q["to"], y, smoothstep(1.0, 5.0, Vector2(i % _nx - MARGIN, i / _nx - MARGIN).distance_to(line[-1])))
		var bed := y + maxf(RIM - maxf(d, 0.0) * BANK, STILL_BED)
		if d > 0.0:
			_height[i] = minf(_height[i], bed) if stream else bed
		elif not stream:
			_height[i] = lerpf(bed, _height[i], smoothstep(0.0, RIM_RUN, -d))
		if d > _pond[i]:
			_pond[i] = d
			_still[i] = y


## A nebula pool: a shallow dish in level ground, with its edge where it is drawn.
func _hollow(q: Dictionary) -> void:
	var line: PackedVector2Array = q["line"]
	var box := _box(line, 0.0)
	q["mid"] = box.get_center()
	q["reach"] = maxf(box.size.x, box.size.y) * 0.5 + 0.5
	q["y"] = height(box.get_center()) - 0.03
	if _nebula.is_empty():
		_nebula = _blank()
	var own := _blank()
	_stamp(own, line, 0.0, NEBULA_RUN + 1.0)
	for i in own.size():
		if own[i] > -NEBULA_RUN:
			var dish: float = q["y"] - clampf(own[i] * 0.16, -0.05, NEBULA_DEEP)
			_height[i] = lerpf(dish, _height[i], smoothstep(0.6, NEBULA_RUN, -own[i]))
	_nebula = _most(_nebula, own)


## Metres inside a nebula pool's edge; negative outside it.
func nebula_at(p: Vector2) -> float:
	return -99.0 if _nebula.is_empty() else _read(_nebula, p)


func _add_house(c: Vector2, w: float, d: float, a: float, h: float, named: String) -> void:
	houses.append({"c": c, "w": w, "d": d, "a": a, "h": h, "name": named, "y": maxf(top(c), LAND if water_at(c) > 0.0 else -99.0)})
	var r := Vector2(w, d).length() * 0.5 + 1.0
	for x in range(floori((c.x - r) / 8.0), floori((c.x + r) / 8.0) + 1):
		for z in range(floori((c.y - r) / 8.0), floori((c.y + r) / 8.0) + 1):
			var k := Vector2i(x, z)
			if not _bins.has(k):
				_bins[k] = PackedInt32Array()
			var l: PackedInt32Array = _bins[k]
			l.append(houses.size() - 1)
			_bins[k] = l


# --- Shapes on a 1 m grid: how far inside each spot is ---------------------------------------------------------------

func _blank() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(_nx * _nz)
	a.fill(-99.0)
	return a


func _most(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	for i in a.size():
		a[i] = maxf(a[i], b[i])
	return a


## Adds a closed shape (half 0) or a line `half` to each side, exact within `band` metres of its edge.
func _stamp(into: PackedFloat32Array, line: PackedVector2Array, half: float, band: float) -> void:
	var closed := half <= 0.0
	var near := PackedFloat32Array()
	near.resize(into.size())
	near.fill(band)
	var n := line.size()
	for i in (n if closed else n - 1):
		var a := line[i]
		var b := line[(i + 1) % n]
		var reach := band + half
		for z in range(maxi(0, floori(minf(a.y, b.y) - reach) + MARGIN), mini(_nz, ceili(maxf(a.y, b.y) + reach) + MARGIN + 1)):
			for x in range(maxi(0, floori(minf(a.x, b.x) - reach) + MARGIN), mini(_nx, ceili(maxf(a.x, b.x) + reach) + MARGIN + 1)):
				var p := Vector2(x - MARGIN, z - MARGIN)
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) - half
				if d < near[z * _nx + x]:
					near[z * _nx + x] = d
	for z in _nz:
		var cuts := PackedFloat32Array()
		if closed:
			var y := float(z - MARGIN)
			for i in n:
				var a := line[i]
				var b := line[(i + 1) % n]
				if (a.y > y) != (b.y > y):
					cuts.append(a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y))
			cuts.sort()
		var k := 0
		for x in _nx:
			while k < cuts.size() and cuts[k] < x - MARGIN:
				k += 1
			var d := near[z * _nx + x]
			var inside := d if closed and k % 2 == 1 else -d
			if inside > into[z * _nx + x]:
				into[z * _nx + x] = inside


func _points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Array in a:
		out.append(Vector2(q[0], q[1]))
	return out


static func _box(line: PackedVector2Array, grow: float) -> Rect2:
	var r := Rect2(line[0], Vector2.ZERO)
	for q in line:
		r = r.expand(q)
	return r.grow(grow)


func _read(a: PackedFloat32Array, p: Vector2) -> float:
	var x := clampf(p.x + MARGIN, 0.0, _nx - 1.001)
	var z := clampf(p.y + MARGIN, 0.0, _nz - 1.001)
	var i := int(z) * _nx + int(x)
	var fx := x - int(x)
	var fz := z - int(z)
	# the same two triangles as the drawn ground, so nothing sinks or floats
	if fx + fz <= 1.0:
		return a[i] + (a[i + 1] - a[i]) * fx + (a[i + _nx] - a[i]) * fz
	return a[i + _nx + 1] + (a[i + _nx] - a[i + _nx + 1]) * (1.0 - fx) + (a[i + 1] - a[i + _nx + 1]) * (1.0 - fz)


# --- What stands where ----------------------------------------------------------------------------------------------------

## The bare ground.
func height(p: Vector2) -> float:
	return _read(_height, p)


## The same, or the top of the cliff that stands there.
func top(p: Vector2) -> float:
	for rock in rocks:
		if rock.inside(p) > 0.0:
			return rock.top(p)
	return height(p)


## Bare rock face, where nothing grows.
func bare(p: Vector2) -> bool:
	return rocks.any(func(rock: TownRock) -> bool: return rock.bare(p))


## Metres inside the water's edge, the tide's or a pond's; negative on land.
func water_at(p: Vector2) -> float:
	var wet := _read(_water, p) if _read(_isle, p) < 0.0 else -1.0
	return wet if _pond.is_empty() else maxf(wet, _read(_pond, p))


## The water as it was before the landscape was added, for whatever was placed by it (trees, boats) and is to stay where it was.
func water_before(p: Vector2) -> float:
	if _was.is_empty():
		return water_at(p)
	return _read(_was[0], p) if _read(_was[1], p) < 0.0 else -1.0


## Metres from p to the edge of the nearest way marked "late".
func off_late(p: Vector2) -> float:
	var best := INF
	for w in ways:
		if w["late"]:
			var line: PackedVector2Array = w["line"]
			for i in line.size() - 1:
				best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) - float(w["w"]) * 0.5)
	return best


## Rounds of gravel (x, z, radius), and shapes drawn on the map. Call it before the ground's mesh is made.
func lay_gravel(blobs: Array[Vector3], drawn: Array[PackedVector2Array] = []) -> void:
	if blobs.is_empty() and drawn.is_empty():
		return
	gravel = blobs
	_gravel = _blank()
	for line in drawn:
		_stamp(_gravel, line, 0.0, 4.0)
	for b in blobs:
		for z in range(maxi(0, floori(b.y - b.z - 3.0) + MARGIN), mini(_nz, ceili(b.y + b.z + 4.0) + MARGIN)):
			for x in range(maxi(0, floori(b.x - b.z - 3.0) + MARGIN), mini(_nx, ceili(b.x + b.z + 4.0) + MARGIN)):
				var i := z * _nx + x
				_gravel[i] = maxf(_gravel[i], b.z - Vector2(x - MARGIN - b.x, z - MARGIN - b.y).length())


## Metres inside a patch of gravel; negative off it.
func gravel_at(p: Vector2) -> float:
	return -99.0 if _gravel.is_empty() else _read(_gravel, p)


## How high the still water stands at p, or -99 where there is none.
func still_at(p: Vector2) -> float:
	return -99.0 if _pond.is_empty() or _read(_pond, p) < 0.0 else _still[int(p.y + MARGIN) * _nx + int(p.x + MARGIN)]


## Metres inside the nearest street, or `earth` square: negative off it, down to -4.
func lane_at(p: Vector2) -> float:
	return _read(_lanes(), p)


var earth: Array[String] = []   ## open spaces of trodden earth, by name, painted as part of the streets


func _lanes() -> PackedFloat32Array:
	if _lane.is_empty():
		_lane = _blank()
		for w in ways:
			if w["kind"] == "street":
				_stamp(_lane, w["line"], float(w["w"]) * 0.5, 4.0)
		for s in spaces:
			if earth.has(String(s["name"])):
				_stamp(_lane, s["line"], 0.0, 4.0)
	return _lane


func is_open(w: Dictionary) -> bool:
	return w["kind"] != "ferry" and (w["open"] == "" or w["open"] == tide or (w["open"] == "freed" and freed))


## Call when the water has moved: the floating ways go with it. Each was worked out once at every tide, and between two
## tides it is a blend, because working one out afresh every frame stopped a phone dead.
func refit() -> void:
	if not _fitted:
		_fit()
	for w in ways:
		if w["kind"] != "planks":
			continue
		var y: PackedFloat32Array = w["y"]
		var at := _between()
		var a: PackedFloat32Array = w["ys"][at.x]
		var b: PackedFloat32Array = w["ys"][at.x + 1]
		for i in y.size():
			y[i] = lerpf(a[i], b[i], at.y)
		w["y"] = y


var _fitted := false


## Which two tides the water is between (0 for low and middle, 1 for middle and high), and how far along.
func _between() -> Vector2:
	if level <= LEVELS["mid"]:
		return Vector2(0, clampf(inverse_lerp(LEVELS["low"], LEVELS["mid"], level), 0.0, 1.0))
	return Vector2(1, clampf(inverse_lerp(LEVELS["mid"], LEVELS["high"], level), 0.0, 1.0))


## Works out how high every way runs, the floating ones at all three tides.
func _fit() -> void:
	_fitted = true
	for w in ways:
		if w["kind"] == "planks":
			var now := level
			w["ys"] = []
			for l: float in LEVELS.values():
				level = l
				(w["ys"] as Array).append(_profile(w))
			level = now
			w["y"] = (w["ys"][1] as PackedFloat32Array).duplicate()
			continue
		w["y"] = _profile(w) if float(w["up"]) <= 0.0 else _raised(w)
	for w in ways:   # once every way has its height: posts keep clear of the others
		if float(w["up"]) > 0.0 and not w.has("posts"):
			w["posts"] = _posts(w)


## A path that passes over others: straight from the ground at one end to the ground at the other, lifted `up` metres between.
func _raised(w: Dictionary) -> PackedFloat32Array:
	var line: PackedVector2Array = w["line"]
	var at: PackedFloat32Array = w["at"]
	var y := PackedFloat32Array()
	for i in line.size():
		var t := at[i] / at[-1]
		if float(w["climb"]) > 0.0:   # up a cliff: at the top by `climb` of its length, and level from there
			y.append(lerpf(maxf(height(line[0]), LAND), top(line[-1]) + 0.05, minf(1.0, t / float(w["climb"]))))
			continue
		y.append(lerpf(maxf(height(line[0]), LAND), maxf(height(line[-1]), LAND), t) + float(w["up"]) * smoothstep(0.0, 0.35, minf(t, 1.0 - t)))
	return y


## Posts in pairs under a raised path, wherever it is high enough and they stand clear of the ways below.
func _posts(w: Dictionary) -> PackedVector2Array:
	var line: PackedVector2Array = w["line"]
	var at: PackedFloat32Array = w["at"]
	var out := PackedVector2Array()
	var next := 6.0
	for i in range(1, line.size() - 1):
		if at[i] < next:
			continue
		next = at[i] + 7.0
		var dir := (line[i + 1] - line[i - 1]).normalized()
		for side: float in [-0.5, 0.5]:
			var foot := line[i] + dir.orthogonal() * float(w["w"]) * side
			var clear: bool = w["y"][i] - height(foot) > 1.2 and space_at(foot) < 0 and not rocks.any(func(rock: TownRock) -> bool: return rock.inside(foot) > -TownRock.OUT or rock.by_mouth(foot))
			for other in ways:
				clear = clear and (other == w or deck(other, foot, -0.8) == -INF)
			if clear:
				out.append(foot)
	return out


## Would he bump into a raised path here, at height `from`: its rails, its posts, or his head on its underside?
func _bumps(w: Dictionary, p: Vector2, from: float) -> bool:
	var half := float(w["w"]) * 0.5
	var y := deck(w, p, -TownWalker.WIDE)
	if y == -INF:
		return false
	for q: Vector2 in w["posts"]:
		if from < y and p.distance_to(q) < TownWalker.WIDE + 0.25:
			return true
	if from > y + RAIL or from + TownWalker.TALL < y - 0.4:
		return false
	if from + TownWalker.STEP < y:
		return true
	var line: PackedVector2Array = w["line"]
	return deck(w, p, TownWalker.WIDE) == -INF and p.distance_to(line[0]) > END + half and p.distance_to(line[-1]) > END + half


func _profile(w: Dictionary) -> PackedFloat32Array:
	var line: PackedVector2Array = w["line"]
	var at: PackedFloat32Array = w["at"]
	var y := PackedFloat32Array()
	y.resize(line.size())
	if w.has("z"):
		for i in line.size():
			y[i] = LAND + float(w["z"][i]) if passing(line[i]).is_empty() else height(line[i])
		return y
	var dry := PackedInt32Array()
	for i in line.size():
		if space_at(line[i]) >= 0:
			y[i] = maxf(LAND + float(spaces[space_at(line[i])]["h"]), height(line[i]))
			dry.append(i)
		elif water_at(line[i]) <= 0.0:
			y[i] = height(line[i])
			dry.append(i)
	for i in line.size():
		if dry.has(i):
			continue
		var before := -1
		var after := -1
		for k in dry:
			if k < i:
				before = k
			elif after < 0:
				after = k
		var ya := y[before] if before >= 0 else (y[after] if after >= 0 else LAND)
		var yb := y[after] if after >= 0 else ya
		var from := at[i] - at[before] if before >= 0 else 999.0
		var to := at[after] - at[i] if after >= 0 else 999.0
		if w["kind"] == "planks" or w["kind"] == "mud path":
			var rest := height(line[i])
			if w["kind"] == "planks":
				# a path that is only open at one tide is tied down at it; the others ride up and down
				var ride := minf(level, LEVELS[w["open"]]) if LEVELS.has(w["open"]) else level
				rest = maxf(rest, ride + FLOAT)
			var end := ya if from < to else yb
			y[i] = lerpf(end, rest, smoothstep(0.0, RAMP if not graded else maxf(RAMP, absf(end - rest) * 4.0), minf(from, to)))
		else:
			var t := from / (from + to) if before >= 0 and after >= 0 else 0.5
			y[i] = lerpf(ya, yb, t) + (0.7 * sin(PI * t) if w["kind"] == "bridge" and before >= 0 and after >= 0 else 0.0)
	return y


## The open space at p, or -1.
func space_at(p: Vector2) -> int:
	for i in spaces.size():
		if (spaces[i]["box"] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, spaces[i]["line"]):
			return i
	return -1


## How high a way's deck is at p, or -INF off it.
func deck(w: Dictionary, p: Vector2, spare := 0.0) -> float:
	if not (w["box"] as Rect2).has_point(p):
		return -INF
	var line: PackedVector2Array = w["line"]
	var best := float(w["w"]) * 0.5 - spare
	var y := -INF
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		var d := p.distance_to(q)
		if d <= best:
			best = d
			y = lerpf(w["y"][i], w["y"][i + 1], line[i].distance_to(q) / maxf(line[i].distance_to(line[i + 1]), 0.001))
	return y


## Where Pip's feet go at p, when they were at height `from`: a raised path well over them is a roof, not a floor.
func stand(p: Vector2, from := INF) -> float:
	var y := height(p)
	if space_at(p) >= 0:
		y = maxf(y, LAND + float(spaces[space_at(p)]["h"]) + LIFT + 0.08)
	for rock in rocks:
		if rock.inside(p) > -TownRock.OUT:
			if from > rock.tall - 1.8 and rock.inside(p) > 0.0:
				y = rock.top(p)
			elif rock.hollow(p).x > 0.0:
				y = maxf(y, rock.hollow(p).y)
	for w in ways:
		if is_open(w):
			var d := deck(w, p) + LIFT
			if float(w["up"]) <= 0.0 or d <= from + TownWalker.STEP:
				y = maxf(y, d)
	return y


## May Pip stand here now? Anywhere on land, and over water only on a way or a space.
func can_walk(p: Vector2, from := INF) -> bool:
	if lies_at == Vector2.INF and (p.x < 0.3 or p.y < 0.3 or p.x > size.x - 0.3 or p.y > size.y - 0.3) and passing(p).is_empty():
		return false
	if house_at(p, 0.35) >= 0 or off_stop(p) < STOP_DEEP + 0.4:
		return false
	if from < INF:
		for w in ways:
			if float(w["up"]) > 0.0 and is_open(w) and _bumps(w, p, from):
				return false
	var barred := rocks.any(func(rock: TownRock) -> bool: return rock.bars(p, from))
	if not barred and (firm(p) or space_at(p) >= 0):
		return true
	for w in ways:
		if is_open(w):
			var d := deck(w, p, 0.15)
			if d > -INF and (float(w["up"]) <= 0.0 or d <= from + TownWalker.STEP) and (not barred or d > height(p) + 1.0):
				return true
	return false


## May he stand on the bare ground here? Not in the water; on bare mud he may, slowly (`soft`).
func firm(p: Vector2) -> bool:
	if outside(p):
		return height(p) > level - PADDLE
	return water_at(p) < WET or (graded and height(p) > LAND - 0.3) or soft(p) or (sandy(p) and height(p) > level - PADDLE)


## On a beach: sand the tide comes up over and leaves again, firm wherever it isn't too deep.
func sandy(p: Vector2) -> bool:
	if outside(p):
		return height(p) < WildGround.SHORE
	return not _sand.is_empty() and water_at(p) >= 0.0 and (_read(_sand, p) > 0.0 or (_read(_sand, p) > -APRON and _on_apron(height(p))))


## So low that sand here is the beach going on under the sea, past its drawn edge.
func _on_apron(y: float) -> bool:
	return y <= FLATS + 0.01 and y > FLATS - (APRON + 2.0) * BEACH


## What UV2.x says of sand: metres inside it and 2 more, with the apron as good as inside.
func _sand_seen(sand: float, y: float) -> float:
	return clampf(maxf(sand, minf(sand + APRON, 3.0) if _on_apron(y) else -2.0) + 2.0, 0.0, 9.0)


## Metres inside a beach as drawn, wet or dry; negative off it, and where a town has none.
func beach(p: Vector2) -> float:
	return -99.0 if _sand.is_empty() or outside(p) else _read(_sand, p)


## Mud the tide has left bare, out past where the shore is firm: he can cross it, very slowly.
func soft(p: Vector2) -> bool:
	return not outside(p) and water_at(p) >= WET and _read(_mud, p) > 0.0 and height(p) > level + 0.02


## Bare ground too steep to go up, on a map with raised streets.
func steep(p: Vector2, y: float) -> bool:
	return graded and absf(height(p) - y) < 0.1 and Vector2(height(p + Vector2(0.4, 0)) - height(p - Vector2(0.4, 0)), height(p + Vector2(0, 0.4)) - height(p - Vector2(0, 0.4))).length() > 0.65


func house_at(p: Vector2, grow := 0.0) -> int:
	for i: int in _bins.get(Vector2i(floori(p.x / 8.0), floori(p.y / 8.0)), PackedInt32Array()):
		var h := houses[i]
		var q := (p - (h["c"] as Vector2)).rotated(-float(h["a"]))
		if absf(q.x) < float(h["w"]) * 0.5 + grow and absf(q.y) < float(h["d"]) * 0.5 + grow:
			return i
	return -1


func pin(id: String) -> Vector2:
	for p in pins:
		if p["id"] == id:
			return Vector2(p["x"], p["y"])
	return Vector2.ZERO


func way(id_or_name: String) -> Dictionary:
	for w in ways:
		if w["id"] == id_or_name or w["name"] == id_or_name:
			return w
	return {}


## The ground's heights as drawn and as solid: _height, put down a little wherever it would stand up through a way laid over it.
## A way is a strip laid from sample to sample, so it cuts the top off a hump between two of them, and Pip caught his feet on the
## mud that stood through the paving (the user, 2026-12-31).
func _under_ways() -> PackedFloat32Array:
	if not _drawn.is_empty():
		return _drawn
	var out := _height.duplicate()
	for w in ways:
		if float(w["up"]) > 0.0 or w["kind"] == "ferry":
			continue
		var now: PackedFloat32Array = w["y"]
		if w["kind"] == "planks":
			w["y"] = w["ys"][0]   # where it lies lowest
		var strip := way_mesh(w, Color.WHITE).generate_triangle_mesh()
		var line: PackedVector2Array = w["line"]
		var half := float(w["w"]) * 0.5
		var seen := {}
		for i in line.size() - 1:
			var box := Rect2(line[i], Vector2.ZERO).expand(line[i + 1]).grow(half)
			for z in range(floori(box.position.y * 2.0), ceili(box.end.y * 2.0) + 1):
				for x in range(floori(box.position.x * 2.0), ceili(box.end.x * 2.0) + 1):
					var p := Vector2(x, z) * 0.5   # the ground is flat between its corners, the middles of its sides and the middle of a cell
					if seen.has(p) or p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])) > half:
						continue
					seen[p] = true
					var c := Vector2i((p + Vector2.ONE * MARGIN).floor())
					if c.x < 0 or c.y < 0 or c.x >= _nx - 1 or c.y >= _nz - 1:
						continue
					var y := height(p)
					var hit := strip.intersect_ray(Vector3(p.x, y + 10.0, p.y), Vector3.DOWN)
					if hit.is_empty():
						continue
					var over := y - minf((hit["position"] as Vector3).y, _board_at(w, i, p))
					if over < -0.02:
						continue
					for k: int in [0, 1, _nx, _nx + 1]:
						var j := c.y * _nx + c.x + k
						out[j] = minf(out[j], _height[j] - over - 0.05)
		w["y"] = now
	_drawn = out
	return out


## How high a board across a way lies at p, near its corner `i`: one goes straight from side to side (PlankWays). INF where there is none.
func _board_at(w: Dictionary, i: int, p: Vector2) -> float:
	if w["kind"] == "street":
		return INF
	var half := board_width(w) * 0.5
	var line: PackedVector2Array = w["line"]
	var on := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
	var side := (line[i + 1] - line[i]).normalized().orthogonal()
	var out := side.dot(p - on)
	if absf(out) > half:
		return INF
	var y := lerpf(w["y"][i], w["y"][i + 1], on.distance_to(line[i]) / maxf(line[i].distance_to(line[i + 1]), 0.01))
	return lerpf(maxf(y, height(on - side * half)), maxf(y, height(on + side * half)), out / half * 0.5 + 0.5) + LIFT


## A mud path has a duckboard down its middle, so that it still looks like mud; `board` on the way is another width for it.
static func board_width(w: Dictionary) -> float:
	if w.has("board"):
		return w["board"]
	return minf(float(w["w"]) * 0.5, 2.4) if w["kind"] == "mud path" else float(w["w"])


# --- Drawing it, plain --------------------------------------------------------------------------------------------------------

func ground_mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _ground_arrays())
	return m


## The ground's triangles in squares of TILE metres, so that making it solid can be spread over several frames.
func ground_faces() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var ys := _under_ways()
	for z0 in range(0, _nz - 1, TILE):
		for x0 in range(0, _nx - 1, TILE):
			var f := PackedVector3Array()
			for z in range(z0, mini(z0 + TILE, _nz - 1)):
				for x in range(x0, mini(x0 + TILE, _nx - 1)):
					var i := z * _nx + x
					for j: int in [i, i + 1, i + _nx, i + 1, i + _nx + 1, i + _nx]:
						f.append(Vector3(j % _nx - MARGIN, ys[j], j / _nx - MARGIN))
			out.append(f)
	return out


func _ground_arrays() -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var ys := _under_ways()
	v.resize(_nx * _nz)
	n.resize(_nx * _nz)
	c.resize(_nx * _nz)
	for z in _nz:
		for x in _nx:
			var i := z * _nx + x
			var y := ys[i]
			v[i] = Vector3(x - MARGIN, y, z - MARGIN)
			n[i] = Vector3(_height[z * _nx + maxi(x - 1, 0)] - _height[z * _nx + mini(x + 1, _nx - 1)], 2.0,
					_height[maxi(z - 1, 0) * _nx + x] - _height[mini(z + 1, _nz - 1) * _nx + x]).normalized()
			if not _sand.is_empty() and _sand[i] > -2.0 and _water[i] > 0.0:
				c[i] = Color(0.66, 0.60, 0.48).lerp(Color(0.76, 0.71, 0.58), smoothstep(-0.2, 0.9, y))
				continue
			c[i] = Color(0.42, 0.37, 0.31) if y < 0.55 else (Color(0.55, 0.52, 0.44) if y < 1.15 else Color(0.49, 0.52, 0.47).lerp(Color(0.60, 0.61, 0.53), clampf((y - LAND) / 5.0, 0.0, 1.0)))
	idx.resize((_nx - 1) * (_nz - 1) * 6)
	var k := 0
	for z in _nz - 1:
		for x in _nx - 1:
			var i := z * _nx + x
			for j: int in [i, i + 1, i + _nx, i + 1, i + _nx + 1, i + _nx]:
				idx[k] = j
				k += 1
	_hem(v, n, c, idx)
	return _arrays(v, n, c, idx)


## The drawn ground stops dead at its edge, halfway up a hill as often as not, and from the side its underside showed (the user, 2026-12-31).
## So from the edge it goes on down, out of reach, till it is under the water. Where another district carries on, it is underneath that one.
func _hem(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array) -> void:
	var rim := PackedInt32Array()   # once round, the way that leaves the outside facing up
	for x in _nx - 1:
		rim.append(x)
	for z in _nz - 1:
		rim.append(z * _nx + _nx - 1)
	for x in _nx - 1:
		rim.append((_nz - 1) * _nx + _nx - 1 - x)
	for z in _nz - 1:
		rim.append((_nz - 1 - z) * _nx)
	var first := v.size()
	for i in rim:
		var x := i % _nx
		var z := i / _nx
		var out := Vector3(1.0 if x == _nx - 1 else -1.0 if x == 0 else 0.0, 0.0, 1.0 if z == _nz - 1 else -1.0 if z == 0 else 0.0)
		var drop := maxf(v[i].y - BED + 1.0, 1.0)
		for step: Vector2 in HEM:   # x: metres out for each metre there is to go down; y: how much of that it has gone
			v.append(v[i] + out * step.x * drop + Vector3.DOWN * step.y * drop)
			n.append((out + Vector3.UP * 0.9).normalized())
			c.append(c[i])
	for a in rim.size():
		var b := (a + 1) % rim.size()
		var top := [rim[a], rim[b]]
		for s in HEM.size():
			var low := [first + a * HEM.size() + s, first + b * HEM.size() + s]
			for j: int in [top[0], low[0], low[1], top[0], low[1], top[1]]:
				idx.append(j)
			top = low


## The same ground for the painted look (tidesend_ground.gdshader): UV.x is metres inside the nearest lane, UV.y metres inside gravel and 2 more.
func painted_ground() -> ArrayMesh:
	var a := _ground_arrays()
	var lanes := _lanes()
	var uv := PackedVector2Array()
	uv.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	uv.fill(Vector2(-6.0, 0.0))   # no lane goes down over the edge
	for i in lanes.size():
		uv[i] = Vector2(lanes[i], 0.0 if _gravel.is_empty() else clampf(_gravel[i] + 2.0, 0.0, 6.0))
	a[Mesh.ARRAY_TEX_UV] = uv
	if not _sand.is_empty():   # UV2.x: metres inside a beach, and 2 more
		var beach := PackedVector2Array()
		beach.resize(uv.size())
		for i in uv.size():
			beach[i] = Vector2(_sand_seen(_sand[i], _height[i]) if i < lanes.size() else 0.0, 0.0)
		a[Mesh.ARRAY_TEX_UV2] = beach
	a[Mesh.ARRAY_COLOR] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Any mesh laid on the ground, painted the same way.
func painted(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var uv := PackedVector2Array()
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		uv.append(Vector2(lane_at(Vector2(v.x, v.z)), 0.0))
	a[Mesh.ARRAY_TEX_UV] = uv
	if not _sand.is_empty():
		var beach_ := PackedVector2Array()
		for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
			beach_.append(Vector2(_sand_seen(_read(_sand, Vector2(v.x, v.z)), v.y), 0.0))
		a[Mesh.ARRAY_TEX_UV2] = beach_
	a[Mesh.ARRAY_COLOR] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The floor of an open space of earth, in rings round its middle, painted as the ground is. Its rim goes down into the grass.
func trodden(s: Dictionary) -> ArrayMesh:
	var line: PackedVector2Array = s["line"]
	var mid := Vector2.ZERO
	for q in line:
		mid += q / line.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	const RINGS: Array[float] = [1.03, 1.0, 0.9, 0.78, 0.6, 0.35, 0.0]
	for r in RINGS.size():
		for q in line:
			var p := mid + (q - mid) * RINGS[r]   # level with what he walks on (space_mesh)
			v.append(Vector3(p.x, LAND + (LIFT + 0.08 if r > 0 else -0.05), p.y))
			n.append(Vector3.UP)
			uv.append(Vector2(lane_at(p), 0.0))
	for r in RINGS.size() - 1:
		for i in line.size():
			var a := r * line.size() + i
			var b := r * line.size() + (i + 1) % line.size()
			for k: int in [a, b, b + line.size(), a, b + line.size(), a + line.size()]:
				idx.append(k)
	var arrays := _arrays(v, n, PackedColorArray(), idx)
	arrays[Mesh.ARRAY_COLOR] = null
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## The water's surface at height 0, wherever there is any: UV.x is metres from the shore and UV.y the height of the bed under it.
## Beyond the drawn ground it is sea_mesh's.
func water_mesh() -> ArrayMesh:
	const EACH := 2
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var at := {}
	for z in range(0, _nz - EACH, EACH):
		for x in range(0, _nx - EACH, EACH):
			var cell: Array[int] = [z * _nx + x, z * _nx + x + EACH, (z + EACH) * _nx + x + EACH, (z + EACH) * _nx + x]
			if cell.all(func(i: int) -> bool: return _water[i] < -3.0):
				continue
			for i in cell:
				if not at.has(i):
					at[i] = v.size()
					v.append(Vector3(i % _nx - MARGIN, 0.0, i / _nx - MARGIN))
					uv.append(Vector2(minf(_water[i], 12.0) if _isle[i] < 0.0 else -_isle[i], _height[i]))
			for k: int in [0, 1, 2, 0, 2, 3]:
				idx.append(at[cell[k]])
	return _wet_mesh(v, uv, idx)


## The ponds and the streams, each at its own height. UVs as the tide's water.
func still_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var at := {}
	var done := {}
	for q in ponds:   # only round each: the whole ground is far too many to look at in one frame
		var box := _box(q["line"], float(q.get("half", 0.0)) + 1.0)
		for z in range(maxi(0, floori(box.position.y) + MARGIN), mini(_nz - 1, ceili(box.end.y) + MARGIN)):
			for x in range(maxi(0, floori(box.position.x) + MARGIN), mini(_nx - 1, ceili(box.end.x) + MARGIN)):
				var n := z * _nx + x
				if not done.has(n) and maxf(maxf(_pond[n], _pond[n + 1]), maxf(_pond[n + _nx], _pond[n + _nx + 1])) > 0.0:
					done[n] = true
					_still_cell([n, n + 1, n + _nx + 1, n + _nx], at, v, uv, idx)
	return _wet_mesh(v, uv, idx)


func _still_cell(cell: Array[int], at: Dictionary, v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> void:
	var y := -99.0
	for i in cell:
		y = maxf(y, _still[i])
	for i in cell:
		if not at.has(i):
			at[i] = v.size()
			v.append(Vector3(i % _nx - MARGIN, _still[i] if _pond[i] > -2.0 else y, i / _nx - MARGIN))
			uv.append(Vector2(_pond[i], _height[i]))
	for k: int in [0, 1, 2, 0, 2, 3]:
		idx.append(at[cell[k]])


## The sea beyond the drawn ground, on to the haze: great sheets round it, and round `hole`, where the next district lies.
func sea_mesh(hole := Rect2(), out := 900.0) -> ArrayMesh:
	const EACH := 2
	var own := Rect2(-MARGIN, -MARGIN, (_nx - 1) / EACH * EACH, (_nz - 1) / EACH * EACH)
	var xs: Array[float] = [-out, own.position.x, own.end.x, own.end.x + out]
	var zs: Array[float] = [-out, own.position.y, own.end.y, own.end.y + out]
	if hole.has_area():
		xs.append_array([hole.position.x, hole.end.x])
		zs.append_array([hole.position.y, hole.end.y])
	xs.sort()
	zs.sort()
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in xs.size() - 1:
		for k in zs.size() - 1:
			var r := Rect2(xs[i], zs[k], xs[i + 1] - xs[i], zs[k + 1] - zs[k])
			if not r.has_area() or own.has_point(r.get_center()) or hole.has_point(r.get_center()):
				continue
			var n := v.size()
			for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				v.append(Vector3(q.x, 0.0, q.y))
				uv.append(Vector2(12.0, BED))
			for c: int in [0, 1, 2, 0, 2, 3]:
				idx.append(n + c)
	return _wet_mesh(v, uv, idx)


func _wet_mesh(v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _arrays(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, idx: PackedInt32Array) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = idx
	return a


## A floating way that never has to be built again: it stands at the middle tide, and each corner's UV says how far it is
## from there at low tide and at high. The material moves it (grey_town.gd). `faces` gets its corners at the three tides.
func floating_mesh(w: Dictionary, colour: Color, faces: Array) -> ArrayMesh:
	var now: PackedFloat32Array = w["y"]
	var made: Array[Array] = []
	for y: PackedFloat32Array in w["ys"]:
		w["y"] = y
		made.append(way_mesh(w, colour).surface_get_arrays(0))
	w["y"] = now
	for a in made:
		faces.append(a[Mesh.ARRAY_VERTEX])
	var uv := PackedVector2Array()
	for i in (faces[1] as PackedVector3Array).size():
		uv.append(Vector2(faces[0][i].y - faces[1][i].y, faces[2][i].y - faces[1][i].y))
	made[1][Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made[1])
	return mesh


## The corners from floating_mesh, where they are now.
func floating_faces(faces: Array) -> PackedVector3Array:
	var at := _between()
	var a: PackedVector3Array = faces[int(at.x)]
	var b: PackedVector3Array = faces[int(at.x) + 1]
	var out := a.duplicate()
	for i in out.size():
		out[i] = a[i].lerp(b[i], at.y)
	return out


## A way as a strip that follows the ground, with sides where it stands clear of it.
func way_mesh(w: Dictionary, colour: Color) -> ArrayMesh:
	var over := LIFT + 0.004 * ways.find(w)   # each a hair above the last, so two that cross don't flicker
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line: PackedVector2Array = w["line"]
	var half := float(w["w"]) * 0.5
	var rows: Array[PackedVector3Array] = []
	for i in line.size():
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x)
		if i > 0:   # short steps, so the strip hugs a slope
			var prev := line[i - 1]
			var pd := (line[i] - line[maxi(i - 2, 0)]).normalized()
			var ps := Vector2(-pd.y, pd.x)
			var steps := maxi(1, ceili(prev.distance_to(line[i])))
			for k in range(1, steps):
				var t := float(k) / steps
				rows.append(_row(prev.lerp(line[i], t), ps.lerp(side, t).normalized(), half, lerpf(w["y"][i - 1], w["y"][i], t), over))
		rows.append(_row(line[i], side, half, w["y"][i], over))
	for r in rows.size() - 1:
		var a := rows[r]
		var b := rows[r + 1]
		for k in a.size() - 1:
			_quad(st, a[k], a[k + 1], b[k + 1], b[k], colour)
		var down := Vector3.DOWN * (0.35 if w["kind"] != "street" else 0.8)
		_quad(st, a[0] + down, a[0], b[0], b[0] + down, colour.darkened(0.35))
		_quad(st, a[-1], a[-1] + down, b[-1] + down, b[-1], colour.darkened(0.35))
	if float(w["up"]) > 0.0:
		_raise(st, w, rows, colour)
	st.generate_normals()   # the material draws both sides, so whichever way round a face is, it is lit
	return st.commit()


## What a raised path needs: an underside, rails, and posts wherever they don't block the way below.
func _raise(st: SurfaceTool, w: Dictionary, rows: Array[PackedVector3Array], colour: Color) -> void:
	var dark := colour.darkened(0.12)
	var down := Vector3.DOWN * 0.35
	var up := Vector3.UP * RAIL
	for r in rows.size() - 1:
		var a := rows[r]
		var b := rows[r + 1]
		_quad(st, a[0] + down, a[-1] + down, b[-1] + down, b[0] + down, dark)
		var line: PackedVector2Array = w["line"]
		var mid := Vector2(a[0].x + a[-1].x, a[0].z + a[-1].z) * 0.5
		var bare := END + float(w["w"]) * 0.5 + 0.6
		if mid.distance_to(line[0]) < bare or mid.distance_to(line[-1]) < bare:
			continue
		for k: int in [0, -1]:
			_quad(st, a[k], a[k] + up, b[k] + up, b[k], dark)
	for foot: Vector2 in w["posts"]:
		var top := deck(w, foot, -0.1) - 0.05
		var base := height(foot) - 0.5
		for s in 4:
			var p := Vector2(0.2, 0.2).rotated(TAU * s / 4.0) + foot
			var q := Vector2(0.2, 0.2).rotated(TAU * (s + 1) / 4.0) + foot
			_quad(st, Vector3(p.x, top, p.y), Vector3(q.x, top, q.y), Vector3(q.x, base, q.y), Vector3(p.x, base, p.y), dark)


func _row(p: Vector2, side: Vector2, half: float, y: float, over: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := maxi(2, ceili(half * 2.0))
	for k in n + 1:
		var q := p + side * lerpf(-half, half, float(k) / n)
		out.append(Vector3(q.x, maxf(y, height(q)) + over, q.y))
	return out


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	st.set_smooth_group(-1)
	for q: Vector3 in [a, b, c, a, c, d]:
		st.set_color(colour)
		st.add_vertex(q)


## An open space: paving at the town's height, walled down into whatever is below.
func space_mesh(s: Dictionary, colour: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line: PackedVector2Array = s["line"]
	var y := LAND + float(s["h"]) + LIFT + 0.08
	for i in Geometry2D.triangulate_polygon(line):
		st.set_smooth_group(-1)
		st.set_color(colour)
		st.add_vertex(Vector3(line[i].x, y, line[i].y))
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		for flip in 2:
			var p := a if flip == 0 else b
			var q := b if flip == 0 else a
			_quad(st, Vector3(p.x, y, p.y), Vector3(q.x, y, q.y), Vector3(q.x, BED, q.y), Vector3(p.x, BED, p.y), colour.darkened(0.35))
	st.generate_normals()   # the material draws both sides, so whichever way round a face is, it is lit
	return st.commit()


## Every house as a box with a pitched roof, in one mesh. One he can climb brings its own floors and walls.
func houses_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for h in houses:
		if h.has("climb") or h.has("rock"):   # solid in a shape of their own
			continue
		var c: Vector2 = h["c"]
		var y: float = h["y"]
		var hw := float(h["w"]) * 0.5
		var hd := float(h["d"]) * 0.5
		var top := y + float(h["h"])
		var named: bool = h["name"] != ""
		var wall := Color(0.58, 0.40, 0.35) if named else Color(0.70, 0.69, 0.67).darkened(fposmod(c.x * 0.37, 0.12))
		var roof := wall.darkened(0.3)
		var at := func(i: float, j: float, yy: float) -> Vector3:
			var q := c + Vector2(i, j).rotated(float(h["a"]))
			return Vector3(q.x, yy, q.y)
		var foot := y - 2.5
		for k in 4:   # down to the ground on the low side of a slope
			foot = minf(foot, height(c + Vector2(hw if k % 2 == 0 else -hw, hd if k < 2 else -hd).rotated(float(h["a"]))) - 0.5)
		for e: Array in [[-hw, -hd, hw, -hd], [hw, -hd, hw, hd], [hw, hd, -hw, hd], [-hw, hd, -hw, -hd]]:
			_quad(st, at.call(e[0], e[1], top), at.call(e[2], e[3], top), at.call(e[2], e[3], foot), at.call(e[0], e[1], foot), wall)
		var o := 0.5
		var ridge := top + hd * 0.9
		_quad(st, at.call(-hw - o, 0.0, ridge), at.call(hw + o, 0.0, ridge), at.call(hw + o, -hd - o, top - 0.3), at.call(-hw - o, -hd - o, top - 0.3), roof)
		_quad(st, at.call(hw + o, 0.0, ridge), at.call(-hw - o, 0.0, ridge), at.call(-hw - o, hd + o, top - 0.3), at.call(hw + o, hd + o, top - 0.3), roof)
		for s: float in [-1.0, 1.0]:
			_quad(st, at.call(hw * s, 0.0, ridge - 0.3), at.call(hw * s, hd * s, top), at.call(hw * s, 0.0, top), at.call(hw * s, -hd * s, top), wall)
	st.generate_normals()   # the material draws both sides, so whichever way round a face is, it is lit
	return st.commit()
