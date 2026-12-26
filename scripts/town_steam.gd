class_name TownSteam
extends Node3D
## Steam at the Steam Baths and on Steamy Canal, and thin smoke from some of the town's chimneys (THE-317). Scenery only.
## All of it is one MultiMesh, one draw call, and the puffs move in the shader (town_steam.gdshader). When a piece of town loads
## or goes, the list is made again from the houses standing. Off on Low; half the puffs on Medium. Not in the title screen's town. Recipe: docs/recipes/town-steam.md.

const SHADER := preload("res://scripts/town_steam.gdshader")
const KitHouse := preload("res://scripts/kit_house.gd")
const District := preload("res://scripts/district_3d.gd")
const HOUSES := "res://assets/houses/wickwater/"
const TOWN := "res://assets/town3d/"

## Where a model's chimney ends, in shares of its width: x, up, z from the middle of its foot. A model that isn't here has none.
const CHIMNEYS := {
	TOWN + "house_a.glb": Vector3(0.34, 1.09, 0.02),
	TOWN + "house_b.glb": Vector3(-0.22, 1.64, -0.26),
	TOWN + "shop.glb": Vector3(0.34, 1.2, -0.26),   # the end of the wisp that is part of the model
}
const BATH := HOUSES + "bath.glb"
## The bathhouse breathes out under its eaves, floor by floor (the same shares).
const EAVES: Array[Vector3] = [Vector3(0.3, 0.2, 0.52), Vector3(-0.3, 0.2, 0.52), Vector3(0.2, 0.44, 0.46), Vector3(-0.2, 0.44, 0.46),
		Vector3(0.4, 0.3, -0.1), Vector3(-0.4, 0.3, -0.1), Vector3(0.0, 0.66, 0.4)]

## Each kind: puffs, seconds one lasts, metres up, metres downwind, first and last size, strength, how white, spread at the foot,
## how far off it shows and, for the big ones, how near it stops: they are for seeing from afar and would drown the square.
const KINDS := {
	"bank": {"n": 24, "life": 18.0, "rise": 7.0, "drift": 6.0, "from": 7.0, "to": 13.0, "alpha": 1.0, "white": 1.0, "spread": 1.0, "near": 28.0, "reach": 420.0},
	"over": {"n": 10, "life": 13.0, "rise": 9.0, "drift": 9.0, "from": 4.0, "to": 9.0, "alpha": 0.8, "white": 1.0, "spread": 3.0, "near": 24.0, "reach": 420.0},
	"eaves": {"n": 9, "life": 6.0, "rise": 7.0, "drift": 4.0, "from": 1.4, "to": 4.5, "alpha": 0.8, "white": 1.0, "spread": 0.8, "reach": 100.0},
	"roof": {"n": 10, "life": 6.5, "rise": 8.0, "drift": 4.0, "from": 0.8, "to": 3.4, "alpha": 0.85, "white": 1.0, "spread": 0.1, "reach": 100.0},
	"vent": {"n": 9, "life": 3.6, "rise": 3.6, "drift": 0.9, "from": 0.6, "to": 2.2, "alpha": 0.8, "white": 1.0, "spread": 0.2, "near": 5.0, "reach": 80.0},
	"mist": {"n": 14, "life": 7.0, "rise": 1.6, "drift": 1.4, "from": 1.6, "to": 3.2, "alpha": 0.3, "white": 1.0, "spread": 1.0, "near": 8.0, "reach": 80.0},
	"smoke": {"n": 10, "life": 8.0, "rise": 7.0, "drift": 4.5, "from": 0.45, "to": 2.1, "alpha": 0.75, "white": 0.0, "spread": 0.05, "reach": 125.0},
}
const SMOKE_IN_10 := 6          ## this many chimneys in ten have a fire under them
const VENTS_EVERY := 8.0       ## metres of a square's edge to one vent, in the Steam Baths
const MISTY: Array[String] = ["Steamy Canal", "Steam Path", "Foot Bath Garden"]
const BANK_WIDE := 12.0         ## metres past a square's edge its bank of steam lies. Low, too: the camera looks down, so from across town the top of the picture is only a few metres up
const LOOK_EVERY := 0.5         ## seconds between looks at what is standing
const BUDGET_MS := 0.7         ## of a frame, while a new list is made: in one go it was a 17 ms frame each time a street loaded
const FLOATS := 20              ## a puff in the MultiMesh's buffer: 12 of place, 4 of colour, 4 of custom

