class_name SmallWildlife
extends Node3D
## The small wildlife round Pip in the 3D places (THE-316): birds pecking about that take off when he runs at them, a flock now
## and then across the sky, butterflies by day, dragonflies over the water, fish that rise and leave rings, and fireflies after
## dusk. Scenery only: nothing here talks, blocks the way or is saved. PlaceSounds gives a take-off and a jump their sounds.
##
## Everything lives within REACH of Pip and moves on as he does. Each kind is one MultiMesh, so one draw call however many there
## are, with no lights and no shadows. Off on the Low graphics tier. The places differ only in how they answer the questions
## below; `in_marsh`, `in_valley` and `in_wickwater` fill them in. How-to: docs/recipes/wildlife.md.

enum { PERCHED, LANDING, AWAY }

const REACH := 34.0             ## metres from Pip where a creature is given up and starts again nearer
const FLOCKS := 3
const FLOCK_BIRDS := Vector2i(3, 6)
const SCARE_RUN := 6.5          ## a running Pip this near sends a flock up
const SCARE_WALK := 1.7         ## and a walking one, or a villager
const AWAY_S := 5.0             ## how long they are seen flying off
const LAND_S := 2.6
const BACK_S := Vector2(9.0, 20.0)   ## until others land somewhere else
const SKY_BIRDS := 7
const SKY_EVERY := Vector2(16.0, 40.0)
const BUTTERFLIES := 9
const DRAGONFLIES := 6
const RINGS := 8
const RING_S := 2.8
const RISE_EVERY := Vector2(1.2, 4.0)
const LEAP_S := 0.75
const FIREFLIES := 54
const BIRD_FEET := 0.105        ## the mesh's middle above its feet
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const CREATURE := preload("res://scripts/wildlife/small_wildlife.gdshader")
const RING := preload("res://scripts/wildlife/water_ring.gdshader")
const FIREFLY := preload("res://scripts/wildlife/fireflies.gdshader")
## Birds 0 to 2, butterflies 3 to 6, dragonflies 7 and 8, the fish 9.
const PALETTE: Array[Color] = [Color("b07e52"), Color("5f9fd6"), Color("8f8a90"), Color("f08a2c"), Color("f6f0dc"), Color("6fa8f0"),
	Color("f5d23c"), Color("1fa6b0"), Color("d8483c"), Color("6f93a4")]
## The light -> the colour everything takes. Fireflies come out in the ones in EVENING; none of it in a light not named.
const TONES := {"morning": Color(1.0, 0.97, 0.92), "day": Color(1.0, 1.0, 1.0), "afternoon": Color(1.0, 0.96, 0.88),
	"golden": Color(1.0, 0.88, 0.72), "dusk": Color(0.62, 0.52, 0.66), "bluehour": Color(0.4, 0.42, 0.66), "night": Color(0.3, 0.35, 0.6)}
const EVENING: Array[String] = ["dusk", "bluehour", "night"]

signal took_off(at: Vector3)     ## a flock has gone up
signal jumped(at: Vector3)       ## a fish has come down again

# What the place answers.
var pip_at: Callable            ## () -> Vector3
var running: Callable           ## () -> bool
var light: Callable             ## () -> String, a key of TONES, or another for no wildlife
var on_show: Callable           ## () -> bool: false while a game, a room or a staged scene has the picture
var ground: Callable            ## (x, z) -> float
var open: Callable              ## (Vector2) -> bool: dry, and nothing standing there
var perch: Callable             ## (Pip: Vector2, rng) -> Vector2: somewhere birds might come down, INF for none
var others: Callable            ## () -> PackedVector2Array: who else might walk into them
var waters: Array[Vector3] = [] ## x, z, radius
var water_y := 0.0
var lift := 0.0                 ## how far the paving is drawn over `ground`
var sky_from := 8.0             ## how high the passing flock flies

