extends RefCounted
## Ground height for the 3D district builder (scripts/district_3d.gd): the low land (raised squares and streets up to
## SKIRT_MAX m, which stand at their height and fall away smoothly to their neighbours, instead of a cliff-sided mesa;
## inverse-distance weighting from every walkable rim, so the paving is exact and the land between is smooth),
## rolling hills in the open meadow between squares, pond bowls, and the mountain rim at the region's boundary circle.
## One function, `height(p)`, answers for Pip, the camera, props and the ground mesh alike, so they always agree.
## Also builds the ground mesh in tiles (flat tiles are a single quad) and the street ramp/stair ribbons.
##
## Cheap by design: features and streets are bucketed on a 64 m grid, so a height query looks at a handful of
## neighbours, never the whole region (the Wickwater has about 130 squares and streets).

const SKIRT_MAX := 6.0          # raised features above this stay on the old mesa and causeway
const REACH := 45.0             # how far a square's or street's height pulls on the land around it
const W_GROUND := 0.0011        # the pull of sea level (about 30 m): far from every square the land is flat
const CELL := 64.0
const BASE := -0.04
const UNDER_STONES := 0.22      # half a stair tread and a bit
const TILE := 48.0
const TILE_N := 8
const TILE_N_WATER := 24         # tiles with a shoreline: 2 m cells, so the drawn bank matches height(p)
const HILL_MAX := 7.3
const SHOULDER := 9.0           # the hills start this far from a square or street: the houses along it (8 m deep) stand on the level
const RIM_H := 46.0
const HILL_W := 34.0            # a mesa, causeway or climb runs out into the low land over this many metres (THE-285) ...
const HILL_LIP := 0.35          # ... from this far under its rim, so the drawn slope never pokes through its flat top
const HILL_STEEP := 0.55        # steeper than this (squeezed between the high ground and a low street or pond) is a bank, not a walk
const STAIR_SLOPE := 0.3        # a stair flight climbs this many metres a metre
const STAIR_MIN_RISE := 1.2     # a street rising less than this is a plain ramp

var street_half := 5.0
var open_world := false
var bc := Vector2.ZERO          # boundary circle
var br := 0.0
var ponds: Array[Dictionary] = []   # {c, r}; a big lake also has lake: true
var lakes: Array[Dictionary] = []   # set before setup(): {c, r} big lakes, added to ponds so the land makes a bowl and trees keep out
var high: Array[Dictionary] = []    # set before setup(): the raised land of the builder, {c, r, y}, {a, b, ya, yb, half} or a climb {x, from_z, slope, max, half_w, far}
var _hgrid := {}                    # `high` by 64 m cell
var _is_low := PackedByteArray()    # per def: 1 where the hillsides must leave the ground alone
var _low_land := false
var _defs: Array[Dictionary] = []   # walkable squares and streets
var _dy: Array[Dictionary] = []     # per def: {y} for a square, {ya, yb, len} for a street (heights on the low land, else 0)
var _dgrid := {}
var _noise := FastNoiseLite.new()
var _noise2 := FastNoiseLite.new()


static func street_y(ya: float, yb: float, length: float, t: float) -> float:
	var rise := absf(yb - ya)
	if rise < STAIR_MIN_RISE:
		return lerpf(ya, yb, clampf(t, 0.0, 1.0))
	var flight := rise / STAIR_SLOPE
	var s := t * length
	var s0 := (length - flight) * 0.5
	return lerpf(ya, yb, clampf((s - s0) / maxf(flight, 0.01), 0.0, 1.0))


func rim_start() -> float:
	return br - 34.0


## The edge of what Pip may walk: a little into the rising rim.
func walk_radius() -> float:
	return br - 32.0


var _fine := {}   ## corners of the ground tiles that need the small cells


