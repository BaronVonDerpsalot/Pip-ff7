class_name TownDressing
extends Node3D
## Everything round a Tidesend town's houses that makes it lived in (THE-354): cypresses and mossy oaks, lily pads, mooring poles, things left
## about on the squares, washing between the houses, strings of jar lanterns, mist, and signs at the roads out. It reads the drawn map, so any
## district dresses itself. Solid things become plots on TownGround, so make this before the plots are made solid.
## Nothing solid stands within ROAD metres of the middle of the lap, which has to stay open for a race (docs/recipes/town-map.md).

const CLOTH := preload("res://scripts/landmarks/cloth.gdshader")
const LILY := preload("res://scripts/towns/tidesend_lily.gdshader")
const MIST := preload("res://scripts/towns/tidesend_mist.gdshader")
const PAINT := "res://assets/houses/tidesend/ground_paint_base.png"
const ROAD := 5.3                    ## metres from the middle of the lap to the nearest solid thing
const BROAD := 8.0
const CELL := 48.0                   ## things by the hundred are drawn a cell this big at a time
const CYPRESSES: Array[String] = ["cypress", "cypress_2", "cypress_3"]
const OAKS: Array[String] = ["moss_oak", "moss_oak_2"]
const LEFT_ABOUT: Array[String] = ["crates", "net_rack", "bench", "crab_pot", "flower_boat", "crates", "net_rack", "barrels"]
const PADS: Array[Color] = [Color("6f8a45"), Color("829a4c"), Color("5d7a42"), Color("94a457")]
const BLOOMS: Array[Color] = [Color("f6d9d2"), Color("fbf3df"), Color("ee9d93")]
const IN_YARD := 2.25                ## and one in a yard so low that Pip goes through the washing (TownWashing)
const OVER_ROAD := 4.7               ## a line over a street hangs this high, so its washing clears 3 m

var mist: ShaderMaterial               ## the banks of it along the water, so that the night can darken them (TownDusk)
var ground: TownGround
var houses: PlankHouses
var ways: PlankWays
var lap: Array[PackedVector2Array] = []
var trees: Array[Vector2] = []
var lines := 0                       ## of washing
var _rng_of_sound := RandomNumberGenerator.new()   ## not _rng: that lays the town out
var _rustle := AudioStreamPlayer3D.new()
var washing := TownWashing.new()     ## and how it gives when Pip walks into it
var jars := 0
var placed := {}                     ## what stands there: kind to how many
var _keep: Array[Vector3] = []       ## x, z and a radius where nothing may go
var _broad: Array[Dictionary] = []        ## ways that may be widened one day: nothing solid within BROAD of their middle
var _rng := RandomNumberGenerator.new()
var _thick := FastNoiseLite.new()
var _tree_paint: ShaderMaterial
var _tree_ink: ShaderMaterial
var _cloth := ShaderMaterial.new()
var _lily := ShaderMaterial.new()
var _ropes: PlankWays
const BENCH_VIEW := Vector2(107, 197)   ## what a bench looks out at: The Divide's harbour mouth
var start_says := "The way out"      ## on the post at the road he first came by; "" for where that road goes
var benches: Array[Vector3] = []   ## the seats at the tops of the climbs


var _swamp := true                   ## cypresses, lilies and mist
var _woods := 1.0
var view := BENCH_VIEW             ## what its benches look out at

## `more`: {"lap": the ids of the streets a race would use, "keep": Vector3s (x, z, radius) to leave empty, "swamp": false for a place by the open sea, "woods": how thick its oaks grow, against The Divide's, "view": what a bench looks at}.
func _init(town: TownGround, kit: PlankHouses, more := {}) -> void:
	ground = town
	houses = kit
	name = "TownDressing"
	_rng.seed = hash(String(town.data["id"]) + "dressing")
	_thick.frequency = 0.02
	_thick.seed = 11
	ways = PlankWays.new(town, kit.rows)
	_ropes = PlankWays.new(town, kit.rows)
	for k: Vector3 in more.get("keep", []):
		_keep.append(k)
	for id: String in more.get("broad", []):
		_broad.append(ground.way(id))
	_find_lap(more.get("lap", []))
	_swamp = more.get("swamp", true)
	_woods = more.get("woods", 1.0)
	view = more.get("view", BENCH_VIEW)
	_rustle.stream = preload("res://assets/audio/pokes/rustle.ogg")
	_rustle.unit_size = 5.0
	add_child(_rustle)
	washing.brushed.connect(_on_brushed)
	_materials()
	_block_washing()
	_left_about()
	_signs()
	_trees()
	_washing()
	_jar_strings()
	_poles()
	if _swamp:
		_lilies()
		_mist()
	_landscape()
	_show(_ropes.built(), houses.paint("grey"), 70.0)