var scared := 0                 ## flocks sent up since the scene opened, for the probe
var rises := 0                  ## fish risen, for the probe

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _day := true
var _light := "?"
var _was_shown := false
var _look_in := 0.0
var _tone_mat := ShaderMaterial.new()
var _glow_mat := ShaderMaterial.new()
var _birds: MultiMeshInstance3D
var _butterflies: MultiMeshInstance3D
var _dragonflies: MultiMeshInstance3D
var _ring_cards: MultiMeshInstance3D
var _fireflies: MultiMeshInstance3D
var _fish: MultiMeshInstance3D
var _flocks: Array[Dictionary] = []
var _sky := {}
var _sky_in := 6.0
var _flutter: Array[Dictionary] = []
var _hover: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _ring_next := 0
var _rise_in := 0.8
var _leap := {}
var _glow_homes := PackedVector3Array()
var _glow_i := 0


# --- the places --------------------------------------------------------------------------------------------------

## The Prologue's four marsh screens (MarshView3D).
static func in_marsh(view: MarshView3D) -> SmallWildlife:
	var w := SmallWildlife.new()
	var land := view.land
	w._valley(land)
	w.pip_at = func() -> Vector3: return view._stand_in(view.screen.pip).position
	w.running = func() -> bool: return view.screen.pip.gait == "run"
	w.light = func() -> String: return "morning"
	w.on_show = func() -> bool: return true
	w.others = func() -> PackedVector2Array:
		var out := PackedVector2Array()
		for who: Variant in view._people:
			if is_instance_valid(who) and who != view.screen.pip:
				var stand: Node3D = view._people[who]
				out.append(Vector2(stand.position.x, stand.position.z))
		return out
	w.perch = func(by: Vector2, rng: RandomNumberGenerator) -> Vector2:
		var i := rng.randi() % (land.spine.size() - 1)
		var along := land.spine[i + 1] - land.spine[i]
		var at := land.spine[i] + along * rng.randf() + along.orthogonal().normalized() * rng.randf_range(-1.8, 1.8)
		return at if _in_ring(at, by, 9.0, 24.0) else Vector2.INF
	view.add_child(w)
	return w


## The walks of the Prologue: the landing and the road to Wickwater, which ends at dusk.
static func in_valley(world: PrologueOverworld) -> SmallWildlife:
	var w := SmallWildlife.new()
	w._valley(world)
	w.pip_at = func() -> Vector3: return world._pip.position
	w.running = func() -> bool: return world._running
	w.light = func() -> String: return "morning" if world.dusk == null or world.dusk._k < 0.3 else ("golden" if world.dusk._k < 0.6 else "dusk")
	w.on_show = func() -> bool: return true
	w.others = func() -> PackedVector2Array: return PackedVector2Array()
	w.perch = func(by: Vector2, rng: RandomNumberGenerator) -> Vector2:
		var z := by.y + rng.randf_range(-24.0, 14.0)
		var at := Vector2(world.road_x(z) + rng.randf_range(-2.6, 2.6), z)
		return at if _in_ring(at, by, 9.0, 24.0) else Vector2.INF
	world.add_child(w)
	return w


func _valley(world: PrologueOverworld) -> void:
	ground = func(x: float, z: float) -> float: return world.drawn_height(x, z)
	open = func(p: Vector2) -> bool: return world.ground_height(p.x, p.y) > PrologueOverworld.WATER_Y + 0.12
	waters = world.pools.duplicate()
	water_y = PrologueOverworld.WATER_Y