var sources := {}               ## kind -> how many there are now, for the probe
var _host: Node3D
var _mm := MultiMesh.new()
var _mat := ShaderMaterial.new()
var _seen: Array                # the host's blockers when the list was last made
var _tier := -1
var _wait := 0.0
var _buf := PackedFloat32Array()
var _light := Color.TRANSPARENT
var _todo: Array[Callable] = [] # what is left to do of the list being made
var _found := {}                # and its `sources`
var _houses := {}               # where a house stands -> [its model, then each of its sources: kind and puffs]
var _kept := {}                 # a source's puffs, made once: they never change


static func attach(host: Node3D) -> TownSteam:
	var s := TownSteam.new()
	s.name = "TownSteam"
	s._host = host
	host.add_child(s)
	return s


func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.028
	noise.fractal_octaves = 3
	var curls := NoiseTexture2D.new()
	curls.width = 128
	curls.height = 128
	curls.seamless = true
	curls.noise = noise
	_mat.shader = SHADER
	_mat.set_shader_parameter("curls", curls)
	_mat.render_priority = 1   # over the lamps' halos and the lake; well under the words
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = QuadMesh.new()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-2000, -50, -2000), Vector3(4000, 200, 4000))   # the puffs leave their feet, and one call is cheap
	add_child(mmi)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		var tier := Quality.current()
		if tier != _tier or not is_same(_seen, _host._active_blockers):
			if tier != _tier:
				_houses.clear()
			_tier = tier
			_seen = _host._active_blockers
			visible = tier > Quality.Tier.LOW
			if visible:
				_fill()
	if not _todo.is_empty():
		_work(INF if _mm.instance_count == 0 or _host.slice_ms > _host.SLICE_MS else BUDGET_MS)   # at once while nothing shows yet
	if visible:
		_tint()


## Lit by the hour: bright by day, rose at dusk, a dim blue at night, green in the murk.
func _tint() -> void:
	var env: Environment = _host._env
	var sun: DirectionalLight3D = _host._sun
	var light := env.fog_light_color.lerp(sun.light_color * minf(sun.light_energy, 1.0), 0.45)
	if light.is_equal_approx(_light):
		return
	_light = light
	var lum := light.get_luminance()
	_mat.set_shader_parameter("steam", light.lerp(Color.WHITE, 0.8 * lum).lightened(0.12))
	_mat.set_shader_parameter("gain", lerpf(0.85, 1.45, lum))
	_mat.set_shader_parameter("smoke", light.darkened(0.38).lerp(Color(0.5, 0.5, 0.55), 0.25 * lum))


## Whether square `id` is one of the baths (the town kit's `steam_prefix`).
func _baths(id: String) -> bool:
	var prefix: String = _host.town_kit.steam_prefix
	return prefix != "" and id.begins_with(prefix)


## Lists what there is to do for a new list of puffs. The old list stands until the new one is ready.
func _fill() -> void:
	_todo.clear()
	_found = {}
	_buf = PackedFloat32Array()
	for blk: Dictionary in _seen:
		if blk.has("model"):
			_todo.append(_house.bind(blk))
	for id: String in _host.squares:
		if _host._chunks.get(id, {}).get("state", "") != "ready":
			continue
		var sq: Dictionary = _host.squares[id]
		if _baths(id):
			_todo.append(_vents.bind(sq))
		if String(sq.get("name", "")) in MISTY:
			_todo.append(_mist.bind(sq))
	# the steam over the baths stands whether or not they are loaded, so you can steer by it from across town
	for id: String in _host.squares:
		if _baths(id):
			_todo.append(_over.bind(_host.squares[id]))
	_todo.reverse()   # worked from the end


func _work(ms: float) -> void:
	var from := Time.get_ticks_usec()
	while not _todo.is_empty():
		(_todo.pop_back() as Callable).call()
		if (Time.get_ticks_usec() - from) / 1000.0 > ms:
			break
	if not _todo.is_empty():
		return
	sources = _found
	_mm.instance_count = 0
	_mm.instance_count = _buf.size() / FLOATS
	if not _buf.is_empty():
		_mm.buffer = _buf


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, _host._ground_y(p.x, p.y), p.y)