## The lap is its streets, and straight across whatever lies between one and the next.
func _find_lap(ids: Array) -> void:
	var before := PackedVector2Array()
	for i in ids.size() + (1 if ids.size() > 1 else 0):
		var line: PackedVector2Array = ground.way(ids[i % ids.size()])["line"]
		if not before.is_empty():
			var best := [INF, Vector2.ZERO, Vector2.ZERO]
			for a in before:
				for b in line:
					if a.distance_to(b) < float(best[0]):
						best = [a.distance_to(b), a, b]
			lap.append(PackedVector2Array([best[1], best[2]]))
		lap.append(line)
		before = line


func off_lap(p: Vector2) -> float:
	var best := INF
	for l in lap:
		best = minf(best, houses._off(l, p, false))
	return best


## Is there room here for something `r` metres round? `by`: how far from the edge of every path. The late ways don't count: see _taken().
func _free(p: Vector2, r: float, by := 0.9, on_square := false) -> bool:
	if p.x < 2.0 or p.y < 2.0 or p.x > ground.size.x - 2.0 or p.y > ground.size.y - 2.0 or (not on_square and ground.space_at(p) >= 0):
		return false
	for k in _keep:
		if p.distance_to(Vector2(k.x, k.y)) < k.z + r:
			return false
	for h in ground.houses:
		var q := (p - (h["c"] as Vector2)).rotated(-float(h["a"]))
		if absf(q.x) < float(h["w"]) * 0.5 + r and absf(q.y) < float(h["d"]) * 0.5 + r:
			return false
	for w in ground.ways_before:
		if (w["box"] as Rect2).grow(r + by).has_point(p) and houses._off(w["line"], p, false) < float(w["w"]) * 0.5 + r + by:
			return false
	for w: Dictionary in _broad:
		if houses._off(w["line"], p, false) < BROAD + r:
			return false
	return off_lap(p) > ROAD + r


func _stand(model: String, skin: String, p: Vector2, y: float, turn: float, big := 1.0, solid := 0.0) -> Node3D:
	placed[model] = int(placed.get(model, 0)) + 1
	if solid > 0.0:
		ground._add_house(p, solid, solid, 0.0, 2.2, "")
	return houses.stand(model, skin, Vector3(p.x, y, p.y), turn, big)


func _materials() -> void:
	# a tree between the camera and Pip thins out in a fine dither, so it never hides him
	const THIN := """
	float off = length(VERTEX);
	vec2 mid = (SCREEN_UV - 0.5) * vec2(1.5, 1.0);
	float keep = max(smoothstep(clear_to - 2.5, clear_to, off), smoothstep(0.26, 0.42, length(mid)) * smoothstep(3.0, 6.0, off));
	if (!IN_SHADOW_PASS && keep <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) {
		discard;
	}
"""
	var made: Array[ShaderMaterial] = []
	for from: ShaderMaterial in [houses.paint("grey"), houses._ink]:
		var m := from.duplicate() as ShaderMaterial
		m.shader = Shader.new()
		m.shader.code = from.shader.code.replace("void vertex() {", "uniform float clear_to = 12.0;\nvoid vertex() {").replace("void fragment() {", "void fragment() {" + THIN)
		made.append(m)
	_tree_paint = made[0]
	_tree_paint.set_shader_parameter("wash", Vector3(0.90, 0.80, 0.86))   # the kit's leaves are garden green: a swamp's are duller
	_tree_ink = made[1]
	# the sun through what is thin: only leaves, by their rows of the kit's picture, and cloth; the landmarks' own cloth stays as it is
	const THROUGH := "uniform float through = 0.0;\nuniform vec3 sun_now = vec3(1.0);\nuniform vec3 sun_way = vec3(0.0, 1.0, 0.0);\nvoid fragment() {"
	const GLOWS := """
	if (through > 0.0 && %s) {
		vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		float behind = smoothstep(0.0, 0.8, dot(look, sun_way));
		float thin = mix(0.45, 1.0, pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5));
		EMISSION += ALBEDO * %s * sun_now * through * behind * thin;
	}
}

#include "res://scripts/toon_light.gdshaderinc\""""
	const END := "}\n\n#include \"res://scripts/toon_light.gdshaderinc\""
	_tree_paint.shader.code = _tree_paint.shader.code.replace("void fragment() {", THROUGH).replace(END, GLOWS % ["UV.y * tall > %.1f && UV.y * tall < %.1f" % [LEAVES.x, LEAVES.y], "vec3(1.5, 1.35, 0.5)"])
	_cloth.shader = Shader.new()
	# and it swings (TownWashing): most where he is, less out at the ends of a wide one, and its foot trails
	const SWING := """	float bent = INSTANCE_CUSTOM.w;
	if (bent != 0.0) {
		vec3 peg = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz * (UV.x - 0.5);
		float beside = (UV.x - COLOR.a) * size.x / 0.8;   // as wide as he is, with his ears
		bent *= mix(0.45, 1.0, exp(-beside * beside)) * (0.88 + 0.24 * UV.y);
		vec3 hang = VERTEX - peg;
		float f = dot(hang, face);
		VERTEX += face * (f * cos(bent) - hang.y * sin(bent) - f) + up * (hang.y * cos(bent) + f * sin(bent) - hang.y);
		float n = dot(NORMAL, face);
		NORMAL += face * (n * cos(bent) - NORMAL.y * sin(bent) - n) + up * (NORMAL.y * cos(bent) + n * sin(bent) - NORMAL.y);
		fold += bent * sin(along * 9.0) * 0.8;
	}
}

float box("""
	_cloth.shader.code = CLOTH.code.replace("}\n\nfloat box(", SWING).replace("float fast = INSTANCE_CUSTOM.w;", "float fast = 0.0;").replace("col = COLOR;", "col = vec4(COLOR.rgb, 1.0);")\
			.replace("void fragment() {", THROUGH).replace(END, GLOWS % ["what != ROPE", "vec3(1.1, 1.0, 0.8)"])
	_lily.shader = LILY
	TownEffects.add("through", _tree_paint, "through", 1.0)
	TownEffects.add("through", _cloth, "through", 0.55)
	TownEffects.add("through", _lily, "through", 0.8)