## Wickwater. Birds keep to the streets and the edges of the squares, clear of the crowd.
static func in_wickwater(town: Node3D) -> SmallWildlife:
	var w := SmallWildlife.new()
	w.pip_at = func() -> Vector3: return town._pip.position
	w.running = func() -> bool: return town._run
	w.light = town.light_now
	w.on_show = func() -> bool:
		return town._pip.visible and not town._interior_open and town.place_game == null and not town._story.cinema.on \
				and not town.murk_fight.fighting
	w.ground = town._ground_y
	w.open = func(p: Vector2) -> bool: return town._free(p)
	w.others = func() -> PackedVector2Array:
		var out := PackedVector2Array()
		for n: Dictionary in town._active_npcs:
			out.append(Vector2(n["pos"].x, n["pos"].z))
		return out
	w.perch = func(by: Vector2, rng: RandomNumberGenerator) -> Vector2:
		# On the street, where he'll come running; or the edge of a square, away from its middle.
		if rng.randf() < 0.7 and not town.streets.is_empty():
			var near: Array[Dictionary] = []
			for st: Dictionary in town.streets:
				if Geometry2D.get_closest_point_to_segment(by, st["a"], st["b"]).distance_to(by) < 22.0:
					near.append(st)
			if near.is_empty():
				return Vector2.INF
			var pick := near[rng.randi() % near.size()]
			var a: Vector2 = pick["a"]
			var b: Vector2 = pick["b"]
			var at: Vector2 = a.lerp(b, rng.randf()) + (b - a).orthogonal().normalized() * town.street_half * rng.randf_range(-0.75, 0.75)
			return at if _in_ring(at, by, 9.0, 24.0) else Vector2.INF
		for sq: Dictionary in town.squares.values():
			var c: Vector2 = sq["c"]
			var r := float(sq["r"])
			if by.distance_to(c) < r + 20.0:
				var at := c + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.65, 0.95)
				if _in_ring(at, by, 9.0, 24.0):
					return at
		return Vector2.INF
	for pond: Dictionary in town._terrain.ponds:
		w.waters.append(Vector3(pond["c"].x, pond["c"].y, float(pond["r"])))
	w.water_y = -0.525
	w.sky_from = 13.0
	w.lift = 0.06
	town.add_child(w)
	return w


static func _in_ring(at: Vector2, by: Vector2, near: float, far: float) -> bool:
	var d := at.distance_to(by)
	return d >= near and d <= far


# --- setting up --------------------------------------------------------------------------------------------------

func _ready() -> void:
	name = "SmallWildlife"
	_rng.randomize()
	_tone_mat.shader = CREATURE
	_tone_mat.set_shader_parameter("palette", PackedColorArray(PALETTE))
	_birds = _many("Birds", WildlifeMeshes.bird(), _tone_mat, FLOCKS * FLOCK_BIRDS.y + SKY_BIRDS)
	_butterflies = _many("Butterflies", WildlifeMeshes.butterfly(), _tone_mat, BUTTERFLIES)
	_dragonflies = _many("Dragonflies", WildlifeMeshes.dragonfly(), _tone_mat, DRAGONFLIES)
	_fish = _many("Fish", WildlifeMeshes.fish(), _tone_mat, 1)
	var card := PlaneMesh.new()
	card.size = Vector2.ONE
	var ring_mat := ShaderMaterial.new()
	ring_mat.shader = RING
	_ring_cards = _many("Rings", card, ring_mat, RINGS)
	var dot := QuadMesh.new()
	_glow_mat.shader = FIREFLY
	_fireflies = _many("Fireflies", dot, _glow_mat, FIREFLIES)
	for i in FLOCKS:
		_flocks.append({"state": AWAY, "t": INF, "back": 0.0, "birds": [], "first": true})
	for i in BUTTERFLIES:
		_flutter.append({"home": Vector3.INF, "seed": _rng.randf() * 100.0, "size": 0.0, "tint": 3 + i % 4, "at": Vector3.ZERO, "yaw": 0.0, "wait": 0.0})
	for i in DRAGONFLIES:
		_hover.append({"home": Vector3.INF, "at": Vector3.ZERO, "to": Vector3.ZERO, "yaw": 0.0, "wait": 0.0, "size": 0.0, "tint": 7 + i % 2})
	for i in RINGS:
		_rings.append({"at": Vector3.ZERO, "age": 1.0, "wide": 1.0, "strong": 1.0})
	_glow_homes.resize(FIREFLIES)
	_glow_homes.fill(Vector3.INF)
	for m: MultiMeshInstance3D in [_birds, _butterflies, _dragonflies, _fish, _ring_cards, _fireflies]:
		m.visible = false


func _many(called: String, mesh: Mesh, mat: Material, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true   # Compatibility draws a mesh's own colours black without it
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, HIDDEN)
		mm.set_instance_color(i, Color.WHITE)
	mm.custom_aabb = AABB(Vector3(-2000, -200, -2000), Vector3(4000, 400, 4000))   # they go wherever Pip goes
	var node := MultiMeshInstance3D.new()
	node.name = called
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