## A house's chimney (steam in the Steam Baths, smoke anywhere else), or the bathhouse's eaves.
func _house(blk: Dictionary) -> void:
	var p: Vector2 = blk["c"]
	var model: String = blk["model"]
	var known: Array = _houses.get(p, [])
	if not known.is_empty() and known[0] == model:
		for i in range(1, known.size()):
			_put(known[i][0], known[i][1])
		return
	known = [model]
	_houses[p] = known
	var width: float = blk["house"]
	var foot := _ground(p) + Vector3.UP * float(blk["lift"])
	var turn := Basis(Vector3.UP, deg_to_rad(float(blk["yaw"])))
	if model == BATH:
		for e in EAVES:
			known.append(_add("eaves", foot + turn * e * width))
		return
	var top := Vector3.INF
	if model == "kit":
		var shape := District.kit_shape(p, width)
		top = KitHouse.chimney_top(shape[0], shape[1], shape[2], shape[3])
	elif CHIMNEYS.has(model):
		top = (CHIMNEYS[model] as Vector3) * width
	if top == Vector3.INF:
		return
	if _in_baths(p):
		known.append(_add("roof", foot + turn * top))
	elif absi(hash(Vector2i(p.round()))) % 10 < SMOKE_IN_10:
		known.append(_add("smoke", foot + turn * top))


func _in_baths(p: Vector2) -> bool:
	for id: String in _host.squares:
		if _baths(id) and (_host.squares[id]["c"] as Vector2).distance_to(p) < float(_host.squares[id]["r"]) + 16.0:
			return true
	return false


## Steam over the roofs round a square, and the bank lying on the whole of it that shows from afar.
func _over(sq: Dictionary) -> void:
	var c: Vector2 = sq["c"]
	var r := float(sq["r"])
	for i in 3:
		_add("over", _ground(c + Vector2.from_angle(TAU * (i + 0.6) / 3.0) * (r + 7.0)) + Vector3.UP * 4.5)
	_add("bank", _ground(c) + Vector3.UP, r + BANK_WIDE)


## Vents round the edge of a Steam Baths square, on open ground.
func _vents(sq: Dictionary) -> void:
	var c: Vector2 = sq["c"]
	var r := float(sq["r"]) - 0.6
	var n := int(TAU * r / VENTS_EVERY)
	for i in n:
		var p := c + Vector2.from_angle(TAU * (i + 0.37) / n) * r
		if _host._free(p):
			_add("vent", _ground(p))


## Mist lying on a square: the foot bath's over its water, the canal's and the path's along both sides.
func _mist(sq: Dictionary) -> void:
	var c: Vector2 = sq["c"]
	for it: Dictionary in sq.get("place", []):
		if it.get("word", "") == "pond":
			_add("mist", _ground(c + Vector2(it["at"][0], it["at"][1])) + Vector3.UP * 0.3, 2.2)
			return
	var r := float(sq["r"])
	for i in 6:
		_add("mist", _ground(c + Vector2.from_angle(TAU * (i + 0.2) / 6.0) * r * 0.95), 3.0)


func _add(kind: String, at: Vector3, spread := -1.0) -> Array:
	var key := "%s %.1v %d" % [kind, at, _tier]
	if not _kept.has(key):
		_kept[key] = _puffs(kind, at, spread)
	_put(kind, _kept[key])
	return [kind, _kept[key]]


func _put(kind: String, puffs: PackedFloat32Array) -> void:
	_found[kind] = int(_found.get(kind, 0)) + 1
	_buf.append_array(puffs)


func _puffs(kind: String, at: Vector3, spread: float) -> PackedFloat32Array:
	var k: Dictionary = KINDS[kind]
	var n := int(k["n"])
	if _tier <= Quality.Tier.MEDIUM:
		n = ceili(n / 2.0)
	var wide := float(k["spread"]) if spread < 0.0 else spread
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at.round())
	var first := rng.randf()
	var out := PackedFloat32Array()
	for i in n:
		var foot := at
		var off := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * wide
		foot += Vector3(off.x, 0.0, off.y)
		var reach := float(k["reach"])
		var big := rng.randf_range(0.8, 1.2)
		out.append_array([reach, 0, 0, foot.x, 0, float(k.get("near", 1.5)), 0, foot.y, 0, 0, reach, foot.z,
				k["white"], k["alpha"], float(k["from"]) * big / 16.0, float(k["to"]) * big / 16.0,
				fposmod(first + (i + rng.randf_range(-0.3, 0.3)) / n, 1.0), 1.0 / float(k["life"]), k["rise"], k["drift"]])
	return out