## Every frame: how far the camera is from Pip, for whatever thins out between them, and where the water is.
func tick(clear_to: float) -> void:
	for m: ShaderMaterial in [_tree_paint, _tree_ink, _cloth]:
		m.set_shader_parameter("clear_to", clear_to)


func _on_brushed(at: Vector3, how: float) -> void:
	if _rustle.playing or not is_inside_tree():
		return
	_rustle.position = at
	_rustle.pitch_scale = _rng_of_sound.randf_range(0.75, 0.95)
	_rustle.volume_db = lerpf(-16.0, -7.0, clampf(how / 6.0, 0.0, 1.0))
	_rustle.play()


func tide_moved() -> void:
	_lily.set_shader_parameter("level", ground.level)


# --- Trees ---------------------------------------------------------------------------------------------------------------------------

func _trees() -> void:
	for z in range(4, int(ground.size.y) - 3, 5):
		for x in range(4, int(ground.size.x) - 3, 5):
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2))
			var chance := _rng.randf()
			var wet := ground.water_before(p)
			var thick := _thick.get_noise_2dv(p)
			if wet > -1.6 and wet < 2.4:
				if _swamp and chance < 0.55 + thick and _apart(p, 9.5) and _free(p, 2.2, 1.4):
					_tree(CYPRESSES[_rng.randi() % 3], p, _rng.randf_range(0.82, 1.2), 1.5)
			elif wet < -4.0 and chance < (0.42 + thick * 1.2) * _woods and _apart(p, 10.5) and _free(p, 2.6, 1.2):
				_tree(OAKS[_rng.randi() % 2], p, _rng.randf_range(0.85, 1.2), 1.1)
	# past the map's edge, where nobody walks, the swamp closes in
	var m := float(TownGround.MARGIN)
	for i in 420:
		var p := Vector2(_rng.randf_range(-m, ground.size.x + m), _rng.randf_range(-m, ground.size.y + m))
		if Rect2(Vector2.ONE * -3.0, ground.size + Vector2.ONE * 6.0).has_point(p) or ground.water_before(p) > 3.0 or not _apart(p, 8.5):
			continue
		if ground.ways_before.any(func(w: Dictionary) -> bool: return (w["box"] as Rect2).grow(4.0).has_point(p) and houses._off(w["line"], p, false) < float(w["w"]) * 0.5 + 3.5):
			continue
		_tree(CYPRESSES[_rng.randi() % 3] if ground.water_before(p) > -4.0 or _rng.randf() < 0.4 else OAKS[_rng.randi() % 2], p, _rng.randf_range(0.9, 1.45), 0.0)


func _apart(p: Vector2, by: float) -> bool:
	return not trees.any(func(q: Vector2) -> bool: return q.distance_to(p) < by)


func _tree(model: String, p: Vector2, big: float, solid: float) -> void:
	trees.append(p)
	var turn := _rng.randf() * TAU
	if not _taken(p, solid > 0.0):
		houses.wear(_stand(model, "grey", p, ground.top(p), turn, big, solid * big), _tree_paint, _tree_ink)