# --- every frame -------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var now: String = light.call()
	var show_: bool = Quality.current() != Quality.Tier.LOW and TONES.has(now) and on_show.call()
	if show_ != _was_shown:
		_was_shown = show_
		visible = show_
	if not show_:
		return
	_t += delta
	if now != _light:
		_light = now
		_day = now not in EVENING
		var tone: Color = TONES[now]
		_tone_mat.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
		_glow_mat.set_shader_parameter("lit", 0.75 if now == "dusk" else 1.0)
	var pip: Vector3 = pip_at.call()
	var by := Vector2(pip.x, pip.z)
	_look_in -= delta
	var look := _look_in <= 0.0
	if look:
		_look_in = 0.12
	_run_flocks(delta, pip, by, look)
	_run_sky(delta)
	_birds.visible = _any_birds()
	_run_butterflies(delta, by)
	_run_dragonflies(delta, by)
	_run_fish(delta, by)
	_run_fireflies(by)


# --- birds on the ground -----------------------------------------------------------------------------------------

func _run_flocks(delta: float, pip: Vector3, by: Vector2, look: bool) -> void:
	var crowd := PackedVector2Array()
	if look and _day:
		crowd = others.call()
	for f in _flocks.size():
		var flock := _flocks[f]
		flock["t"] += delta
		match int(flock["state"]):
			AWAY:
				if flock["t"] > AWAY_S and not (flock["birds"] as Array).is_empty():
					for i in FLOCK_BIRDS.y:
						_birds.multimesh.set_instance_transform(f * FLOCK_BIRDS.y + i, HIDDEN)
					flock["birds"] = []
				if (flock["birds"] as Array).is_empty() and look and _day and flock["t"] > float(flock["back"]):
					_bring(flock, by, crowd)
			_:
				if not _day:
					_send_up(flock, pip)
				elif look and _scares(flock, by, crowd):
					scared += 1
					_send_up(flock, pip)
				elif by.distance_to(flock["at"]) > REACH:
					_send_up(flock, pip)
					flock["back"] = 0.0
		var birds: Array = flock["birds"]
		for i in birds.size():
			_move_bird(birds[i], flock, f * FLOCK_BIRDS.y + i, delta)


## A new flock: standing there already as the place opens, flying in afterwards.
func _bring(flock: Dictionary, by: Vector2, crowd: PackedVector2Array) -> void:
	for tries in (12 if _t < 3.0 else 2):   # the look at who is standing where is dear: 12 at once was a 6 ms frame
		var at: Vector2 = perch.call(by, _rng)
		if at == Vector2.INF or not open.call(at):
			continue
		var clear := true
		for p in crowd:
			clear = clear and p.distance_to(at) > SCARE_WALK + 2.0
		for other in _flocks:
			clear = clear and (other == flock or (other["birds"] as Array).is_empty() or at.distance_to(other["at"]) > 7.0)
		if not clear:
			continue
		var birds: Array[Dictionary] = []
		var tint := _rng.randi() % 3
		var wind := Vector2.from_angle(_rng.randf() * TAU)
		for i in _rng.randi_range(FLOCK_BIRDS.x, FLOCK_BIRDS.y):
			var spot := at + Vector2.from_angle(_rng.randf() * TAU) * 1.7 * sqrt(_rng.randf())
			if not open.call(spot):
				continue
			var down := _on_ground(spot)
			var high := down + Vector3(wind.x * 15.0, 11.0 + _rng.randf() * 3.0, wind.y * 15.0)
			birds.append({"at": down if flock["first"] else high, "from": high, "spot": down, "yaw": _rng.randf() * TAU, "beat": _rng.randf() * TAU,
				"late": _rng.randf() * 0.9, "next": _rng.randf() * 2.0, "act": "", "act_t": 0.0, "to": down, "vel": Vector3.ZERO,
				"tint": tint, "size": _rng.randf_range(1.15, 1.4)})
		if birds.size() < 2:
			continue
		flock["at"] = at
		flock["birds"] = birds
		flock["state"] = PERCHED if flock["first"] else LANDING
		flock["first"] = false
		flock["t"] = 0.0
		return


func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, float(ground.call(p.x, p.y)) + BIRD_FEET + lift, p.y)