func setup(defs: Array[Dictionary], squares: Dictionary, p_street_half: float, p_open: bool, centre: Vector2, radius: float) -> void:
	street_half = p_street_half
	open_world = p_open
	bc = centre
	br = radius
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.011
	_noise.seed = 1219
	_noise2.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise2.frequency = 0.045
	_noise2.seed = 77
	for d in defs:
		if d["kind"] == "meadow":
			continue
		_defs.append(d)
		if d["kind"] == "square":
			var sy := float(squares[d["id"]]["y"])
			_dy.append({"y": sy if sy <= SKIRT_MAX else 0.0})
		else:
			var sst: Dictionary = d["st"]
			var big := maxf(float(sst["ya"]), float(sst["yb"])) > SKIRT_MAX and not sst.has("wind")
			_dy.append({"ya": 0.0 if big else float(sst["ya"]), "yb": 0.0 if big else float(sst["yb"]), "len": (d["a"] as Vector2).distance_to(d["b"])})
		var lo: Vector2
		var hi: Vector2
		if d["kind"] == "square":
			var r := float(d["r"]) + REACH
			lo = (d["c"] as Vector2) - Vector2(r, r)
			hi = (d["c"] as Vector2) + Vector2(r, r)
		else:
			var a: Vector2 = d["a"]
			var b: Vector2 = d["b"]
			var pad := street_half + REACH
			lo = Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(pad, pad)
			hi = Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(pad, pad)
		_bucket(_dgrid, _defs.size() - 1, lo, hi)
		if (d["kind"] == "square" and float(_dy[_dy.size() - 1]["y"]) > 0.01) or (d["kind"] == "street" and maxf(float(_dy[_dy.size() - 1]["ya"]), float(_dy[_dy.size() - 1]["yb"])) > 0.01):
			_low_land = true
		_is_low.append(0 if _on_high(d) else 1)
	for i in high.size():
		var box := _high_box(high[i]).grow(HILL_W)
		_bucket(_hgrid, i, box.position, box.end)
	if open_world:
		_place_ponds()
	for i in _defs.size():   # 6 m cells cut across a street that climbs, and grass came up through its stones (THE-294)
		if _climbs(i):
			var a: Vector2 = _defs[i]["a"]
			var b: Vector2 = _defs[i]["b"]
			var n := maxi(int(a.distance_to(b) / 4.0), 1)
			for k in n + 1:
				var p := a.lerp(b, float(k) / n)
				for off: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					_fine[((p + off * (street_half + 2.0)) / TILE).floor() * TILE] = true


## Does this square or street belong to the high land itself (a mesa's square, a street up the climb)?
func _on_high(d: Dictionary) -> bool:
	if d.has("st") and (d["st"] as Dictionary).has("wind"):
		return maxf(float(d["st"]["ya"]), float(d["st"]["yb"])) > SKIRT_MAX
	var ends: Array = [d["c"]] if d["kind"] == "square" else [d["a"], d["b"]]
	for h in high:
		for e: Vector2 in ends:
			var at := _high_at(h, e)
			if at.x < 0.01 and at.y > 1.5 and (h.has("from_z") or at.y > SKIRT_MAX):
				return true
	return false


func _high_box(h: Dictionary) -> Rect2:
	if h.has("c"):
		return Rect2(h["c"], Vector2.ZERO).grow(float(h["r"]))
	if h.has("a"):
		return Rect2(h["a"], Vector2.ZERO).expand(h["b"]).grow(float(h["half"]))
	var hw := float(h["half_w"])
	return Rect2(float(h["x"]) - hw, float(h["far"]), hw * 2.0, float(h["from_z"]) - float(h["far"]))


## (metres from p to this piece of high land, 0 on it; its height at the nearest point)
func _high_at(h: Dictionary, p: Vector2) -> Vector2:
	if h.has("c"):
		return Vector2(maxf(p.distance_to(h["c"]) - float(h["r"]), 0.0), float(h["y"]))
	if h.has("a"):
		var a: Vector2 = h["a"]
		var ab: Vector2 = (h["b"] as Vector2) - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		return Vector2(maxf(p.distance_to(a + ab * t) - float(h["half"]), 0.0), lerpf(float(h["ya"]), float(h["yb"]), t))
	var q := Vector2(clampf(p.x, float(h["x"]) - float(h["half_w"]), float(h["x"]) + float(h["half_w"])), clampf(p.y, float(h["far"]), float(h["from_z"])))
	return Vector2(p.distance_to(q), clampf((float(h["from_z"]) - q.y) * float(h["slope"]), 0.0, float(h["max"])))