## A place that a pond, the estuary, a cliff or a late path has now. The rest of the trees stay where they always stood, because scenes are framed by them.
func _taken(p: Vector2, solid: bool) -> bool:
	if ground.water_at(p) > maxf(2.4, ground.water_before(p) + 0.01) or ground.water_at(p) > -1.0 and ground.water_before(p) < -1.0 or ground.off_late(p) < 2.0:
		return true
	for rock in ground.rocks:
		var d := rock.inside(p)
		if d > -TownRock.OUT - 1.5 and d < 1.5:
			return true
		if solid and rock.hollow(p).x > -3.0:   # its trunk is solid at every height by the plan
			return true
		if d > 0.0 and (rock.bare(p) or rock.climbs.any(func(w: Dictionary) -> bool: return p.distance_to(w["line"][-1]) < 9.0)):
			return true
		if not rock.brook.is_empty() and p.distance_to(rock.brook["to"]) < 9.0:
			return true
	return false


# --- Ponds, the estuary, the cliff ------------------------------------------------------------------------------------------------------

## What grows and stands by the landscape added after the town was dressed. It draws its own numbers, so nothing else moves.
func _landscape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 377
	for q in ground.ponds:
		if not q.has("to"):
			_pond_lilies(q, rng)
	for z in range(4, int(ground.size.y) - 3, 5):   # cypresses at the water's new edge
		for x in range(3, int(ground.size.x) - 3, 5):
			var p := Vector2(x, z) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			var pick := rng.randi() % 3
			var turn := rng.randf() * TAU
			var big := rng.randf_range(0.8, 1.15)
			var wet := ground.water_at(p)
			if wet < -1.6 or wet > 1.2 or ground.water_before(p) > -2.0 or rng.randf() > 0.4 or not _apart(p, 8.0) or not _free(p, 2.0, 1.3) or ground.off_late(p) < 3.3:
				continue
			if ground.rocks.any(func(rock: TownRock) -> bool: return rock.inside(p) > -9.0):
				continue
			trees.append(p)
			houses.wear(_stand(CYPRESSES[pick], "grey", p, ground.height(p), turn, big, 1.5 * big), _tree_paint, _tree_ink)
	var piles: Array[Transform3D] = []
	for w in ground.ways:
		if w["over"] != "bridge":
			continue
		var s := 3.0
		while s < float(w["at"][-1]) - 2.0:   # piles under a road that has water below it now
			for k: float in [1.0, -1.0]:
				var here := ways._along(w, s)
				var p := (here["p"] as Vector2) + (here["side"] as Vector2) * k * (float(w["w"]) * 0.5 + 0.05)
				if ground.water_at(p) > 0.8:
					piles.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 1.35), Vector3(p.x, 0.0, p.y)))
			s += 5.5
	_many(houses.mesh("stake"), houses.paint("grey"), piles, 0.0)
	var lights: Array[Transform3D] = []
	for rock in ground.rocks:
		for j in rock.jars():
			var at := Vector3(j["at"].x, float(j["y"]), j["at"].y)
			houses.stand("crate", "grey", at, rng.randf(), 0.75)
			houses.stand("jar_lamp", "grey", at + Vector3.UP * 1.2, rng.randf(), 1.5)
			lights.append(Transform3D(Basis(), at + Vector3.UP * 0.86))
		for w in rock.climbs:   # somewhere to sit at the top, looking back over the town
			var seat := _lookout(rock, w)
			houses.stand("bench", "grey", Vector3(seat.x, rock.top(seat), seat.y), atan2(view.x - seat.x, view.y - seat.y), 1.1)
			benches.append(Vector3(seat.x, rock.top(seat), seat.y))
			houses.stand("lamp_post", "grey", Vector3(seat.x + 1.9, rock.top(seat), seat.y - 0.2), 0.0, 1.1)
	if not lights.is_empty():
		var halo := PlankHouses.halo()
		_many(halo, halo.material, lights, 60.0)


## A few metres along the edge from where the climb comes up, 1.6 m in.
func _lookout(rock: TownRock, w: Dictionary) -> Vector2:
	var line: PackedVector2Array = w["line"]
	var p := line[-1] + Vector2(-7.0, 0.0)
	var into := (line[-1] - line[-6]).normalized()
	while rock.inside(p) > 2.0:
		p -= into * 0.25
	return p


func _pond_lilies(q: Dictionary, rng: RandomNumberGenerator) -> void:
	var m := _lily.duplicate() as ShaderMaterial
	TownEffects.add("through", m, "through", 0.8)
	m.set_shader_parameter("level", q["h"])
	var pads: Array[Transform3D] = []
	var pad_more: Array[Array] = []
	var blooms: Array[Transform3D] = []
	var bloom_more: Array[Array] = []
	var falls := ground.rocks.filter(func(rock: TownRock) -> bool: return not rock.brook.is_empty())
	var box := TownGround._box(q["line"], 0.0)
	for i in int(box.get_area() / 14.0):
		var c := box.position + Vector2(rng.randf(), rng.randf()) * box.size
		for k in rng.randi_range(4, 11):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 2.2
			var r := rng.randf_range(0.2, 0.5)
			var more := [Color(ground.height(p), rng.randf(), 0, 0), PADS[rng.randi() % PADS.size()].srgb_to_linear()]
			var turn := rng.randf() * TAU
			var bloom := rng.randf() < 0.2
			if ground.water_at(p) < 0.9 or falls.any(func(rock: TownRock) -> bool: return p.distance_to(rock.brook["to"]) < 6.0):
				continue
			pads.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(r, 1.0, r)), Vector3(p.x, 0.0005 * k, p.y)))
			pad_more.append(more)
			if bloom:
				blooms.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * (0.14 + r * 0.2)), Vector3(p.x, 0.0, p.y)))
				bloom_more.append([more[0], BLOOMS[k % BLOOMS.size()].srgb_to_linear()])
	if not pads.is_empty():
		_many(_pad_mesh(), m, pads, 75.0, pad_more)
	if not blooms.is_empty():
		_many(_bloom_mesh(), m, blooms, 75.0, bloom_more)