func _scares(flock: Dictionary, by: Vector2, crowd: PackedVector2Array) -> bool:
	var at: Vector2 = flock["at"]
	if by.distance_to(at) < 1.5 + (SCARE_RUN if running.call() else SCARE_WALK):
		return true
	for p in crowd:
		if p.distance_to(at) < SCARE_WALK:
			return true
	return false


## Up and away from Pip, one just after another.
func _send_up(flock: Dictionary, pip: Vector3) -> void:
	flock["state"] = AWAY
	flock["t"] = 0.0
	flock["back"] = AWAY_S + _rng.randf_range(BACK_S.x, BACK_S.y)
	var at: Vector2 = flock["at"]
	var off := (at - Vector2(pip.x, pip.z)).normalized()
	took_off.emit(Vector3(at.x, pip.y, at.y))
	for b: Dictionary in flock["birds"]:
		var way := off.rotated(_rng.randf_range(-0.55, 0.55)) * _rng.randf_range(4.0, 6.0)
		b["late"] = _rng.randf() * 0.4
		b["vel"] = Vector3(way.x, _rng.randf_range(3.4, 5.0), way.y)


func _move_bird(b: Dictionary, flock: Dictionary, index: int, delta: float) -> void:
	var fold := 0.0
	var raised := 0.0
	var pitch := 0.0
	var size: float = b["size"]
	var t: float = flock["t"]
	var at: Vector3 = b["at"]
	b["beat"] += delta * 34.0
	match int(flock["state"]):
		PERCHED:
			fold = 1.0
			pitch = _potter(b, delta)
			at = b["at"]
		LANDING:
			var k := clampf((t - float(b["late"])) / LAND_S, 0.0, 1.0)
			var ease_ := 1.0 - (1.0 - k) * (1.0 - k)
			var from: Vector3 = b["from"]
			var spot: Vector3 = b["spot"]
			var to := Vector3(lerpf(from.x, spot.x, ease_), lerpf(from.y, spot.y, smoothstep(0.0, 1.0, k)), lerpf(from.z, spot.z, ease_))
			b["yaw"] = atan2(from.x - spot.x, from.z - spot.z)
			at = to
			raised = sin(float(b["beat"]) * (0.6 if k < 0.6 else 1.0)) * 0.95 + 0.15
			pitch = lerpf(-0.25, 0.65, smoothstep(0.55, 0.95, k)) * (1.0 - smoothstep(0.96, 1.0, k))   # he leans back to brake
			fold = smoothstep(0.97, 1.0, k)
			size *= smoothstep(0.0, 0.15, k)
			if t > LAND_S + 1.0:
				flock["state"] = PERCHED
		AWAY:
			if t < float(b["late"]):
				fold = 1.0
			else:
				var vel: Vector3 = b["vel"]
				vel.y = maxf(vel.y - delta * 0.7, 1.0)
				vel += Vector3(vel.x, 0.0, vel.z).normalized() * delta * 1.6
				b["vel"] = vel
				at += vel * delta
				b["yaw"] = lerp_angle(float(b["yaw"]), atan2(-vel.x, -vel.z), 1.0 - exp(-delta * 9.0))
				raised = sin(float(b["beat"])) * 1.0 + 0.1
				pitch = 0.45 * (1.0 - smoothstep(0.3, 2.0, t))
				size *= 1.0 - smoothstep(AWAY_S - 1.2, AWAY_S, t)
	b["at"] = at
	_place(_birds, index, at, float(b["yaw"]), pitch, 0.0, size, Color(raised, fold, 0.0, b["tint"]))