## The grassy hillside under and around the high land at p: x its height (0 where there is none), y how steeply it runs.
## `room` is how far the nearest low street, square or pond is, less the level ground its houses need: the slope ends there.
func _hillside(p: Vector2, room: float) -> Vector2:
	var out := Vector2.ZERO
	var list: PackedInt32Array = _hgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array())
	for i in list:
		var at := _high_at(high[i], p)
		var top := at.y - HILL_LIP
		if top <= 0.0 or at.x >= HILL_W:
			continue
		var run := minf(HILL_W, at.x + room)
		# squeezed out, the hill stays low under the high land's own edge too, or the drawn slope would bury the street below
		top *= smoothstep(0.0, 10.0, run)
		var y := top if at.x <= 0.0 else top * (1.0 - smoothstep(0.0, 1.0, at.x / maxf(run, 0.01)))
		if y > out.x:
			out = Vector2(y, 0.0 if at.x <= 0.0 else top / maxf(run, 0.01))
	return out


## True on a bank too steep to walk, where the high land falls straight to a low street.
func too_steep(p: Vector2) -> bool:
	return not high.is_empty() and _hillside(p, _room(p)).y > HILL_STEEP


func _room(p: Vector2) -> float:
	var best := REACH
	for i: int in _dgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array()):
		if _is_low[i] == 1:
			best = minf(best, def_dist(_defs[i], p))
	for pd in ponds:
		best = minf(best, p.distance_to(pd["c"]) - float(pd["r"]) - 12.0 + SHOULDER)
	return maxf(best - SHOULDER, 0.0)


func has_low_land() -> bool:
	return _low_land


func _bucket(grid: Dictionary, idx: int, lo: Vector2, hi: Vector2) -> void:
	for gx in range(int(floor(lo.x / CELL)), int(floor(hi.x / CELL)) + 1):
		for gy in range(int(floor(lo.y / CELL)), int(floor(hi.y / CELL)) + 1):
			var k := Vector2i(gx, gy)
			var arr: PackedInt32Array = grid.get(k, PackedInt32Array())
			arr.append(idx)
			grid[k] = arr


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func def_dist(d: Dictionary, p: Vector2) -> float:
	if d["kind"] == "square":
		return p.distance_to(d["c"]) - float(d["r"]) - 2.5
	return _seg_dist(p, d["a"], d["b"]) - street_half


## Distance from p to the nearest walkable square or street rim (negative inside); INF when none is near.
func dmin(p: Vector2) -> float:
	var best := INF
	var list: PackedInt32Array = _dgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array())
	for i in list:
		best = minf(best, def_dist(_defs[i], p))
	return best


## Distance from p to the nearest paved ground: a square's paving disc (`paving` maps a square id to its paving radius,
## 0 for none) or a street strip. Dirt and grass don't count, so grass tufts may stand on them.
func dmin_paved(p: Vector2, paving: Dictionary) -> float:
	var best := INF
	var list: PackedInt32Array = _dgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array())
	for i in list:
		var d: Dictionary = _defs[i]
		if d["kind"] == "square":
			var pr := float(paving.get(d["id"], 0.0))
			if pr > 0.0:
				best = minf(best, p.distance_to(d["c"]) - pr)
		else:
			best = minf(best, _seg_dist(p, d["a"], d["b"]) - street_half)
	return best