# --- Things left about -----------------------------------------------------------------------------------------------------------------

## Along the edge of every square, and here and there beside a street.
func _left_about() -> void:
	var bag := 0
	for s in ground.spaces:
		var line: PackedVector2Array = s["line"]
		var mid := Vector2.ZERO
		for q in line:
			mid += q / line.size()
		var run := 0.0
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			run += a.distance_to(b)
			if run < 6.5:
				continue
			var into := (mid - b).normalized()
			var p := b + into * 1.7
			if not _free(p, 1.1, 1.6, true):
				continue
			run = 0.0
			var y := TownGround.LAND + TownGround.LIFT + 0.08 if ground.space_at(p) >= 0 else ground.height(p)
			_leave(LEFT_ABOUT[bag % LEFT_ABOUT.size()], p, y, PI * 0.5 - into.angle())
			bag += 1
	for w in ground.ways:
		if w["kind"] != "street":
			continue
		var s := 9.0
		while s < float(w["at"][-1]) - 6.0:
			var here := ways._along(w, s)
			for side: float in ([1.0, -1.0] if _rng.randf() < 0.5 else [-1.0, 1.0]):
				var out := (here["side"] as Vector2) * side
				var p := (here["p"] as Vector2) + out * maxf(float(w["w"]) * 0.5 + 1.5, 0.0)
				if ground.water_before(p) < -1.5 and _free(p, 0.8, 0.5):
					var what: String = ["flower_boat", "bench", "barrels", "net_rack", "crates"][_rng.randi() % 5]
					if not _taken(p, true):
						_leave(what, p, ground.height(p), PI * 0.5 - (-out).angle())
					break
			s += _rng.randf_range(13.0, 24.0)


func _leave(what: String, p: Vector2, y: float, turn: float) -> void:
	match what:
		"crates", "barrels":
			var side := Vector2.RIGHT.rotated(-turn)
			_stand("crate" if what == "crates" else "barrel", "grey", p, y, turn + 0.2, 1.0, 0.9)
			_stand("barrel", "grey", p + side * 0.95, y, turn * 3.0, 0.95, 0.8)
			if what == "crates":
				_stand("crate", "grey", p + side * 0.12, y + 0.8, turn - 0.5, 0.8)
		"net_rack":
			_stand(what, "grey", p, y, turn, 1.1, 1.4)
		_:
			_stand(what, "grey", p, y, turn, 1.05, 1.2)


const LEAVES := Vector2(1874, 1966)   ## the rows of the kit's picture that are moss and leaf (kit.json)
const CARDS := "town_cards"   ## the names in the air, put away while a scene plays

## A signpost where each road goes out, with its name on a card you can only read from near by.
func _signs() -> void:
	for pin in ground.pins:
		var at := Vector2(pin["x"], pin["y"])
		if pin["kind"] == "exit":
			for w in ground.ways:
				var line: PackedVector2Array = w["line"]
				var total: float = w["at"][-1]
				var here: Dictionary
				if line[1].distance_to(at) < 4.0:
					here = ways._along(w, TownGround.OUT + 7.0)
				elif line[-2].distance_to(at) < 4.0:
					here = ways._along(w, total - TownGround.OUT - 7.0)
				else:
					continue
				var into := (ground.size * 0.5 - at).normalized()
				for side: float in [1.0, -1.0]:
					var p := (here["p"] as Vector2) + (here["side"] as Vector2) * side * (float(w["w"]) * 0.5 + 0.7)
					if ground.house_at(p, 0.4) >= 0 or (ground.water_at(p) > 0.0 and side > 0.0):
						continue
					_stand("signpost", "grey", p, maxf(ground.height(p), 0.0), PI * 0.5 - into.angle(), 1.15, 0.3)
					_card(start_says if start_says != "" and pin["id"] == ground.data["start"] else String(pin["name"]), Vector3(p.x, maxf(ground.height(p), 0.0) + 3.0, p.y), 26.0)
					break
		elif pin["kind"] == "building" and String(pin["name"]) != "":
			_card(String(pin["name"]), Vector3(at.x, TownGround.LAND + 5.6, at.y), 20.0)


