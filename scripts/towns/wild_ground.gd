class_name WildGround
extends TownGround
## The ground of the whole of Tidesend, on one map (THE-439, docs/recipes/one-map.md): the wild country between the districts, the roads over it,
## and a rough copy of every district's own ground, for seeing it from far off. Reads data/town_maps/world_ground.json, which
## tools/town_map/world.py bakes. It answers what any TownGround does, in metres from the north-west corner of the whole.

const FILE := "res://data/town_maps/world_ground.json"
const WORLD := "res://data/town_maps/world.json"
const PIECE := 60            ## points of a road in one piece of it, about 2 m each
const SHORE := 0.9           ## how high the ground is where the middle tide's shore is taken to be
const FLAT_SIDE := 1.6       ## metres a side of a bridge is narrower than its road

static var _baked := {}      ## the file, read once: {box, cell, nx, ny, heights, roads}
static var _lock := Mutex.new()

var cell := 2
var origin := Vector2.ZERO   ## where the corner is in the world, with The Divide's at 0, 0
var spots := {}              ## district -> its rectangle, in these metres


static func _bake() -> Dictionary:
	_lock.lock()   # a district next door reads its edges from it on another thread
	if _baked.is_empty():
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		var nx := int(d["nx"])
		var n := nx * int(d["ny"])
		var raw := Marshalls.base64_to_raw(d["cm"]).decompress(n * 2, FileAccess.COMPRESSION_DEFLATE)
		var h := PackedFloat32Array()
		h.resize(n)
		var cm := 0
		for i in n:   # each is kept as the step from the one before it in its row
			cm = raw.decode_s16(i * 2) + (cm if i % nx > 0 else 0)
			h[i] = cm * 0.01
		var at: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(WORLD)) as Dictionary)["at"]
		var sizes := {}
		for id: String in at:
			sizes[id] = (JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id)) as Dictionary)["size"]
		_baked = {"sizes": sizes, "box": d["box"], "cell": int(d["cell"]), "nx": nx, "ny": int(d["ny"]), "heights": h, "roads": d["roads"],
				"at": at}
	_lock.unlock()
	return _baked


## Where a district's own corner is in the world, or the whole map's ("wild"); INF if it has no place there.
static func corner(id: String) -> Vector2:
	var at: Array = _bake()["box"].slice(0, 2) if id == "wild" else (_bake()["at"] as Dictionary).get(id, [])
	return Vector2(at[0], at[1]) if at.size() == 2 else Vector2.INF


static func districts() -> Array:
	return (_bake()["at"] as Dictionary).keys()


static func size_of(id: String) -> Vector2:
	var s: Array = _bake()["sizes"][id]
	return Vector2(s[0], s[1])


## Where the tide bell's tower stands in the world.
static func bell() -> Vector2:
	for p: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/quay.json")) as Dictionary)["pins"]:
		if p["name"] == "Bell tower":
			return corner("quay") + Vector2(p["x"], p["y"])
	return corner("quay")


## How high the baked ground is at `p` in the world: the same two triangles a cell as are drawn.
static func world_height(p: Vector2) -> float:
	var b := _bake()
	var each: int = b["cell"]
	var nx: int = b["nx"]
	var h: PackedFloat32Array = b["heights"]
	var x := clampf((p.x - float(b["box"][0])) / each, 0.0, nx - 1.001)
	var z := clampf((p.y - float(b["box"][1])) / each, 0.0, int(b["ny"]) - 1.001)
	var i := int(z) * nx + int(x)
	var fx := x - int(x)
	var fz := z - int(z)
	if fx + fz <= 1.0:
		return h[i] + (h[i + 1] - h[i]) * fx + (h[i + nx] - h[i]) * fz
	return h[i + nx + 1] + (h[i + nx] - h[i + nx + 1]) * (1.0 - fx) + (h[i + 1] - h[i + nx + 1]) * (1.0 - fz)


## The roads over it: {name, w, low, line, bridge}, in the world's metres.
static func roads() -> Array:
	return _bake()["roads"]


static func whole() -> WildGround:
	var g := WildGround.new()
	g._lay_out()
	return g


