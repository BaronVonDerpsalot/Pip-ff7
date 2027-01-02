class_name TownScatter
extends Node3D
## Rocks, boulders, gravel, shrubs and scruffy bits strewn over a Tidesend town's bare ground (docs/recipes/town-scatter.md). A district names
## its own ingredients (`_scatter()` in its script), as so many to a hectare of dry ground, and they find their own places: rocks and stones
## under the cliff and along the shore, shrubs at the edge of the wood. Every rock is cut on the spot, in the cliff's own stone.
## It draws its own numbers and comes last, so nothing that stood there before moves. Whatever is big enough to bump into becomes a plot
## on TownGround with "rock" set. Nothing is put on a way, a square, the lap, a doorstep, or anywhere TownDressing was told to keep clear.
## What the map draws by hand goes in too: shapes on the layers "gravel" and "thicket", and pins of kind "boulder" with a radius `r`.

const WILD := "res://assets/houses/scatter/"   ## tools/plank_kit/scatter.py
const ROCK := preload("res://scripts/towns/tidesend_rock.gdshader")
const PAINT := preload("res://assets/houses/tidesend/ground_paint_base.png")
const CELL := 40.0           ## rocks are one mesh for each square of the town this big
const TALL := 0.5            ## a rock higher than this stops him; he walks over the rest
const GAP := 1.3             ## metres left between a solid thing and the next, so that he never gets wedged
const WAY := {"solid": 1.1, "soft": 0.35}      ## and from the edge of a street
const LAP := 5.6             ## and from the middle of the race
const DOORSTEP := 2.6
## A rock's rings from the foot up: how high, as a share of it, and how wide.
const BIG: Array[Vector2] = [Vector2(-0.35, 0.96), Vector2(0.28, 1.0), Vector2(0.74, 0.80), Vector2(1.0, 0.44)]
const SMALL: Array[Vector2] = [Vector2(-0.4, 0.95), Vector2(0.3, 1.0), Vector2(0.95, 0.5)]
## The plants: [model's file, metres it is seen from, smallest, biggest, wash (how the kit's garden green is toned down)]
const PLANTS := {
	"bush": [WILD + "bush.glb", 80.0, 0.7, 1.35, Vector3(0.74, 0.80, 0.72)],
	"bush_2": [WILD + "bush_2.glb", 80.0, 0.6, 1.2, Vector3(0.88, 0.80, 0.62)],
	"gorse": [WILD + "gorse.glb", 65.0, 0.8, 1.25, Vector3(0.80, 0.84, 0.70)],
	"scrub": [WILD + "scrub.glb", 45.0, 0.8, 1.3, Vector3(1.0, 0.95, 0.85)],
	"fern": [RoadDressing.KIT + "fern.glb", 45.0, 0.8, 1.4, Vector3(0.55, 0.78, 0.80)],
	"flowers": [RoadDressing.KIT + "wildflowers.glb", 38.0, 0.8, 1.3, Vector3.ONE],
	"driftwood": [RoadDressing.KIT + "driftwood.glb", 60.0, 0.6, 1.0, Vector3.ONE],
}

var ground: TownGround
var houses: PlankHouses
var dressing: TownDressing
var recipe: Dictionary
var placed := {}                     ## kind to how many
var solids: Array[Vector3] = []      ## x, z and radius of every rock that stops him
var body := StaticBody3D.new()
var stone: ShaderMaterial
var _shrubs := {}                    ## Vector2i, 2 m each -> true: where he brushes through leaves
var _plants := {}                    ## kind to its places
var _cells := {}                     ## Vector2i -> Lump
var _pebbles: Array[Transform3D] = []
var _pebble_more: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _clumps := FastNoiseLite.new()
var _hectares := 0.0
var _was := Vector3.ZERO


## The rocks of one square of the town, as one mesh, and their ink line.
class Lump:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ink_v := PackedVector3Array()
	var ink_n := PackedVector3Array()
	var ink_i := PackedInt32Array()


# --- Gravel, which is painted on the ground and so has to be known before anything stands on it ------------------------------------------