## A bird with nobody after it: pecks, hops a step, looks about. Returns how far it is tipped.
func _potter(b: Dictionary, delta: float) -> float:
	b["next"] -= delta
	if float(b["next"]) <= 0.0 and b["act"] == "":
		b["next"] = _rng.randf_range(0.3, 1.8)
		b["act_t"] = 0.0
		var pick := _rng.randf()
		if pick < 0.5:
			b["act"] = "peck"
		elif pick < 0.85:
			b["yaw"] = float(b["yaw"]) + _rng.randf_range(-0.9, 0.9)
			var step := Vector2(-sin(b["yaw"]), -cos(b["yaw"])) * _rng.randf_range(0.16, 0.34)
			var spot: Vector3 = b["spot"]
			var p := Vector2(spot.x, spot.z) + step
			if open.call(p):
				b["act"] = "hop"
				b["to"] = _on_ground(p)
		else:
			b["yaw"] = float(b["yaw"]) + _rng.randf_range(-1.4, 1.4)
	if b["act"] == "":
		return 0.0
	b["act_t"] += delta
	var t: float = b["act_t"]
	if b["act"] == "peck":
		if t > 0.62:
			b["act"] = ""
		return -0.85 * absf(sin(t / 0.62 * TAU))
	var k := minf(t / 0.2, 1.0)
	b["at"] = (b["spot"] as Vector3).lerp(b["to"], k) + Vector3.UP * sin(k * PI) * 0.09
	if k >= 1.0:
		b["spot"] = b["to"]
		b["act"] = ""
	return 0.0


func _any_birds() -> bool:
	if not _sky.is_empty():
		return true
	for flock in _flocks:
		if not (flock["birds"] as Array).is_empty():
			return true
	return false


# --- birds across the sky ----------------------------------------------------------------------------------------

## Now and then a loose V crosses ahead of the camera, high up.
func _run_sky(delta: float) -> void:
	var first := FLOCKS * FLOCK_BIRDS.y
	if _sky.is_empty():
		_sky_in -= delta
		var cam := get_viewport().get_camera_3d()
		if _sky_in > 0.0 or not _day or cam == null:
			return
		_sky_in = _rng.randf_range(SKY_EVERY.x, SKY_EVERY.y)
		var ahead := -cam.global_basis.z
		ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
		var side := ahead.cross(Vector3.UP) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_sky = {"at": cam.global_position + ahead * _rng.randf_range(42.0, 58.0) - side * 48.0 + Vector3.UP * _rng.randf_range(sky_from - 1.0, sky_from + 2.0),
			"way": (side + ahead * _rng.randf_range(-0.15, 0.3)).normalized(), "t": 0.0, "count": _rng.randi_range(4, SKY_BIRDS)}
	_sky["t"] += delta
	var t: float = _sky["t"]
	var way: Vector3 = _sky["way"]
	var out := t > 15.0
	for i in SKY_BIRDS:
		if out or i >= int(_sky["count"]):
			_birds.multimesh.set_instance_transform(first + i, HIDDEN)
			continue
		var arm := (i + 1) / 2
		var back := -way * arm * 1.9 + way.cross(Vector3.UP) * arm * (1.5 if i % 2 == 0 else -1.5)
		var at: Vector3 = _sky["at"] + way * 6.6 * t + back + Vector3.UP * (sin(t * 0.8 + i) * 0.35 + arm * 0.2)
		var glide := sin(t * 0.9 + i * 1.3) < -0.35
		_place(_birds, first + i, at, atan2(-way.x, -way.z), 0.0, 0.0, 2.3 * smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(14.4, 15.0, t)),
				Color(0.2 if glide else sin(t * 10.0 + i * 1.1) * 0.75 + 0.1, 0.0, 0.0, 2.0))
	if out:
		_sky = {}


# --- butterflies -------------------------------------------------------------------------------------------------

