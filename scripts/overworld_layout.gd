class_name OverworldLayout
extends RefCounted
## Reads the overworld's layout file (`tools/map_board/specs/overworld.json`, format `pip-overworld-v1`, recipe
## `docs/recipes/overworld-json.md`, THE-146 makes it and THE-145 reads it) and answers the questions the land
## needs: how far a point is from the road, whether Pip may stand there, which biomes wear it, how close it is to
## the sea or a pond. Metres, x east, z south, origin at the land's centre. It never rolls anything: positions come
## from the file. Pure data and maths, so a test or the minimap can use it without a scene.

const PATH := "res://tools/map_board/specs/overworld.json"
const CELL := 8.0
const FAR := 190.0
const SD_CELL := 6.0

var data: Dictionary = {}
var seed_value := 11

var outline := PackedVector2Array()
var waters: Array[PackedVector2Array] = []
var water_names: Array[String] = []
var bounds := Rect2()

var biome_ids: Array[String] = []
var biome_p := PackedVector2Array()
var biome_r := PackedFloat32Array()
var biome_look: Array[String] = []     # the region look each biome wears ("" until `_resolve_looks`)
var biome_scatter: Array[Dictionary] = []

var regions: Dictionary = {}            # region id -> {id, chain, name, p, radius, main, second}
var region_by_chain: Dictionary = {}    # H1, H2, H3, Lowmere -> region id
var chain: Array[String] = []
var stretches: Array[Dictionary] = []
var chokepoints: Dictionary = {}        # A1... -> {id, stretch, name, p, half}
var side_spots: Array = []
var landmarks: Array = []

## Every road (route and spur) as one list of points; a new road starts where `pt_start` is true.
var pts := PackedVector2Array()
var half := PackedFloat32Array()
var pt_stretch := PackedInt32Array()      # 0 A, 1 B, 2 C, -1 a spur
var pt_start := PackedByteArray()
var arc := PackedFloat32Array()           # metres from the start of its road
var route_h := PackedFloat32Array()       # filled by the land (needs its noise)

var _gw := 0
var _gh := 0
var _g0 := Vector2.ZERO
var _fd := PackedFloat32Array()
var _fi := PackedInt32Array()
var _sd_w := 0
var _sd_h := 0
var _sd_out := PackedFloat32Array()      # signed distance to the coast: positive inland
var _sd_water := PackedFloat32Array()    # signed distance to the nearest pond: positive inside it


static func load_file(path := PATH) -> OverworldLayout:
	var lay := OverworldLayout.new()
	if not FileAccess.file_exists(path):
		push_error("Overworld layout %s is missing" % path)
		return lay
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("Overworld layout %s doesn't parse" % path)
		return lay
	lay.setup(parsed as Dictionary)
	return lay


func ok() -> bool:
	return not pts.is_empty() and not outline.is_empty()


func setup(d: Dictionary) -> void:
	data = d
	seed_value = int(d.get("seed", 11))
	var land: Dictionary = d.get("land", {})
	for p: Array in land.get("outline", []):
		outline.append(Vector2(p[0], p[1]))
	for w: Dictionary in land.get("water", []):
		var poly := PackedVector2Array()
		for p: Array in w.get("poly", []):
			poly.append(Vector2(p[0], p[1]))
		waters.append(poly)
		water_names.append(String(w.get("name", w.get("id", ""))))
	for b: Dictionary in d.get("biomes", []):
		biome_ids.append(String(b.get("id", "")))
		biome_p.append(Vector2(b["p"][0], b["p"][1]))
		biome_r.append(float(b.get("r", 200.0)))
		biome_look.append(String(b.get("region", "")))
		biome_scatter.append(b.get("scatter", {}))
	for r: Dictionary in d.get("regions", []):
		var gates: Dictionary = r.get("gatePos", {})
		var info := {
			"id": String(r["id"]), "chain": String(r.get("chain", r["id"])), "name": String(r.get("name", r["id"])),
			"p": Vector2(r["p"][0], r["p"][1]), "radius": float(r.get("radius", 28.0)),
			"main": Vector2(gates["main"][0], gates["main"][1]), "second": Vector2(gates["second"][0], gates["second"][1]),
			"gates": r.get("gates", {}),
		}
		regions[info.id] = info
		region_by_chain[info.chain] = info.id
	for c: String in d.get("chain", []):
		chain.append(c)
	for s: Dictionary in d.get("stretches", []):
		stretches.append(s)
	for c: Dictionary in d.get("chokepoints", []):
		chokepoints[String(c["id"])] = {"id": String(c["id"]), "stretch": String(c.get("stretch", "")),
				"name": String(c.get("name", "")), "p": Vector2(c["p"][0], c["p"][1]), "half": float(c.get("half", 40.0))}
	side_spots = d.get("sideSpots", [])
	landmarks = d.get("landmarks", [])
	_resolve_looks()
	_load_roads(d.get("roads", []))
	_bounds_and_fields()