## Chooses the patches and tells the ground, which paints them (tidesend_ground.gdshader) and grows no grass there.
static func lay_gravel(town: TownGround, recipe_: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(town.data["id"]) + "gravel")
	var blobs: Array[Vector3] = []   # x, z and radius
	var want := int(float(recipe_.get("gravel", 0.0)) * _dry(town))
	var spots: Array[Vector2] = []
	for i in want * 30:
		if spots.size() >= want:
			break
		var p := Vector2(rng.randf_range(4, town.size.x - 4), rng.randf_range(4, town.size.y - 4))
		var wet := town.water_at(p)
		var liked := 0.12
		if wet > -5.0 and wet < -0.5:
			liked = 0.8                                  # shingle along the shore
		if town.lane_at(p) > -3.0 and town.lane_at(p) < 0.5:
			liked = maxf(liked, 0.55)                    # the loose edge of a street
		if town.rocks.any(func(rock: TownRock) -> bool: return rock.inside(p) > -11.0 and rock.inside(p) < -TownRock.OUT):
			liked = 1.0                                  # what has come down off the cliff
		if wet > -0.5 or rng.randf() > liked or town.house_at(p, 0.8) >= 0 or spots.any(func(q: Vector2) -> bool: return q.distance_to(p) < 13.0):
			continue
		spots.append(p)
		var way := Vector2.from_angle(rng.randf() * TAU)
		var r := rng.randf_range(1.3, 2.5)
		for k in rng.randi_range(2, 4):   # a few rounds in a crooked row
			blobs.append(Vector3(p.x, p.y, r))
			way = way.rotated(rng.randf_range(-0.7, 0.7))
			p += way * r * 1.1
			r *= rng.randf_range(0.65, 1.05)
	town.lay_gravel(blobs, _drawn(town, "gravel"))


## Shapes of a layer, as lines.
static func _drawn(town: TownGround, layer: String) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for s: Dictionary in town.data.get("shapes", []):
		if s.get("layer", "") == layer:
			out.append(town._points(s["line"]))
	return out


## Hectares of dry ground.
static func _dry(town: TownGround) -> float:
	var n := 0
	for z in range(2, int(town.size.y), 4):
		for x in range(2, int(town.size.x), 4):
			n += 1 if town.water_at(Vector2(x, z)) < -1.0 else 0
	return n * 16.0 / 10000.0


# --- Finding places ---------------------------------------------------------------------------------------------------------------------

## After every house, stall and hut has its plot, and before the plots are made solid.
func _init(town: TownGround, kit: PlankHouses, dress: TownDressing, what: Dictionary) -> void:
	ground = town
	houses = kit
	dressing = dress
	recipe = what
	name = "TownScatter"
	_rng.seed = hash(String(town.data["id"]) + "scatter")
	_clumps.seed = 23
	_clumps.frequency = 0.035
	_hectares = _dry(town)
	stone = ShaderMaterial.new()
	stone.shader = ROCK
	stone.set_shader_parameter("paint", PAINT)
	stone.set_shader_parameter("mossy", 0.45)
	add_child(body)
	for pin: Dictionary in town.data.get("pins", []):
		if pin.get("kind", "") == "boulder":
			_outcrop(Vector2(pin["x"], pin["y"]), float(pin.get("r", 1.5)))
	_strew("outcrops", 2.7, _by_rock, func(p: Vector2) -> void: _outcrop(p, _rng.randf_range(1.2, 2.1)))
	_strew("boulders", 1.2, _by_rock, _boulder)
	_strew("stones", 0.3, _by_rock, _stones)
	for line in _drawn(town, "thicket"):
		_thicket(line)
	_strew("bushes", 0.6, _by_wood, _bushes)
	_strew("gorse", 0.5, _by_sun, _drift.bind("gorse", 1, 4, 1.9))
	_strew("scrub", 0.3, _by_sun, _drift.bind("scrub", 1, 3, 1.6))
	_strew("ferns", 0.3, _by_wood, _drift.bind("fern", 3, 7, 1.7))
	_strew("flowers", 0.3, _by_sun, _drift.bind("flowers", 4, 11, 2.2))
	_strew("driftwood", 0.8, _by_shore, _drift.bind("driftwood", 1, 1, 0.0))
	_gravel_stones()
	_built()


## So many to the hectare of `what`, each at a place with `r` metres of room that `likes` (0 to 1) it.
func _strew(what: String, r: float, likes: Callable, put: Callable) -> void:
	var want := roundi(float(recipe.get(what, 0.0)) * _hectares)
	var solid := what in ["outcrops", "boulders"]
	var got := 0
	for i in want * 25:
		if got >= want:
			break
		var p := Vector2(_rng.randf_range(3, ground.size.x - 3), _rng.randf_range(3, ground.size.y - 3))
		if _rng.randf() < float(likes.call(p)) and _room(p, r, solid):
			put.call(p)
			got += 1
	placed[what] = got