func _run_butterflies(delta: float, by: Vector2) -> void:
	var any := false
	for i in BUTTERFLIES:
		var b := _flutter[i]
		var home: Vector3 = b["home"]
		var here := home != Vector3.INF
		var stay := here and _day and by.distance_to(Vector2(home.x, home.z)) < REACH - 8.0
		b["size"] = move_toward(b["size"], 1.0 if stay else 0.0, delta * 1.6)
		if not stay and float(b["size"]) <= 0.0:
			b["home"] = Vector3.INF
			b["wait"] -= delta
			if _day and float(b["wait"]) <= 0.0:
				b["wait"] = 0.3
				var p := by + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.5, 20.0)
				if open.call(p):
					b["home"] = Vector3(p.x, float(ground.call(p.x, p.y)), p.y)
			if here:
				_butterflies.multimesh.set_instance_transform(i, HIDDEN)
			continue
		any = true
		var t: float = _t * 0.55 + float(b["seed"])
		var at := home + Vector3(sin(t) * 1.3 + sin(t * 2.7) * 0.5, 0.75 + sin(t * 1.9) * 0.35 + absf(sin(t * 7.0)) * 0.16, cos(t * 0.8) * 1.3 + sin(t * 2.2) * 0.5)
		var off := Vector2(at.x, at.z) - by
		if off.length() < 1.3:   # round him, not through him
			var push := off.normalized() * (1.3 - off.length())
			at += Vector3(push.x, (1.3 - off.length()) * 0.7, push.y)
		var moved: Vector3 = at - (b["at"] as Vector3)
		b["at"] = at
		if Vector2(moved.x, moved.z).length() > 0.0005:
			b["yaw"] = lerp_angle(float(b["yaw"]), atan2(-moved.x, -moved.z), 1.0 - exp(-delta * 7.0))
		_place(_butterflies, i, at, b["yaw"], 0.35, 0.0, float(b["size"]) * 1.3, Color(0.35 + sin(_t * 15.0 + float(b["seed"])) * 0.95, 0.0, 0.0, b["tint"]))
	_butterflies.visible = any


# --- over the water ----------------------------------------------------------------------------------------------

## A bit of open water within `reach` of Pip, INF when there is none.
func _water_near(by: Vector2, reach: float) -> Vector3:
	var near: Array[Vector3] = []
	for w in waters:
		if by.distance_to(Vector2(w.x, w.y)) < w.z + reach:
			near.append(w)
	if near.is_empty():
		return Vector3.INF
	for tries in 5:
		var w := near[_rng.randi() % near.size()]
		var p := Vector2(w.x, w.y) + Vector2.from_angle(_rng.randf() * TAU) * w.z * sqrt(_rng.randf())
		if w.z > reach:   # a lake: the part of it that is near him
			p = by + Vector2.from_angle(_rng.randf() * TAU) * reach * sqrt(_rng.randf())
		if by.distance_to(p) < reach and p.distance_to(Vector2(w.x, w.y)) < w.z * 1.1 and float(ground.call(p.x, p.y)) < water_y - 0.15:
			return Vector3(p.x, water_y, p.y)
	return Vector3.INF


## They hang still, then are somewhere else.
func _run_dragonflies(delta: float, by: Vector2) -> void:
	var any := false
	for i in DRAGONFLIES:
		var d := _hover[i]
		var home: Vector3 = d["home"]
		var here := home != Vector3.INF
		var stay := here and _day and by.distance_to(Vector2(home.x, home.z)) < REACH - 8.0
		d["size"] = move_toward(d["size"], 1.0 if stay else 0.0, delta * 2.0)
		d["wait"] -= delta
		if not stay and float(d["size"]) <= 0.0:
			d["home"] = Vector3.INF
			if _day and float(d["wait"]) <= 0.0:
				d["wait"] = 0.6
				var at := _water_near(by, 20.0)
				if at != Vector3.INF:
					d["home"] = at
					d["at"] = at + Vector3.UP * 0.7
					d["to"] = d["at"]
			if here:
				_dragonflies.multimesh.set_instance_transform(i, HIDDEN)
			continue
		any = true
		if float(d["wait"]) <= 0.0:
			d["wait"] = _rng.randf_range(0.5, 2.2)
			var next := home + Vector3(_rng.randf_range(-2.4, 2.4), _rng.randf_range(0.35, 1.15), _rng.randf_range(-2.4, 2.4))
			var way: Vector3 = next - (d["to"] as Vector3)
			d["to"] = next
			d["yaw"] = atan2(-way.x, -way.z)
		d["at"] = (d["at"] as Vector3).lerp(d["to"], 1.0 - exp(-delta * 5.5))
		var left: float = (d["at"] as Vector3).distance_to(d["to"])
		_place(_dragonflies, i, (d["at"] as Vector3) + Vector3.UP * sin(_t * 3.0 + i) * 0.03, d["yaw"], -minf(left * 0.2, 0.3), 0.0, float(d["size"]) * 1.35,
				Color(0.08, 0.0, 0.42, d["tint"]))
	_dragonflies.visible = any