func _place_ponds() -> void:
	for lk in lakes:
		ponds.append({"c": lk["c"], "r": float(lk["r"]), "lake": true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var step := 84.0
	var x := bc.x - br
	while x < bc.x + br:
		var z := bc.y - br
		while z < bc.y + br:
			var p := Vector2(x + rng.randf_range(-22.0, 22.0), z + rng.randf_range(-22.0, 22.0))
			var r := rng.randf_range(6.5, 10.5)
			var near_lake := false
			for lk in lakes:
				near_lake = near_lake or p.distance_to(lk["c"]) < float(lk["r"]) + 30.0
			if p.distance_to(bc) < rim_start() - 40.0 and dmin(p) > 34.0 and rng.randf() < 0.45 and not near_lake:  # (lake last: keeps the old random sequence)
				ponds.append({"c": p, "r": r})
			z += step
		x += step


func _hill(p: Vector2) -> float:
	var n := clampf(_noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5, 0.0, 1.0)
	return n * HILL_MAX - 0.8 + _noise2.get_noise_2d(p.x, p.y) * 0.35


## The height of the land at p (m above the paving plane), without mesas, causeways or the stair-alley climb.
func height(p: Vector2) -> float:
	var wsum := W_GROUND
	var ysum := 0.0
	var best := INF
	var list: PackedInt32Array = _dgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array())
	for i in list:
		var d := def_dist(_defs[i], p)
		best = minf(best, d)
		d = maxf(d, 0.0)
		if d >= REACH:
			continue
		var e := _dy[i]
		var cy: float
		if e.has("y"):
			cy = float(e["y"])
		else:
			var a: Vector2 = _defs[i]["a"]
			var b: Vector2 = _defs[i]["b"]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			cy = street_y(float(e["ya"]), float(e["yb"]), float(e["len"]), t)
		var f := 1.0 - d / REACH
		var w := f * f / ((d + 0.01) * (d + 0.01))
		wsum += w
		ysum += w * cy
	var y := ysum / wsum
	if not open_world:
		return y
	var dc := p.distance_to(bc)
	var w2 := smoothstep(SHOULDER, SHOULDER + 22.0, best) * (1.0 - smoothstep(rim_start() - 12.0, rim_start() + 6.0, dc))
	var h := _hill(p) * w2
	for pd in ponds:
		var q := p.distance_to(pd["c"])
		var rr := float(pd["r"])
		if q < rr + 12.0:
			var s := smoothstep(rr * (0.85 if pd.get("lake", false) else 0.5), rr + 12.0, q)
			h = lerpf(h, lerpf(-1.5, h, s), smoothstep(0.0, 5.0, best))   # a square or street by the shore keeps its level
			y = lerpf(0.0, y, s)
	y += h
	if dc > rim_start():
		y += RIM_H * smoothstep(rim_start(), br, dc) * (0.75 + 0.5 * (_noise2.get_noise_2d(p.x * 0.6, p.y * 0.6) * 0.5 + 0.5))
	if _hgrid.has(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))):
		var up := _hillside(p, _room(p)).x
		if up > 0.0:   # (a hollow beyond the hill keeps its depth)
			y = maxf(y, up)
	return y


## The height of the land as it is drawn at p: `tile_arrays` only samples height() every few metres and joins the dots with flat
## triangles, so a wall or a foot that must meet the picture asks this. (Not the climbs, mesas or causeways.)
func drawn(p: Vector2) -> float:
	var o := (p / TILE).floor() * TILE
	var cs := TILE / float(_tile_cells(o))
	var q := (p - o) / cs
	var c := q.floor()
	var f := q - c
	var b := _dot(o + (c + Vector2(1, 0)) * cs)
	var d := _dot(o + (c + Vector2(0, 1)) * cs)
	if f.x + f.y <= 1.0:
		return _dot(o + c * cs) * (1.0 - f.x - f.y) + b * f.x + d * f.y + BASE
	return _dot(o + (c + Vector2.ONE) * cs) * (f.x + f.y - 1.0) + b * (1.0 - f.y) + d * (1.0 - f.x) + BASE


## One corner of the drawn mesh: the land, let down a little under a climbing street's stones so none of it shows through them.
func _dot(p: Vector2) -> float:
	var y := height(p)
	if _fine.has((p / TILE).floor() * TILE):
		for i: int in _dgrid.get(Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL))), PackedInt32Array()):
			if _climbs(i) and _seg_dist(p, _defs[i]["a"], _defs[i]["b"]) < street_half - 0.7:
				return y - UNDER_STONES
	return y


func _climbs(i: int) -> bool:
	return _dy[i].has("ya") and absf(float(_dy[i]["ya"]) - float(_dy[i]["yb"])) > 0.3


func _tile_cells(o: Vector2) -> int:
	if _fine.has(o):
		return TILE_N_WATER
	for pd in ponds:
		if (o + Vector2(TILE, TILE) * 0.5).distance_to(pd["c"]) < float(pd["r"]) + 12.0 + TILE * 0.71:
			return TILE_N_WATER
	return TILE_N


# --- Ground mesh ----------------------------------------------------------------------------------------------

## Tile origins (x, z of the corner) covering the boundary circle.
func tile_origins() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x0 := floorf((bc.x - br) / TILE) * TILE
	var z0 := floorf((bc.y - br) / TILE) * TILE
	var x := x0
	while x < bc.x + br:
		var z := z0
		while z < bc.y + br:
			var centre := Vector2(x, z) + Vector2(TILE, TILE) * 0.5
			if centre.distance_to(bc) < br + TILE * 0.8:
				out.append(Vector2(x, z))
			z += TILE
		x += TILE
	return out