## Under the cliff, on the shore and on a slope; elsewhere in loose drifts.
func _by_rock(p: Vector2) -> float:
	for rock in ground.rocks:
		var d := rock.inside(p)
		if d > -16.0 and d < 0.0:
			return 1.0
	var wet := ground.water_at(p)
	if wet > -7.0:
		return 0.55
	if ground.lane_at(p) > -3.5:
		return 0.6   # cleared off the street and left beside it
	var steep := absf(ground.height(p + Vector2(2, 0)) - ground.height(p - Vector2(2, 0))) + absf(ground.height(p + Vector2(0, 2)) - ground.height(p - Vector2(0, 2)))
	return clampf(0.16 + steep * 0.5 + maxf(0.0, _clumps.get_noise_2dv(p)) * 0.8, 0.0, 1.0)


func _by_wood(p: Vector2) -> float:
	var near := INF
	for t in dressing.trees:
		near = minf(near, t.distance_squared_to(p))
	return clampf((0.85 if near < 36.0 else 0.25) + _clumps.get_noise_2dv(p + Vector2(400, 0)) * 0.9, 0.0, 1.0)


func _by_sun(p: Vector2) -> float:
	return clampf(1.05 - _by_wood(p) + _clumps.get_noise_2dv(p + Vector2(0, 400)) * 0.8, 0.0, 1.0)


func _by_shore(p: Vector2) -> float:
	return 1.0 if ground.water_at(p) > -4.0 else 0.0


## Is the ground free `r` metres round here?
func _room(p: Vector2, r: float, solid: bool) -> bool:
	if p.x < r + 3.0 or p.y < r + 3.0 or p.x > ground.size.x - r - 3.0 or p.y > ground.size.y - r - 3.0:
		return false
	if ground.water_at(p) > -r - 0.3 or _foot(p) == INF or (solid and ground.rocks.any(func(rock: TownRock) -> bool: return rock.inside(p) > 0.0)):
		return false
	for rock in ground.rocks:
		if rock.inside(p) < 0.0 and rock.inside(p) > -TownRock.OUT - r or (rock.by_mouth(p) and rock.inside(p) < 1.0):
			return false
		if not rock.brook.is_empty() and p.distance_to(rock.brook["to"]) < 7.0 + r:
			return false
		if rock.climbs.any(func(w: Dictionary) -> bool: return p.distance_to(w["line"][-1]) < 9.0 + r):
			return false
	var gap := GAP if solid else 0.15
	for k in 9:   # a plot is only looked up by the 8 m square it is in, so ask all round
		var q := p + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * TAU / 8.0) * r)
		if ground.house_at(q, gap) >= 0 or ground.space_at(q) >= 0:
			return false
	for k: Vector3 in dressing._keep:
		if p.distance_to(Vector2(k.x, k.y)) < k.z + r:
			return false
	for d: Dictionary in houses.doors:
		var step: Vector2 = Vector2(d["at"].x, d["at"].z) + (d["out"] as Vector2) * 1.6
		if p.distance_squared_to(step) < pow(DOORSTEP + r, 2.0):
			return false
	var by: float = WAY["solid" if solid else "soft"]
	for w in ground.ways:
		if w["kind"] != "ferry" and (w["box"] as Rect2).grow(r + by).has_point(p) and houses._off(w["line"], p, false) < float(w["w"]) * 0.5 + r + by:
			return false
	for w: Dictionary in dressing._broad:
		if houses._off(w["line"], p, false) < TownDressing.BROAD + r:
			return false
	return dressing.off_lap(p) > LAP + r


## How high the ground is to stand something on: the turf on top of a cliff, or INF on its face.
func _foot(p: Vector2) -> float:
	for rock in ground.rocks:
		var d := rock.inside(p)
		if d > -TownRock.OUT:
			return rock.top(p) if d > 1.4 and not rock.bare(p) else INF
	return ground.height(p)


# --- What stands there --------------------------------------------------------------------------------------------------------------------

## Several big ones leaning together, what has broken off them, and something green in their lee.
func _outcrop(p: Vector2, r: float) -> void:
	var lean := Vector2.from_angle(_rng.randf() * TAU)   # one bed of rock: they all tip the same way
	_rock(p, r, r * _rng.randf_range(0.95, 1.4), lean)
	var turn := _rng.randf() * TAU
	for i in _rng.randi_range(2, 3):
		turn += _rng.randf_range(1.5, 2.4)
		var small := r * _rng.randf_range(0.4, 0.66)
		var q := p + Vector2.from_angle(turn) * r * 0.95
		if _clear(q, small):
			_rock(q, small, small * _rng.randf_range(0.8, 1.35), lean)
	_litter(p, r, _rng.randi_range(5, 9))
	for i in 2:
		_plant("bush" if _rng.randf() < 0.6 else "bush_2", p + Vector2.from_angle(turn + 1.2 + i * 0.6) * (r * 1.35), 0.8)