## A biome with no region of its own (the travelling ones) wears a blend of the two nearest regions' looks, named
## "a+b"; `OverworldLooks` splits the name.
func _resolve_looks() -> void:
	for i in biome_ids.size():
		if biome_look[i] != "" and regions.has(biome_look[i]):
			continue
		var near: Array = regions.keys()
		near.sort_custom(func(a: String, b: String) -> bool:
			return (regions[a].p as Vector2).distance_to(biome_p[i]) < (regions[b].p as Vector2).distance_to(biome_p[i]))
		biome_look[i] = "%s+%s" % [near[0], near[1]] if near.size() > 1 else String(near[0])


func _load_roads(roads: Array) -> void:
	for road: Dictionary in roads:
		var is_route := String(road.get("kind", "")) == "route"
		var stretch_idx := -1
		if is_route:
			for i in stretches.size():
				if String(stretches[i]["id"]) == String(road.get("stretch", "")):
					stretch_idx = i
		var rp: Array = road.get("pts", [])
		var rh: Array = road.get("half", [])
		var run := 0.0
		for i in rp.size():
			var p := Vector2(rp[i][0], rp[i][1])
			if i > 0:
				run += p.distance_to(pts[pts.size() - 1])
			pts.append(p)
			half.append(float(rh[i]) if i < rh.size() else 9.0)
			pt_stretch.append(stretch_idx)
			pt_start.append(1 if i == 0 else 0)
			arc.append(run)
	route_h.resize(pts.size())


func _bounds_and_fields() -> void:
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for p in outline:
		lo = lo.min(p)
		hi = hi.max(p)
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	bounds = Rect2(lo - Vector2(40, 40), hi - lo + Vector2(80, 80))
	_gw = int(bounds.size.x / CELL) + 1
	_gh = int(bounds.size.y / CELL) + 1
	_g0 = bounds.position
	_fd.resize(_gw * _gh)
	_fd.fill(FAR)
	_fi.resize(_gw * _gh)
	_fi.fill(0)
	var rc := int(FAR / CELL) + 1
	for i in range(0, pts.size()):
		var p := pts[i]
		var cx := int((p.x - _g0.x) / CELL)
		var cy := int((p.y - _g0.y) / CELL)
		for gy in range(maxi(cy - rc, 0), mini(cy + rc + 1, _gh)):
			var dy := _g0.y + (gy + 0.5) * CELL - p.y
			var row := gy * _gw
			for gx in range(maxi(cx - rc, 0), mini(cx + rc + 1, _gw)):
				var dx := _g0.x + (gx + 0.5) * CELL - p.x
				var dd := sqrt(dx * dx + dy * dy)
				if dd < _fd[row + gx]:
					_fd[row + gx] = dd
					_fi[row + gx] = i
	# Coast and ponds: signed distance, only where the road is near enough to matter.
	_sd_w = int(bounds.size.x / SD_CELL) + 1
	_sd_h = int(bounds.size.y / SD_CELL) + 1
	_sd_out.resize(_sd_w * _sd_h)
	_sd_water.resize(_sd_w * _sd_h)
	_sd_out.fill(-60.0)
	_sd_water.fill(-60.0)
	for gy in _sd_h:
		for gx in _sd_w:
			var p := bounds.position + Vector2(gx + 0.5, gy + 0.5) * SD_CELL
			if _road_dist_cell(p) >= FAR - 1.0:
				continue
			var i := gy * _sd_w + gx
			_sd_out[i] = _signed(outline, p)
			var best := -60.0
			for poly in waters:
				best = maxf(best, _signed(poly, p))
			_sd_water[i] = best


## Positive inside the polygon, negative outside, in metres to its nearest edge.
static func _signed(poly: PackedVector2Array, p: Vector2) -> float:
	var inside := Geometry2D.is_point_in_polygon(p, poly)
	var best := 1e9
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best if inside else -best


func _road_dist_cell(p: Vector2) -> float:
	var gx := clampi(int((p.x - _g0.x) / CELL), 0, _gw - 1)
	var gy := clampi(int((p.y - _g0.y) / CELL), 0, _gh - 1)
	return _fd[gy * _gw + gx]


func _sample(arr: PackedFloat32Array, w: int, h: int, cell: float, x: float, z: float, fallback: float) -> float:
	var fx := (x - _g0.x) / cell - 0.5
	var fz := (z - _g0.y) / cell - 0.5
	var x0 := floori(fx)
	var z0 := floori(fz)
	if x0 < 0 or z0 < 0 or x0 >= w - 1 or z0 >= h - 1:
		return fallback
	var tx := fx - x0
	var tz := fz - z0
	var i := z0 * w + x0
	return lerpf(lerpf(arr[i], arr[i + 1], tx), lerpf(arr[i + w], arr[i + w + 1], tx), tz)