func _run_fish(delta: float, by: Vector2) -> void:
	_rise_in -= delta
	if _rise_in <= 0.0:
		_rise_in = _rng.randf_range(RISE_EVERY.x, RISE_EVERY.y)
		var at := _water_near(by, 24.0)
		if at != Vector3.INF:
			rises += 1
			if _leap.is_empty() and _day and _rng.randf() < 0.3:
				_start_leap(at)
			else:
				ring(at, _rng.randf_range(1.0, 1.9), 0.75)
	var any := false
	for i in RINGS:
		var r := _rings[i]
		if float(r["age"]) >= 1.0:
			continue
		r["age"] = minf(float(r["age"]) + delta / RING_S, 1.0)
		if float(r["age"]) >= 1.0:
			_ring_cards.multimesh.set_instance_transform(i, HIDDEN)
			continue
		any = true
		_ring_cards.multimesh.set_instance_custom_data(i, Color(r["age"], float(r["strong"]) * (1.0 if _day else 0.45), 0.0, 0.0))
	_ring_cards.visible = any
	if _leap.is_empty():
		return
	_leap["t"] += delta
	var k: float = _leap["t"] / LEAP_S
	var from: Vector3 = _leap["from"]
	var to: Vector3 = _leap["to"]
	if k >= 1.0:
		ring(to, 2.0, 1.0)
		jumped.emit(to)
		_leap = {}
		_fish.visible = false
		return
	var way := to - from
	_place(_fish, 0, from.lerp(to, k) + Vector3.UP * (sin(k * PI) * 0.62 - 0.12), atan2(-way.x, -way.z), lerpf(1.0, -1.0, k), 0.0, 1.1, Color(0, 0, 0, 9))


func _start_leap(at: Vector3) -> void:
	var to := at + Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * 0.75
	if float(ground.call(to.x, to.z)) > water_y - 0.15:
		ring(at, 1.4, 0.75)
		return
	_leap = {"from": at, "to": to, "t": 0.0}
	_fish.visible = true
	ring(at, 1.3, 0.8)


## A ring on the water at `at`, growing to `wide` metres across.
func ring(at: Vector3, wide: float, strong: float) -> void:
	_rings[_ring_next] = {"at": at, "age": 0.0, "wide": wide, "strong": strong}
	_ring_cards.multimesh.set_instance_transform(_ring_next, Transform3D(Basis.from_scale(Vector3(wide, 1.0, wide)), Vector3(at.x, water_y + 0.03, at.z)))
	_ring_cards.multimesh.set_instance_custom_data(_ring_next, Color(0.0, strong, 0.0, 0.0))
	_ring_next = (_ring_next + 1) % RINGS


# --- after dusk --------------------------------------------------------------------------------------------------

## A few are looked at each frame, and the ones left behind come up again near him. The shader does the flying.
func _run_fireflies(by: Vector2) -> void:
	_fireflies.visible = not _day
	if _day:
		return
	for n in 3:
		_glow_i = (_glow_i + 1) % FIREFLIES
		var home := _glow_homes[_glow_i]
		if home != Vector3.INF and by.distance_to(Vector2(home.x, home.z)) < REACH - 6.0:
			continue
		var p := by + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.0, 22.0)
		if not open.call(p):
			return   # one try a frame
		home = Vector3(p.x, float(ground.call(p.x, p.y)) + _rng.randf_range(0.6, 2.0), p.y)
		_glow_homes[_glow_i] = home
		_fireflies.multimesh.set_instance_transform(_glow_i, Transform3D(Basis.IDENTITY, home))
		_fireflies.multimesh.set_instance_custom_data(_glow_i, Color(_rng.randf(), _rng.randf(), _rng.randf_range(0.36, 0.62), 0.0))
		return


func _place(on: MultiMeshInstance3D, i: int, at: Vector3, yaw: float, pitch: float, roll: float, size: float, custom: Color) -> void:
	on.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(pitch, yaw, roll)).scaled(Vector3.ONE * maxf(size, 0.0001)), at))
	on.multimesh.set_instance_custom_data(i, custom)