func _boulder(p: Vector2) -> void:
	var r := _rng.randf_range(0.55, 1.2)
	_rock(p, r, r * _rng.randf_range(0.8, 1.25), Vector2.from_angle(_rng.randf() * TAU))
	_litter(p, r, _rng.randi_range(2, 5))
	if _rng.randf() < 0.45:
		_plant("bush_2" if _rng.randf() < 0.5 else "scrub", p + Vector2.from_angle(_rng.randf() * TAU) * r * 1.3, 0.75)


func _stones(p: Vector2) -> void:
	_litter(p, 0.1, _rng.randi_range(3, 7), 1.5)


## Small stones round something.
func _litter(p: Vector2, r: float, n: int, out := 1.3) -> void:
	for i in n:
		var q := p + Vector2.from_angle(_rng.randf() * TAU) * (r * 1.05 + out * pow(_rng.randf(), 1.6))
		var small := _rng.randf_range(0.14, 0.46)
		if _clear(q, small):
			_rock(q, small, small * _rng.randf_range(0.55, 1.0), Vector2.from_angle(_rng.randf() * TAU))


func _bushes(p: Vector2) -> void:
	var kind := "bush" if _rng.randf() < 0.6 else "bush_2"
	for i in _rng.randi_range(1, 4):
		_plant(kind, p + Vector2.from_angle(_rng.randf() * TAU) * (0.0 if i == 0 else _rng.randf_range(0.9, 2.0)))


func _drift(p: Vector2, kind: String, least: int, most: int, wide: float) -> void:
	for i in _rng.randi_range(least, most):
		_plant(kind, p + Vector2.from_angle(_rng.randf() * TAU) * wide * sqrt(_rng.randf()) * (0.0 if i == 0 else 1.0))


func _thicket(line: PackedVector2Array) -> void:
	var box := TownGround._box(line, 0.0)
	for i in int(box.get_area() / 1.6):
		var p := box.position + Vector2(_rng.randf(), _rng.randf()) * box.size
		if Geometry2D.is_point_in_polygon(p, line):
			_plant(["bush", "bush", "bush_2", "gorse"][_rng.randi() % 4], p, 1.2)


## Clear of every way, wall and doorstep, for the odds and ends round something that already had room.
func _clear(p: Vector2, r: float) -> bool:
	return _foot(p) < INF and ground.water_at(p) < -0.2 - r and ground.space_at(p) < 0 and ground.lane_at(p) < -0.3 - r and dressing.off_lap(p) > LAP + r \
			and not houses.doors.any(func(d: Dictionary) -> bool: return p.distance_to(Vector2(d["at"].x, d["at"].z) + (d["out"] as Vector2) * 1.2) < 1.6 + r) \
			and not ground.ways.any(func(w: Dictionary) -> bool: return (w["box"] as Rect2).grow(r + 0.3).has_point(p) and houses._off(w["line"], p, false) < float(w["w"]) * 0.5 + r + 0.3)


func _plant(kind: String, p: Vector2, big := 1.0) -> void:
	if not _clear(p, 0.3) or ground.house_at(p, 0.25) >= 0:
		return
	var about: Array = PLANTS[kind]
	var s := _rng.randf_range(about[2], about[3]) * big
	if not _plants.has(kind):
		_plants[kind] = [] as Array[Transform3D]
	var stood := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.85, 1.15), s)), Vector3(p.x, _low(p, 0.4 * s), p.y))
	if _in_a_pool(p, 0.5 * s):
		return
	(_plants[kind] as Array[Transform3D]).append(stood)
	if kind in ["bush", "bush_2", "gorse"]:
		_shrubs[Vector2i((p * 0.5).round())] = true


## In a nebula pool. Asked last, once every number has been drawn: asked any sooner, a pool added to a map would move every rock after it.
func _in_a_pool(p: Vector2, r: float) -> bool:
	return ground.nebula_at(p) > -0.1 - r