## Where a tile of small cells meets one of big cells, its edge takes the big cells' straight lines, or a slit shows between.
func _sew_edges(o: Vector2, hs: PackedFloat32Array, m: int, n: int) -> PackedFloat32Array:
	var ratio := TILE_N_WATER / TILE_N
	for e in 4:
		var out: Vector2 = [Vector2(-TILE, 0), Vector2(TILE, 0), Vector2(0, -TILE), Vector2(0, TILE)][e]
		if _tile_cells(o + out) != TILE_N:
			continue
		var fixed := 1 if e % 2 == 0 else n + 1
		for i in n + 1:
			var k := i % ratio
			if k == 0:
				continue
			var at0 := i - k + 1
			var at1 := at0 + ratio
			var h0 := hs[at0 * m + fixed] if e < 2 else hs[fixed * m + at0]
			var h1 := hs[at1 * m + fixed] if e < 2 else hs[fixed * m + at1]
			hs[((i + 1) * m + fixed) if e < 2 else (fixed * m + i + 1)] = lerpf(h0, h1, float(k) / ratio)
	return hs


static var _kept_key := 0
static var _kept: Array[ArrayMesh] = []
const KEEP := "user://ground_tiles.dat"


## Every ground tile's mesh, in the order of `origins`. Working out the heights takes about 2 s for Wickwater with everything
## else standing still, so the last district's are kept: in memory for the way back from a minigame, on disk for the next start.
func tile_meshes(origins: Array[Vector2]) -> Array[ArrayMesh]:
	# the script's own fingerprint is in the key, so an update that changes the land never meets old tiles
	var path := "res://scripts/district_terrain.gd"
	var key := hash([_defs, _dy, high, ponds, open_world, street_half, bc, br, origins, FileAccess.get_md5(path if FileAccess.file_exists(path) else path + "c")])
	if key == _kept_key and _kept.size() == origins.size():
		return _kept
	var made := _read_tiles(key, origins.size())
	if made.is_empty():
		for o in origins:
			made.append(tile_arrays(o))
		_write_tiles(key, made)
	var out: Array[ArrayMesh] = []
	for arrays: Array in made:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.append(mesh)
	_kept_key = key
	_kept = out
	return out