func _card(text: String, at: Vector3, from: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.outline_size = 18
	l.pixel_size = 0.008
	l.modulate = Color(0.16, 0.12, 0.08)
	l.outline_modulate = Color(1.0, 0.97, 0.88)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.visibility_range_end = from
	l.position = at
	UIStyle.paint_sign(l, "place")
	l.add_to_group(CARDS)
	add_child(l)


# --- Washing ----------------------------------------------------------------------------------------------------------------------------

## The big shared blocks have a mast beyond the end without a stair, and a line to it from every floor.
func _block_washing() -> void:
	for c in houses.climbs:
		if not String(c["model"]).begins_with("tenement"):
			continue
		var i := houses.climbs.find(c)
		var block: Node3D = houses.placed.filter(func(p: Dictionary) -> bool: return houses._models[p["model"]].has("block"))[i]["node"]
		var box: Array = houses._models[c["model"]]["box"]
		for reach: float in [7.5, 6.5, 9.0, 5.5]:
			for z: float in [0.0, -1.2, 1.2, 2.4, -2.4]:
				var far := block.transform * Vector3(float(box[0]) - reach, 0, z)
				var p := Vector2(far.x, far.z)
				if not _free(p, 0.4, 0.4) or ground.water_at(p) > 1.0:
					continue
				var y := ground.height(p)
				_stand("wash_mast", "grey", p, y, block.rotation.y, 1.35, 0.4)
				var floors := int(floorf((float(houses._models[c["model"]]["tall"]) - 2.6) / 2.2))
				for f in floors:
					var a := block.transform * Vector3(float(box[0]) + 0.5, 2.2 * f + 2.3, clampf(z * 0.3, -0.6, 0.6))
					if a.y < y + 12.6:
						_line(a, Vector3(p.x, a.y + 0.25, p.y), 0.3)
				reach = 0.0
				break
			if reach == 0.0:
				break


## From one house to the next, wherever two stand near enough: high over a street, lower over a yard.
func _washing() -> void:
	var used := {}
	var n := ground.houses.size()
	for i in n:
		for j in range(i + 1, n):
			var a := ground.houses[i]
			var b := ground.houses[j]
			if used.has(i) or used.has(j) or minf(a["w"], b["w"]) < 3.0 or a.has("block") or b.has("block"):
				continue
			var from: Vector2 = a["c"]
			var to: Vector2 = b["c"]
			if from.distance_to(to) > 19.0:
				continue
			from = _wall_towards(a, to)
			to = _wall_towards(b, from)
			var gap := from.distance_to(to)
			if gap < 3.2 or gap > 13.0:
				continue
			var over := false
			var clear := true
			for k in range(1, 12):
				var p := from.lerp(to, k / 12.0)
				over = over or ground.ways.any(func(w: Dictionary) -> bool: return ground.deck(w, p, -0.5) > -INF)
				clear = clear and ground.house_at(p, 0.1) < 0
			var most := minf(float(a["y"]) + float(a["h"]), float(b["y"]) + float(b["h"])) - 0.25
			var base := maxf(maxf(float(a["y"]), float(b["y"])), TownGround.LAND)
			var y := minf(most, base + (5.6 if over else 3.4))
			if not clear or y < base + (OVER_ROAD if over else 2.4):
				continue
			used[i] = true
			used[j] = true
			if not over:   # in a yard it hangs where he can run through it, whatever the ground does between the two houses
				var under := -INF
				for k in 7:
					under = maxf(under, ground.height(from.lerp(to, k / 6.0)))
				y = minf(y, maxf(under, base - 0.4) + IN_YARD)
			_line(Vector3(from.x, y, from.y), Vector3(to.x, y + _rng.randf_range(-0.2, 0.2), to.y), gap * 0.03, 1.5 if over else IN_YARD - 0.75)


## Where a line from outside meets a house's wall, and a little way in.
func _wall_towards(h: Dictionary, to: Vector2) -> Vector2:
	var q := (to - (h["c"] as Vector2)).rotated(-float(h["a"]))
	var t := minf(float(h["w"]) * 0.5 / maxf(absf(q.x), 0.01), float(h["d"]) * 0.5 / maxf(absf(q.y), 0.01))
	return (h["c"] as Vector2) + (q * maxf(0.0, t - 0.25 / q.length())).rotated(float(h["a"]))


## One line and all that is pegged along it. Kinds, sizes and colours are Reed Row's (washing_lane.gd).
func _line(a: Vector3, b: Vector3, dip: float, longest := INF) -> void:
	lines += 1
	_rope(a, b, dip)
	var long := a.distance_to(b)
	var bag: Array[int] = []
	for k: int in WashingLane.KINDS:
		for i in int(WashingLane.KINDS[k][2]):
			bag.append(k)
	var buffer := PackedFloat32Array()
	var along := _rng.randf_range(0.7, 1.1)
	while along < long - 0.8:
		var what := bag[_rng.randi() % bag.size()]
		var size: Vector2 = (WashingLane.KINDS[what][0] as Vector2) * _rng.randf_range(0.72, 0.92)
		size.y = minf(size.y, longest)
		if along + size.x > long - 0.7:
			break
		var t := (along + size.x * 0.5) / long
		var slope := (WashingLane._on_line(a, b, dip, t + 0.01) - WashingLane._on_line(a, b, dip, t - 0.01)).normalized()
		var at := WashingLane._on_line(a, b, dip, t)
		var x := slope * size.x
		var z := Vector3(slope.x, 0, slope.z).normalized().cross(Vector3.UP)
		var c := WashingLane.COLOURS[_rng.randi() % WashingLane.COLOURS.size()].srgb_to_linear()
		buffer.append_array([x.x, 0.0, z.x, at.x, x.y, size.y, z.y, at.y, x.z, 0.0, z.z, at.z, c.r, c.g, c.b, 1.0, what, _rng.randf(), WashingLane.KINDS[what][1], 0.0])
		along += size.x + _rng.randf_range(0.1, 0.3) + (0.8 if _rng.randf() < 0.15 else 0.0)
	if buffer.is_empty():
		return
	var card := QuadMesh.new()
	card.subdivide_width = 6
	card.subdivide_depth = 6
	card.center_offset = Vector3(0, -0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = buffer.size() / 20
	mm.buffer = buffer
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _cloth
	mmi.custom_aabb = mm.get_aabb().grow(1.6)
	washing.add(mm, buffer)
	mmi.visibility_range_end = 130.0 * Quality.reach()
	add_child(mmi)


func _rope(a: Vector3, b: Vector3, dip: float) -> void:
	var bits := maxi(3, roundi(a.distance_to(b) / 1.6))
	for i in bits:
		_ropes.beam(WashingLane._on_line(a, b, dip, float(i) / bits), WashingLane._on_line(a, b, dip, float(i + 1) / bits), 0.035, 0.035, Vector3.UP, "rope")


# --- Jars, poles, pads and mist -----------------------------------------------------------------------------------------------------------

## Jars on a rope from each lamp post to the next, round every square, wherever no way in runs between.
func _jar_strings() -> void:
	var lamps: Array[Vector3] = []
	for n in houses.get_children():
		if n.has_meta("model") and n.get_meta("model") == "lamp_post":
			lamps.append((n as Node3D).position)
	var hung: Array[Transform3D] = []
	for i in lamps.size():
		var a := lamps[i]
		var b := lamps[(i + 1) % lamps.size()]
		var flat := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
		if flat > 15.0 or flat < 3.0:
			continue
		var clear := true
		for k in range(1, 16):
			var p := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), k / 16.0)
			clear = clear and off_lap(p) > ROAD and not ground.ways.any(func(w: Dictionary) -> bool: return ground.deck(w, p, -0.6) > -INF)
		if not clear:
			continue
		var up := Vector3.UP * 2.42
		_rope(a + up, b + up, flat * 0.045)
		for k in range(1, roundi(flat / 1.5)):
			hung.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.15)), WashingLane._on_line(a + up, b + up, flat * 0.045, k / roundf(flat / 1.5))))
	jars = hung.size()
	_many(houses.mesh("jar_lamp"), houses.paint("grey"), hung, 90.0)