func _lay_out() -> void:
	var b := _bake()
	cell = b["cell"]
	_nx = b["nx"]
	_nz = b["ny"]
	_height = b["heights"]
	origin = Vector2(b["box"][0], b["box"][1])
	size = Vector2(_nx - 1, _nz - 1) * cell
	data = {"id": "wild", "name": "The wilds", "start": "", "shapes": [], "ways": [], "pins": []}
	for r: Dictionary in b["roads"]:
		_road(r)
	for id: String in b["at"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/%s.json" % id))
		var at := corner(id) - origin
		spots[id] = Rect2(at, Vector2(d["size"][0], d["size"][1]))
		if id != "strand_road":
			pins.append({"id": id, "kind": "building", "name": d["name"], "x": (spots[id] as Rect2).get_center().x, "y": (spots[id] as Rect2).get_center().y})
		var first := houses.size()
		for p: Dictionary in d["pins"]:
			if p["kind"] == "building":
				_add_house(at + Vector2(p["x"], p["y"]), float(p["w"]), float(p["d"]), deg_to_rad(float(p["a"])), float(p.get("h", 5.0)), String(p["name"]))
		for h: Array in d["houses"]:
			_add_house(at + Vector2(h[0], h[1]), float(h[2]), float(h[3]), float(h[4]), 3.6 + fposmod(float(h[0]) * 1.7 + float(h[1]) * 2.3, 2.6), "")
		for i in range(first, houses.size()):
			houses[i]["of"] = id
	refit()


## A road, in pieces short enough to leave out of the picture one by one, with a bridge where it goes over another.
func _road(r: Dictionary) -> void:
	var line := _points(r["line"])
	for i in line.size():
		line[i] -= origin
	var cuts: Array[Vector2i] = []
	if r.has("bridge"):
		cuts = [Vector2i(0, int(r["bridge"][0]) + 1), Vector2i(int(r["bridge"][0]), int(r["bridge"][1])), Vector2i(int(r["bridge"][1]) - 1, line.size() - 1)]
	else:
		cuts = [Vector2i(0, line.size() - 1)]
	for c in cuts.size():
		var over := c == 1
		var from := cuts[c].x
		while from < cuts[c].y:
			var to := cuts[c].y if over or cuts[c].y - from < PIECE * 3 / 2 else from + PIECE
			var part := line.slice(from, to + 1)
			var at := PackedFloat32Array([0.0])
			for i in range(1, part.size()):
				at.append(at[i - 1] + part[i].distance_to(part[i - 1]))
			var w := float(r["w"]) - (FLAT_SIDE if over else 0.0)
			ways.append({"id": "%s %d" % [r["name"], from], "name": r["name"], "kind": "bridge" if over else "mud path" if r["low"] else "street", "w": w, "open": "",
					"up": 0.4 if over else 0.0, "late": false, "over": "", "climb": 0.0, "line": part, "at": at, "box": _box(part, w * 0.5 + 0.5)})
			from = to


func _profile(w: Dictionary) -> PackedFloat32Array:
	var y := PackedFloat32Array()
	for q: Vector2 in w["line"]:   # the ground has been brought to the road already
		y.append(height(q))
	return y


# --- What stands where ---------------------------------------------------------------------------------------------------------------

func height(p: Vector2) -> float:
	return world_height(p + origin)


## Metres inside the water, as near as the slope of a shore gives it.
func water_at(p: Vector2) -> float:
	return (SHORE - height(p)) / BANK


func water_before(p: Vector2) -> float:
	return water_at(p)


## Anywhere the tide isn't too deep: out here it goes in and out over all of it.
func firm(p: Vector2) -> bool:
	return height(p) > level - PADDLE


func sandy(p: Vector2) -> bool:
	return height(p) < SHORE


func soft(_p: Vector2) -> bool:
	return false


## Metres inside the nearest road, between the corners of the ground.
func lane_at(p: Vector2) -> float:
	var f := _lane_field()
	var x := clampf(p.x / cell, 0.0, _nx - 1.001)
	var z := clampf(p.y / cell, 0.0, _nz - 1.001)
	var i := int(z) * _nx + int(x)
	return lerpf(lerpf(f[i], f[i + 1], x - int(x)), lerpf(f[i + _nx], f[i + _nx + 1], x - int(x)), z - int(z))


const OFF_LANE := -6.0
var _by_lane := PackedFloat32Array()
var kept := []               ## Rect2s where its own grass doesn't grow: what stands in it has its own

func _lane_field() -> PackedFloat32Array:
	if _by_lane.is_empty():
		var f := PackedFloat32Array()
		f.resize(_nx * _nz)
		f.fill(OFF_LANE)
		for w in ways:
			if w["kind"] == "bridge":
				continue
			var half := float(w["w"]) * 0.5
			var line: PackedVector2Array = w["line"]
			for k in line.size() - 1:
				var box := Rect2(line[k], Vector2.ZERO).expand(line[k + 1]).grow(half - OFF_LANE)
				for z in range(maxi(0, ceili(box.position.y / cell)), mini(_nz - 1, floori(box.end.y / cell)) + 1):
					for x in range(maxi(0, ceili(box.position.x / cell)), mini(_nx - 1, floori(box.end.x / cell)) + 1):
						var q := Vector2(x, z) * cell
						var i := z * _nx + x
						f[i] = maxf(f[i], half - q.distance_to(Geometry2D.get_closest_point_to_segment(q, line[k], line[k + 1])))
		_by_lane = f
	return _by_lane


func bare(p: Vector2) -> bool:
	return kept.any(func(r: Rect2) -> bool: return r.has_point(p))


func outside(_p: Vector2) -> bool:
	return false


# --- Drawing it, in squares ----------------------------------------------------------------------------------------------------------

## One square of it, `side` cells across from corner cell `from`, a corner every `every` cells, with a skirt so that no gap shows beside a finer one.
func square(from: Vector2i, side: int, every: int) -> ArrayMesh:
	var n := side / every + 1
	var v := PackedVector3Array()
	var norm := PackedVector3Array()
	var uv := PackedVector2Array()   # metres inside the nearest road (wild_ground.gdshader)
	var lanes := _lane_field()
	var idx := PackedInt32Array()
	for z in n:
		for x in n:
			var gx := mini(from.x + x * every, _nx - 1)
			var gz := mini(from.y + z * every, _nz - 1)
			var y := _height[gz * _nx + gx]
			var up := Vector3(_height[gz * _nx + maxi(gx - 1, 0)] - _height[gz * _nx + mini(gx + 1, _nx - 1)], 2.0 * cell,
					_height[maxi(gz - 1, 0) * _nx + gx] - _height[mini(gz + 1, _nz - 1) * _nx + gx]).normalized()
			v.append(Vector3(gx * cell, y, gz * cell))
			norm.append(up)
			uv.append(Vector2(lanes[gz * _nx + gx], 0.0))
	for z in n - 1:
		for x in n - 1:
			var i := z * n + x
			for j: int in [i, i + 1, i + n, i + 1, i + n + 1, i + n]:
				idx.append(j)
	for e: Array in [[0, 1], [n - 1, n], [n * n - 1, -1], [n * (n - 1), -n]]:   # once round
		var first := v.size()
		for k in n:
			var i: int = e[0] + e[1] * k
			v.append(v[i] + Vector3.DOWN * 0.8 * every)
			norm.append(norm[i])
			uv.append(uv[i])
			if k > 0:
				var a: int = i - e[1]
				for j: int in [a, first + k - 1, first + k, a, first + k, i]:
					idx.append(j)
	var a := _arrays(v, norm, PackedColorArray(), idx)
	a[Mesh.ARRAY_COLOR] = null
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## The water, in parts: over the wild itself (""), and over each district, for when that isn't built. Finer along the shores and at a district's edge.
func water_parts(holes: Dictionary) -> Dictionary:
	var parts := {}
	const BIG := 8   # cells
	for z in range(0, _nz - 1, BIG):
		for x in range(0, _nx - 1, BIG):
			_water_quad(Vector2i(x, z), BIG, holes, parts)
	var out := {}
	for id: String in parts:
		out[id] = _wet_mesh(parts[id][0], parts[id][1], parts[id][2])
	return out


func _water_quad(at: Vector2i, side: int, holes: Dictionary, parts: Dictionary) -> void:
	var box := Rect2(Vector2(at) * cell, Vector2.ONE * side * cell)
	var of := ""
	var cut := false
	for id: String in holes:
		var r: Rect2 = holes[id]
		if r.intersects(box):
			of = id
			cut = cut or not r.encloses(box)
	var low := INF
	var high := -INF
	for z in range(at.y, mini(at.y + side, _nz - 1) + 1):
		for x in range(at.x, mini(at.x + side, _nx - 1) + 1):
			low = minf(low, _height[z * _nx + x])
			high = maxf(high, _height[z * _nx + x])
	if low > LEVELS["high"] + 0.05:
		return
	if side > 1 and (cut or (side > 2 and high > -2.5)):
		for k in 4:
			var from := at + Vector2i(k % 2, k / 2) * (side / 2)
			if from.x < _nx - 1 and from.y < _nz - 1:
				_water_quad(from, side / 2, holes, parts)
		return
	if not parts.has(of):
		parts[of] = [PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
	var part: Array = parts[of]
	var v: PackedVector3Array = part[0]
	var uv: PackedVector2Array = part[1]
	var idx: PackedInt32Array = part[2]
	var n := v.size()
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var q := Vector2i(mini(at.x + c.x * side, _nx - 1), mini(at.y + c.y * side, _nz - 1))
		var y := _height[q.y * _nx + q.x]
		v.append(Vector3(q.x * cell, 0.0, q.y * cell))
		uv.append(Vector2(clampf((SHORE - y) / BANK, -8.0, 12.0), y))
	for k: int in [0, 1, 2, 0, 2, 3]:
		idx.append(n + k)
	part[0] = v
	part[1] = uv
	part[2] = idx


## The same square to walk on, but for whatever lies in one of `holes`.
func square_faces(from: Vector2i, side: int, holes: Array[Rect2]) -> PackedVector3Array:
	var box := Rect2(Vector2(from) * cell, Vector2.ONE * side * cell)
	var near := holes.filter(func(r: Rect2) -> bool: return r.intersects(box))
	var f := PackedVector3Array()
	for z in range(from.y, mini(from.y + side, _nz - 1)):
		for x in range(from.x, mini(from.x + side, _nx - 1)):
			var mid := Vector2(x + 0.5, z + 0.5) * cell
			var out := true
			for r: Rect2 in near:
				out = out and not r.has_point(mid)
			if not out:
				continue
			var i := z * _nx + x
			for j: int in [i, i + 1, i + _nx, i + 1, i + _nx + 1, i + _nx]:
				f.append(Vector3(j % _nx * cell, _height[j], j / _nx * cell))
	return f


## A district from far off: its houses as plain boxes.
func boxes(id: String) -> ArrayMesh:
	var all := houses
	houses = all.filter(func(h: Dictionary) -> bool: return h["of"] == id)
	var m := houses_mesh()
	houses = all
	return m


## The whole of it for the map screen, a pixel a cell, from `pad` metres outside it.
func painted_map(pad: int) -> Image:
	var off := pad / cell
	var w := _nx - 1 + off * 2
	var h := _nz - 1 + off * 2
	var px := PackedByteArray()
	px.resize(w * h * 4)   # clear where it is land
	var sea := Color("8fb9b4")
	var mud := Color("c4ac7c")
	for z in h:
		var row := clampi(z - off, 0, _nz - 1) * _nx
		for x in w:
			var y := _height[row + clampi(x - off, 0, _nx - 1)]
			if y > 0.55:
				continue
			var c := mud if y > LEVELS["low"] else sea
			var i := (z * w + x) * 4
			px[i] = c.r8
			px[i + 1] = c.g8
			px[i + 2] = c.b8
			px[i + 3] = 255
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, px)


## The sea past the edge of the baked ground: four sheets.
func sea_mesh(_hole := Rect2(), out := 900.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r: Rect2 in [Rect2(-out, -out, size.x + out * 2.0, out), Rect2(-out, size.y, size.x + out * 2.0, out), Rect2(-out, 0, out, size.y), Rect2(size.x, 0, out, size.y)]:
		var n := v.size()
		for q: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			v.append(Vector3(q.x, 0.0, q.y))
			uv.append(Vector2(12.0, BED))
		for c: int in [0, 1, 2, 0, 2, 3]:
			idx.append(n + c)
	return _wet_mesh(v, uv, idx)