## The lowest ground `r` round a place, so that nothing hangs in the air on a slope.
func _low(p: Vector2, r: float) -> float:
	var y := _foot(p)
	for k in 4:
		y = minf(y, _foot(p + Vector2.from_angle(k * PI * 0.5) * r))
	return y - 0.03


## Pebbles and a few bigger stones on every patch of gravel.
func _gravel_stones() -> void:
	for b: Vector3 in ground.gravel:
		for i in int(b.z * b.z * PI * float(recipe.get("pebbles", 3.0))):
			var p := Vector2(b.x, b.y) + Vector2.from_angle(_rng.randf() * TAU) * b.z * sqrt(_rng.randf()) * 1.1
			var small := _rng.randf_range(0.035, 0.11)
			if ground.gravel_at(p) < 0.1 or ground.lane_at(p) > -0.1 or ground.space_at(p) >= 0 or ground.house_at(p) >= 0 or ground.water_at(p) > 0.5 or _foot(p) == INF:
				continue
			var lies := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(small * 1.3, small * _rng.randf_range(0.6, 1.0), small)), Vector3(p.x, ground.height(p), p.y))
			var own := TownRock.COLOURS[_rng.randi() % TownRock.COLOURS.size()].lightened(_rng.randf_range(0.35, 0.6))
			if not _in_a_pool(p, small):
				_pebbles.append(lies)
				_pebble_more.append([Color(), own])
		if _rng.randf() < 0.7:
			_litter(Vector2(b.x, b.y), b.z * 0.5, _rng.randi_range(1, 4), b.z * 0.6)


# --- Cutting a rock -----------------------------------------------------------------------------------------------------------------------

## A faceted stone `r` metres round and `tall` high, tipped a little towards `lean`. It goes into its square's mesh.
func _rock(p: Vector2, r: float, tall: float, lean: Vector2) -> void:
	var left_out := _in_a_pool(p, r)
	placed["rocks"] = int(placed.get("rocks", 0)) + (0 if left_out else 1)
	var key := Vector2i((p / CELL).floor())
	if not _cells.has(key) and not left_out:
		_cells[key] = Lump.new()
	var lump: Lump = Lump.new() if left_out else _cells[key]
	var big := r > 0.38
	var sides := 8 if r > 1.0 else 7 if big else 5
	var rings := BIG if big else SMALL
	var foot := Vector3(p.x, _low(p, r * 0.7), p.y)
	var flat := _rng.randf_range(0.68, 0.95)             # longer one way than the other
	var turn := _rng.randf() * TAU
	var tip := lean * tall * _rng.randf_range(0.05, 0.3)
	var wide := PackedFloat32Array()
	for i in sides:
		wide.append(_rng.randf_range(0.78, 1.12))
	var at := PackedVector3Array()
	for ring in rings:
		var slant := Vector2.from_angle(turn + 1.0) * _rng.randf_range(0.0, 0.22)   # a ring isn't level: its beds dip
		for i in sides:
			var a := TAU * (i + _rng.randf_range(-0.12, 0.12)) / sides + ring.x * 0.25
			var q := Vector2(cos(a), sin(a) * flat).rotated(turn) * r * ring.y * wide[i] * _rng.randf_range(0.94, 1.06)
			at.append(foot + Vector3(q.x + tip.x * ring.x, tall * ring.x + q.dot(slant) * maxf(ring.x, 0.0), q.y + tip.y * ring.x))
	var top := foot + Vector3(tip.x, tall * 1.04, tip.y)
	at.append(top)
	var mid := foot + Vector3(tip.x * 0.4, tall * 0.35, tip.y * 0.4)
	var first := lump.ink_v.size()
	lump.ink_v.append_array(at)
	for q in at:
		lump.ink_n.append((q - mid).normalized())
	var own := TownRock.COLOURS[_rng.randi() % TownRock.COLOURS.size()].lightened(0.2 if big else 0.3)   # out in the weather, so paler than the cliff
	for j in rings.size():
		for i in sides:
			var a := j * sides + i
			var b := j * sides + (i + 1) % sides
			if j == rings.size() - 1:
				_facet(lump, at, first, a, b, at.size() - 1, mid, own, j)
			elif (i + j) % 2 == 0:
				_facet(lump, at, first, a, b, b + sides, mid, own, j)
				_facet(lump, at, first, a, b + sides, a + sides, mid, own, j)
			else:
				_facet(lump, at, first, a, b, a + sides, mid, own, j)
				_facet(lump, at, first, b, b + sides, a + sides, mid, own, j)
	if tall > TALL and not left_out:
		var hull := CollisionShape3D.new()
		hull.shape = ConvexPolygonShape3D.new()
		(hull.shape as ConvexPolygonShape3D).points = at
		body.add_child(hull)
		solids.append(Vector3(p.x, p.y, r))
		ground._add_house(p, r * 2.15, r * 2.15 * flat, turn, tall, "")
		ground.houses[-1]["rock"] = true