## Mooring poles either side of whatever floats, to show how high the tide comes, and piles under the bridges.
func _poles() -> void:
	var at: Array[Transform3D] = []
	for w in ground.ways:
		if w["kind"] != "planks" and not (w["kind"] == "bridge" and w["open"] == "" and float(w["up"]) <= 0.0):
			continue
		var s := 3.0
		var side := 1.0
		while s < float(w["at"][-1]) - 2.0:
			for k: float in ([side] if w["kind"] == "planks" else [1.0, -1.0]):
				var here := ways._along(w, s)
				var p := (here["p"] as Vector2) + (here["side"] as Vector2) * k * (float(w["w"]) * 0.5 + (0.26 if w["kind"] == "planks" else 0.05))
				if ground.water_at(p) > 0.8 and not ground.ways.any(func(o: Dictionary) -> bool: return o != w and o["kind"] != "ferry" and ground.deck(o, p, -0.3) > -INF):
					var tall := 1.0 if w["kind"] == "planks" else 1.35
					at.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(tall, tall * _rng.randf_range(0.93, 1.08), tall)), Vector3(p.x, 0.0, p.y)))
			side = -side
			s += 5.5
	placed["stake"] = at.size()   # never cut off by distance: they stand up out of flat water
	_many(houses.mesh("stake"), houses.paint("grey"), at, 0.0)