## Distance to the nearest road point, in metres (capped at FAR). Exact within 24 m of a road, a smooth
## estimate beyond that.
func road_dist(x: float, z: float) -> float:
	var d := _sample(_fd, _gw, _gh, CELL, x, z, FAR)
	if d > 24.0:
		return d
	return road_exact(x, z).x


## (distance, fractional point index) of the nearest spot on a road.
func road_exact(x: float, z: float) -> Vector2:
	var p := Vector2(x, z)
	var gx := clampi(int((x - _g0.x) / CELL), 0, _gw - 1)
	var gy := clampi(int((z - _g0.y) / CELL), 0, _gh - 1)
	var i0 := _fi[gy * _gw + gx]
	var best := 1e9
	var bf := float(i0)
	var lo := maxi(i0 - 5, 0)
	var hi := mini(i0 + 5, pts.size() - 1)
	for i in range(lo, hi):
		if pt_start[i + 1] == 1:
			continue
		var a := pts[i]
		var ab := pts[i + 1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			bf = float(i) + t
	return Vector2(best, bf)


## (distance, fractional point index, walkable half-width) of the nearest road: one lookup for what the land's height
## and walkability both need.
func road_info(x: float, z: float) -> Vector3:
	var d := _sample(_fd, _gw, _gh, CELL, x, z, FAR)
	if d > 24.0:
		var i := nearest_index(x, z)
		return Vector3(d, float(i), half[i])
	var e := road_exact(x, z)
	return Vector3(e.x, e.y, road_half(e.y))


func road_height(fi: float) -> float:
	var i := clampi(floori(fi), 0, pts.size() - 1)
	var j := mini(i + 1, pts.size() - 1)
	return lerpf(route_h[i], route_h[j], fi - float(i))


func road_half(fi: float) -> float:
	var i := clampi(floori(fi), 0, pts.size() - 1)
	var j := mini(i + 1, pts.size() - 1)
	return lerpf(half[i], half[j], fi - float(i))


func nearest_index(x: float, z: float) -> int:
	var gx := clampi(int((x - _g0.x) / CELL), 0, _gw - 1)
	var gy := clampi(int((z - _g0.y) / CELL), 0, _gh - 1)
	return _fi[gy * _gw + gx]


## Metres inland (negative: in the sea).
func inland(x: float, z: float) -> float:
	return _sample(_sd_out, _sd_w, _sd_h, SD_CELL, x, z, -60.0)


## Positive inside a pond, negative outside it.
func pond(x: float, z: float) -> float:
	return _sample(_sd_water, _sd_w, _sd_h, SD_CELL, x, z, -60.0)


## How far inside the walkable land (road bands, region squares, coast) the point is, in metres; negative if it
## isn't walkable. Ponds aren't counted here: the land checks the water by its own height.
func margin(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var info := road_info(x, z)
	var m := info.z - info.x if info.x < FAR - 1.0 else -info.x
	for id: String in regions:
		var r: Dictionary = regions[id]
		m = maxf(m, float(r.radius) + 8.0 - p.distance_to(r.p))
	return minf(m, inland(x, z) - 4.0)


## The weight of every biome at a point, in order of `biome_ids` (they sum to 1). A biome weighs
## (1 - d/r)^2 inside its circle; with none in range the nearest by d/r wins.
func biome_weights(x: float, z: float) -> PackedFloat32Array:
	var p := Vector2(x, z)
	var w := PackedFloat32Array()
	w.resize(biome_ids.size())
	var total := 0.0
	var nearest := 0
	var nearest_k := 1e9
	for i in biome_ids.size():
		var k := p.distance_to(biome_p[i]) / biome_r[i]
		if k < nearest_k:
			nearest_k = k
			nearest = i
		if k < 1.0:
			w[i] = (1.0 - k) * (1.0 - k)
			total += w[i]
	if total <= 0.0001:
		w[nearest] = 1.0
		return w
	for i in w.size():
		w[i] /= total
	return w


## Where Pip stands when he comes out of a region: beside the gate the story leaves by (the second gate if a
## stretch starts there, else the main one), a few metres out from the footprint.
func exit_spot(chain_id: String) -> Vector2:
	var rid: String = region_by_chain.get(chain_id, "")
	if rid == "":
		return Vector2.ZERO
	var r: Dictionary = regions[rid]
	var gate: Vector2 = r.main
	for s: Dictionary in stretches:
		if String(s.get("from", {}).get("region", "")) == rid:
			gate = r.second if String(s["from"].get("gate", "main")) == "second" else r.main
	return gate + ((gate - (r.p as Vector2)).normalized() * 5.0)


## Where the road of `chain_id` meets its region: the gate the story arrives by.
func gate_of(chain_id: String) -> Vector2:
	var rid: String = region_by_chain.get(chain_id, "")
	return Vector2.ZERO if rid == "" else regions[rid].main