func _facet(lump: Lump, at: PackedVector3Array, first: int, a: int, b: int, c: int, mid: Vector3, own: Color, ring: int) -> void:
	var n := (at[c] - at[a]).cross(at[b] - at[a]).normalized()
	if n.dot(at[a] + at[b] + at[c] - mid * 3.0) < 0.0:   # which way round it goes is which way it faces
		var other := b
		b = c
		c = other
		n = -n
	var tone := own.lerp(TownRock.COLOURS[_rng.randi() % TownRock.COLOURS.size()], 0.5)
	if ring == 0:
		tone = tone.lerp(TownRock.SOIL, 0.35)   # damp at the foot
	for k: int in [a, b, c]:
		lump.v.append(at[k])
		lump.n.append(n)
		lump.c.append(tone)
		lump.ink_i.append(first + k)


# --- Drawing it ---------------------------------------------------------------------------------------------------------------------------

func _built() -> void:
	for key: Vector2i in _cells:
		var lump: Lump = _cells[key]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = lump.v
		a[Mesh.ARRAY_NORMAL] = lump.n
		a[Mesh.ARRAY_COLOR] = lump.c
		var uv := PackedVector2Array()
		uv.resize(lump.v.size())   # not in a cave, so 0
		a[Mesh.ARRAY_TEX_UV] = uv
		_show(a, stone, true)
		var line := []
		line.resize(Mesh.ARRAY_MAX)
		line[Mesh.ARRAY_VERTEX] = lump.ink_v
		line[Mesh.ARRAY_NORMAL] = lump.ink_n
		line[Mesh.ARRAY_INDEX] = lump.ink_i
		var ink := _show(line, houses._ink, false)
		ink.visibility_range_end = PlankHouses.NEAR * Quality.reach()
		Quality.tag_ink(ink)
	_cells.clear()
	for kind: String in _plants:
		var about: Array = PLANTS[kind]
		var at: Array[Transform3D] = _plants[kind]
		placed[kind] = at.size()
		var m := (dressing._tree_paint if kind != "driftwood" else houses.paint("grey")).duplicate() as ShaderMaterial
		m.set_shader_parameter("wash", about[4])
		if kind != "driftwood":
			TownEffects.add("through", m, "through", 0.8)
		var whole := (load(about[0]) as PackedScene).instantiate()
		dressing._many((whole.get_node("fill") as MeshInstance3D).mesh, m, at, about[1])
		whole.free()
	placed["pebbles"] = _pebbles.size()
	if not _pebbles.is_empty():
		var clean := stone.duplicate() as ShaderMaterial
		clean.set_shader_parameter("mossy", 0.0)
		dressing._many(_pebble(), clean, _pebbles, 26.0, _pebble_more)
	_plants.clear()
	_pebbles.clear()
	_pebble_more.clear()


func _show(arrays: Array, mat: Material, shade: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	(mi.mesh as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Eight facets, a metre across; each is made as small as it should be.
func _pebble() -> Mesh:
	var lump := Lump.new()
	var at := PackedVector3Array([Vector3(1, 0, 0.1), Vector3(0.1, 0.1, 1), Vector3(-0.95, 0, -0.1), Vector3(0, 0.05, -1), Vector3(0.15, 0.8, 0.1)])
	for i in 4:
		_facet(lump, at, 0, i, (i + 1) % 4, 4, Vector3(0, -0.5, 0), Color.WHITE, 1)
	lump.c.fill(Color.WHITE)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = lump.v
	a[Mesh.ARRAY_NORMAL] = lump.n
	a[Mesh.ARRAY_COLOR] = lump.c
	var uv := PackedVector2Array()
	uv.resize(lump.v.size())
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## A shrub he runs through rustles.
func tick(at: Vector3, delta: float) -> void:
	var pace := at.distance_to(_was) / maxf(delta, 0.001)
	_was = at
	if pace > 1.0 and pace < 20.0 and _shrubs.has(Vector2i((Vector2(at.x, at.z) * 0.5).round())) and at.y < ground.height(Vector2(at.x, at.z)) + 0.6:
		dressing._on_brushed(at + Vector3.UP * 0.4, pace * 0.6)