func _read_tiles(key: int, count: int) -> Array:
	var file := FileAccess.open_compressed(KEEP, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(KEEP) else null
	if file == null or file.get_length() < 16 or file.get_64() != key:
		return []
	var got: Variant = file.get_var()
	if not got is Array or (got as Array).size() != count:
		return []
	for arrays: Variant in got:
		if not arrays is Array or (arrays as Array).size() != Mesh.ARRAY_MAX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array \
				or not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			return []
	return got


func _write_tiles(key: int, made: Array) -> void:
	var file := FileAccess.open_compressed(KEEP, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file != null:   # a full or locked disk only means working them out again
		file.store_64(key)
		file.store_var(made)


## One ground tile's surface: flat tiles are two triangles. Triangles wind clockwise seen from above.
func tile_arrays(o: Vector2) -> Array:
	var n := _tile_cells(o)
	var cs := TILE / float(n)
	var hs := PackedFloat32Array()
	var m := n + 3
	hs.resize(m * m)
	var flat := true
	for j in m:
		for i in m:
			var h := _dot(o + Vector2(i - 1, j - 1) * cs)
			hs[j * m + i] = h
			if absf(h) > 0.004:
				flat = false
	if n == TILE_N_WATER:
		hs = _sew_edges(o, hs, m, n)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	if flat:
		for c in [Vector2(0, 0), Vector2(TILE, 0), Vector2(0, TILE), Vector2(TILE, TILE)]:
			verts.append(Vector3(o.x + c.x, BASE, o.y + c.y))
			norms.append(Vector3.UP)
		idx.append_array(PackedInt32Array([0, 1, 2, 1, 3, 2]))
	else:
		for j in n + 1:
			for i in n + 1:
				var k := (j + 1) * m + (i + 1)
				verts.append(Vector3(o.x + i * cs, hs[k] + BASE, o.y + j * cs))
				var dx := hs[k + 1] - hs[k - 1]
				var dz := hs[k + m] - hs[k - m]
				norms.append(Vector3(-dx, 2.0 * cs, -dz).normalized())
		for j in n:
			for i in n:
				var a := j * (n + 1) + i
				var b := a + 1
				var c2 := a + n + 1
				var d2 := c2 + 1
				idx.append_array(PackedInt32Array([a, b, c2, b, d2, c2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


## A paved ribbon along a street that rises or falls: a smooth ramp, or, where the rise is large, a flight of
## stairs (treads of 0.3 m). Each piece is its own quad, so there is no shared-vertex bookkeeping.
func ribbon_mesh(a: Vector2, b: Vector2, ya: float, yb: float, half: float) -> ArrayMesh:
	var len_ := a.distance_to(b)
	var dir := (b - a).normalized()
	var side := Vector2(-dir.y, dir.x) * half
	var stairs := absf(yb - ya) >= STAIR_MIN_RISE
	var steps := maxi(int(ceil(len_ / (0.5 if stairs else 2.0))), 2)
	var tread := 0.3
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var prev_top := -1000.0
	for s in steps:
		var t0 := float(s) / float(steps)
		var t1 := float(s + 1) / float(steps)
		var p0 := a.lerp(b, t0)
		var p1 := a.lerp(b, t1)
		var y0 := street_y(ya, yb, len_, t0)
		var y1 := street_y(ya, yb, len_, t1)
		# near a square the land leaves the street's own line, and the stones go with it (THE-294)
		if stairs:
			var mid := (p0 + p1) * 0.5
			y0 = roundf(maxf(street_y(ya, yb, len_, (t0 + t1) * 0.5), height(mid)) / tread) * tread
			y1 = y0
		else:
			for k in 5:
				var across := side * (float(k) / 2.0 - 1.0)
				y0 = maxf(y0, drawn(p0 + across))
				y1 = maxf(y1, drawn(p1 + across))
		y0 += 0.05
		y1 += 0.05
		var base := verts.size()
		verts.append(Vector3(p0.x - side.x, y0, p0.y - side.y))
		verts.append(Vector3(p0.x + side.x, y0, p0.y + side.y))
		verts.append(Vector3(p1.x - side.x, y1, p1.y - side.y))
		verts.append(Vector3(p1.x + side.x, y1, p1.y + side.y))
		var up_n := Vector3(-dir.x * (y0 - y1), len_ / float(steps), -dir.y * (y0 - y1)).normalized() if not stairs else Vector3.UP
		for k in 4:
			norms.append(up_n)
		# clockwise from above: x right, z toward the viewer: (0,0) -> (1,0) -> (0,1) where u runs across (+side) and v along
		var l0 := verts[base]
		var r0 := verts[base + 1]
		var cross_z := (r0.x - l0.x) * (verts[base + 2].z - l0.z) - (r0.z - l0.z) * (verts[base + 2].x - l0.x)
		if cross_z > 0.0:
			idx.append_array(PackedInt32Array([base, base + 1, base + 2, base + 1, base + 3, base + 2]))
		else:
			idx.append_array(PackedInt32Array([base, base + 2, base + 1, base + 1, base + 2, base + 3]))
		if stairs and prev_top > -999.0 and absf(y0 - prev_top) > 0.01:
			var rb := verts.size()
			var lo_y := minf(y0, prev_top)
			var hi_y := maxf(y0, prev_top)
			verts.append(Vector3(p0.x - side.x, lo_y, p0.y - side.y))
			verts.append(Vector3(p0.x + side.x, lo_y, p0.y + side.y))
			verts.append(Vector3(p0.x - side.x, hi_y, p0.y - side.y))
			verts.append(Vector3(p0.x + side.x, hi_y, p0.y + side.y))
			var face := Vector3(-dir.x, 0, -dir.y) if y0 > prev_top else Vector3(dir.x, 0, dir.y)
			for k in 4:
				norms.append(face)
			# the riser faces back down the flight when rising: pick the winding that faces `face`
			var e1 := verts[rb + 1] - verts[rb]
			var e2 := verts[rb + 2] - verts[rb]
			var n := e2.cross(e1)   # clockwise-front: normal is e2 x e1 for (0,1,2)
			if n.dot(face) > 0.0:
				idx.append_array(PackedInt32Array([rb, rb + 1, rb + 2, rb + 1, rb + 3, rb + 2]))
			else:
				idx.append_array(PackedInt32Array([rb, rb + 2, rb + 1, rb + 1, rb + 2, rb + 3]))
		prev_top = y0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