func _lilies() -> void:
	var pads: Array[Transform3D] = []
	var pad_more: Array[Array] = []
	var blooms: Array[Transform3D] = []
	var bloom_more: Array[Array] = []
	for i in 260:
		var c := Vector2(_rng.randf_range(0, ground.size.x), _rng.randf_range(0, ground.size.y))
		if ground.water_at(c) < 1.0 or ground.water_at(c) > 6.5:
			continue
		for k in _rng.randi_range(5, 13):
			var p := c + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 2.6
			var r := _rng.randf_range(0.2, 0.46)
			if ground.water_at(p) < 0.5 or ground.space_at(p) >= 0 or ground.ways.any(func(w: Dictionary) -> bool: return ground.deck(w, p, -r - 0.1) > -INF):
				continue
			var more := [Color(ground.height(p), _rng.randf(), 0, 0), PADS[_rng.randi() % PADS.size()].srgb_to_linear()]
			pads.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r, 1.0, r)), Vector3(p.x, 0.0005 * k, p.y)))
			pad_more.append(more)
			if _rng.randf() < 0.13:
				blooms.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.16, 0.24)), Vector3(p.x, 0.0, p.y)))
				bloom_more.append([more[0], BLOOMS[_rng.randi() % BLOOMS.size()].srgb_to_linear()])
	placed["lily pad"] = pads.size()
	_many(_pad_mesh(), _lily, pads, 75.0, pad_more)
	_many(_bloom_mesh(), _lily, blooms, 75.0, bloom_more)


## A round leaf with a slice out of it.
func _pad_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		for q: Array in [[Vector3.ZERO, 0.0], [_round((i + 0.25) / 9.5), 1.0], [_round((i + 1.25) / 9.5), 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q[1], 0))
			st.add_vertex(q[0])
	return st.commit()


func _bloom_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 2:
		for i in 6:
			var a := (i + ring * 0.5) / 6.0
			var out := 1.0 - ring * 0.4
			for q: Array in [[_round(a - 0.05) * 0.12, 0.9], [_round(a + 0.05) * 0.12, 0.9], [_round(a) * out + Vector3.UP * (0.45 + ring * 0.45), 0.0]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(q[1], 0))
				st.add_vertex(q[0])
	return st.commit()


func _round(t: float) -> Vector3:
	return Vector3(cos(t * TAU), 0, sin(t * TAU))


func _mist() -> void:
	var at: Array[Transform3D] = []
	for i in 300:
		var p := Vector2(_rng.randf_range(-20, ground.size.x + 20), _rng.randf_range(-20, ground.size.y + 40))
		if at.size() >= 26 or ground.water_at(p) < 4.0 or at.any(func(q: Transform3D) -> bool: return Vector2(q.origin.x, q.origin.z).distance_to(p) < 21.0):
			continue
		var tall := _rng.randf_range(3.0, 5.5)
		at.append(Transform3D(Basis().scaled(Vector3(_rng.randf_range(26, 44), tall, 1)), Vector3(p.x, tall * 0.36, p.y)))
	var m := ShaderMaterial.new()
	m.shader = MIST
	m.set_shader_parameter("paint", load(PAINT))
	mist = m
	_many(QuadMesh.new(), m, at, 0.0)


# --- Drawing it ---------------------------------------------------------------------------------------------------------------------------

func _show(mesh: Mesh, mat: Material, from := 0.0, shade := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if from > 0.0 and mesh.get_aabb().size.length() < 60.0:
		mi.visibility_range_end = from * Quality.reach()
	add_child(mi)
	return mi


## Many of one mesh, a cell of the town at a time so what is out of sight isn't drawn. `more`: [custom data, colour] for each.
func _many(mesh: Mesh, mat: Material, at: Array[Transform3D], from: float, more: Array[Array] = []) -> void:
	var cells := {}
	for i in at.size():
		var key := Vector2i((Vector2(at[i].origin.x, at[i].origin.z) / CELL).floor())
		if not cells.has(key):
			cells[key] = PackedInt32Array()
		var l: PackedInt32Array = cells[key]
		l.append(i)
		cells[key] = l
	for key: Vector2i in cells:
		var l: PackedInt32Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not more.is_empty()
		mm.use_custom_data = not more.is_empty()
		mm.mesh = mesh
		mm.instance_count = l.size()
		for k in l.size():
			mm.set_instance_transform(k, at[l[k]])
			if not more.is_empty():
				mm.set_instance_custom_data(k, more[l[k]][0])
				mm.set_instance_color(k, more[l[k]][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.custom_aabb = mm.get_aabb().grow(1.5)
		if from > 0.0:
			mmi.visibility_range_end = from * Quality.reach() + CELL * 0.5
		add_child(mmi)
