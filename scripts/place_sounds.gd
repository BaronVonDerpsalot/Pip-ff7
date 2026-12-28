class_name PlaceSounds
extends Node3D
## What a place sounds like when nobody is talking (THE-312): the fountain, the pipes of the Steam Baths, wind in the reeds, the kitchen's
## pot, the Bog Organ snoring; and birds by day, crickets, frogs and an owl by night. Each loop belongs to spots on the map (`spots`): it
## swells as Pip nears one and comes from that side. Birds and the like are single calls, here and there, with quiet between them.
## Everything sinks under a conversation, comes up a little while the music rests, and goes nearly silent in the murk.
## The files are assets/audio/places/: recordings, and a few made from nothing (docs/audio/sources.md). Recipe: docs/recipes/place-sounds.md.

const DIR := "res://assets/audio/places/"
## Each loop: its loudness right at a spot (dB), and the metres from the spot's edge at which it is full and gone.
const LOOPS := {
	"fountain": {"db": -5.0, "near": 1.0, "far": 24.0},
	"trickle": {"db": -8.0, "near": 0.0, "far": 13.0},
	"steam": {"db": -9.0, "near": 0.0, "far": 24.0},
	"reeds": {"db": -8.0, "near": 0.0, "far": 22.0},
	"leaves": {"db": -10.0, "near": 0.0, "far": 24.0},
	"kitchen": {"db": -6.0, "near": 1.0, "far": 17.0},
	"organ_asleep": {"db": -5.0, "near": 1.0, "far": 30.0},
	"bluebells": {"db": -6.0, "near": 0.0, "far": 26.0},
	"lapping": {"file": "res://assets/audio/ambience/lake_lapping.ogg", "db": -9.0, "near": 0.0, "far": 20.0},
	"creaks": {"db": -10.0, "near": 0.0, "far": 17.0},
	"wind": {"db": -14.0},
}
## Heard only in Tidesend. A town loads the loops its spots name, and the wind.
const TIDESEND: Array[String] = ["lapping", "creaks"]
## Wickwater's squares by what is heard there.
const TOWN := {
	"fountain": ["Market Square"],
	"steam": ["Bathhouse Forecourt", "Bathhouse Balcony", "Laundry Bridge", "Foot Bath Garden", "Steamy Canal", "Steam Path"],
	"reeds": ["Reed Shallows", "Hide-and-Seek Reeds", "Tadpole Pool", "Far Boardwalk", "Belly Shallows", "Approach Boardwalk"],
	"leaves": ["Old Willow", "Nutkeep Tree", "Nutkeep Top", "Squirrel Nest", "Treaty Garden", "Picnic Bank", "Pipe Hill"],
	"trickle": ["Foot Bath Garden", "Pond Rim Walk", "Humpback Bridge"],
	"kitchen": ["Festival Kitchen"],
}
const GLADE := "Picnic Bank"    ## where the light in the bluebells waits (THE-278)
const GLADE_R := 5.0
const SPOT_SIZE := 0.45         ## of a square's radius: inside this its loop is at full
const FOUNTAIN_R := 2.5
const OFF_DB := -50.0
const EASE_S := 1.4
const TALK_DB := -7.0
const REST_DB := 6.0            ## while the music rests
const STAGED_DB := -24.0        ## a game on a stage has its own sounds
const CALLS := 3                ## how many single calls can overlap
const EVENING: Array[String] = ["dusk", "bluehour", "night"]
const NO_BIRDS: Array[String] = ["dusk", "bluehour", "night", "murk"]
const BIRDS: Array[String] = ["bird_1", "bird_2", "bird_3", "bird_4", "bird_5"]
const CROAKS: Array[String] = ["croak_1", "croak_2", "croak_3"]
const BIRD_EVERY := Vector2(3.5, 11.0)    ## seconds between birds out in the green
const BIRD_IN_TOWN := 2.2                 ## times longer between them in a square

## What the place answers.
var pip_at: Callable            ## () -> Vector3
var light: Callable             ## () -> String: the hour, as DistrictLook names it
var duck: Callable              ## () -> float: dB to sink by just now
var green: Callable             ## (Vector2) -> bool: out among the grass, not in a square
var windy: Callable             ## (Vector3) -> float: 0 sheltered to 1
var frogs := true               ## single croaks from the water
var spots: Array[Dictionary] = []   ## {"kind", "at": Vector2, "r"}, and maybe "when": Callable () -> bool

var only: Array[String] = []    ## the loops it has; empty for all but Tidesend's own
var levels := {}                ## loop -> 0..1, what each is heading for (the probe reads it)
var calls := 0                  ## single calls so far, for the probe
var _players := {}
var _from := {}                 ## loop -> where its nearest spot is
var _calls: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()
var _look := 0.0
var _bird_in := 4.0
var _frog_in := 6.0
var _owl_in := 25.0


## `more`: the town's own spots, as `spots` takes them.
static func in_town(town: Node3D, more: Array[Dictionary] = []) -> PlaceSounds:
	var p := PlaceSounds.new()
	p.name = "PlaceSounds"
	p.pip_at = func() -> Vector3: return town._pip.position
	p.light = town.light_now
	p.duck = func() -> float:
		if town.place_game != null and town.place_game.staged:
			return STAGED_DB
		return TALK_DB if town._story.busy or town.murk_fight.fighting else 0.0
	p.green = func(at: Vector2) -> bool: return town._ground_kind(at) == "grass"
	# the Committee Hall's hill, and the open meadow
	p.windy = func(at: Vector3) -> float: return clampf(at.y / 12.0, 0.0, 1.0) * 0.7 + (0.35 if p.green.call(Vector2(at.x, at.z)) else 0.1)
	for sq: Dictionary in town.squares.values():
		for kind: String in TOWN:
			if TOWN[kind].has(String(sq["name"])):
				p.spots.append({"kind": kind, "at": sq["c"], "r": FOUNTAIN_R if kind == "fountain" else float(sq["r"]) * SPOT_SIZE})
		if String(sq["name"]) == GLADE:
			p.spots.append({"kind": "bluebells", "at": sq["c"], "r": GLADE_R, "when": light_in_the_bluebells})
	for pond: Dictionary in town._terrain.ponds:
		if not pond.get("lake", false):   # the lake has its own lapping (CrowdAmbience)
			p.spots.append({"kind": "trickle", "at": pond["c"], "r": float(pond["r"])})
	p.spots.append_array(more)
	town.add_child(p)
	p._answer(town.get("wildlife"))
	return p


## The bluebells have a sound only while there is a light in them: from when it settles there until she has spoken and gone.
static func light_in_the_bluebells() -> bool:
	return GameState.get_flag("bluebell_wisp_3_found") and not GameState.get_flag("bluebell_woman_seen")


## The Prologue: reeds and still water by the pools, wind down the valley. Its frogs have a pool of their own (FrogChorus).
static func in_prologue(world: Node, wildlife: SmallWildlife) -> PlaceSounds:
	var p := PlaceSounds.new()
	p.name = "PlaceSounds"
	p.pip_at = wildlife.pip_at
	p.light = wildlife.light
	p.duck = func() -> float: return TALK_DB if DialogueBox.is_open(world.get_tree()) else 0.0
	p.green = func(_at: Vector2) -> bool: return true
	p.windy = func(_at: Vector3) -> float: return 0.6
	p.frogs = false
	for water: Vector3 in wildlife.waters:
		for kind: String in ["reeds", "trickle"]:
			p.spots.append({"kind": kind, "at": Vector2(water.x, water.y), "r": water.z})
	world.add_child(p)
	p._answer(wildlife)
	return p


## A Tidesend district (tidesend_town.gd): still water that laps, reeds, creeks and floating wood, and frogs about their morning.
static func in_tidesend(town: Node3D, where: Array[Dictionary]) -> PlaceSounds:
	var p := PlaceSounds.new()
	p.name = "PlaceSounds"
	p.light = func() -> String: return "morning"
	p.duck = func() -> float: return TALK_DB if DialogueBox.is_open(town.get_tree()) else 0.0
	p.pip_at = func() -> Vector3: return Vector3.ZERO
	p.green = func(_at: Vector2) -> bool: return true
	p.windy = func(_at: Vector3) -> float: return 0.25
	p.spots = where
	p.only = ["lapping", "creaks", "reeds", "trickle", "wind"]
	town.add_child(p)
	return p


## Birds that take off are heard going, and a fish that jumps goes in with a plop.
func _answer(wildlife: SmallWildlife) -> void:
	if wildlife == null:
		return
	wildlife.took_off.connect(func(at: Vector3) -> void: call_out("flutter", at, -5.0))
	wildlife.jumped.connect(func(at: Vector3) -> void: call_out("res://assets/audio/skim/plop.ogg", at, -17.0, 1.3))


func _ready() -> void:
	for kind: String in LOOPS:
		levels[kind] = 0.0
		if TIDESEND.has(kind) if only.is_empty() else not only.has(kind):
			continue
		var stream := load(LOOPS[kind].get("file", DIR + kind + ".ogg")) as AudioStreamOggVorbis
		stream.loop = true
		var p := _player(kind)
		p.stream = stream
		p.volume_db = OFF_DB
		_players[kind] = p
	for i in CALLS:
		_calls.append(_player("Call%d" % i))


## Heard from its side of the picture; how loud is worked out here, by Pip's distance and not the camera's.
func _player(called: String) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = called
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	p.panning_strength = 0.7
	p.bus = GameSettings.bus(GameSettings.BEDS)
	add_child(p)
	return p


## A room Pip walks into switches the town off: hold every sound where it is until he is out again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_ENABLED:
		for p: AudioStreamPlayer3D in _players.values() + _calls:
			p.stream_paused = what == NOTIFICATION_DISABLED


func _process(delta: float) -> void:
	var pip: Vector3 = pip_at.call()
	var by := Vector2(pip.x, pip.z)
	var hour: String = light.call()
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		measure(pip, hour)
	var trim: float = duck.call()
	if Music.current() != null and Music.current().resting:
		trim += REST_DB
	for kind: String in _players:
		_follow(kind, pip, trim, delta)
	if trim > STAGED_DB / 2.0:
		_call_now_and_then(delta, pip, hour, green.call(by), trim)


## How loud each loop should be with Pip at `pip`, and where it comes from.
func measure(pip: Vector3, hour: String) -> void:
	for kind: String in LOOPS:
		levels[kind] = 0.0
	levels["wind"] = windy.call(pip)
	if hour == "murk":
		levels["wind"] = 0.6   # nothing else dares
		return
	var by := Vector2(pip.x, pip.z)
	for spot: Dictionary in spots:
		var kind: String = spot["kind"]
		var how: Dictionary = LOOPS[kind]
		var at: Vector2 = spot["at"]
		var level := clampf(inverse_lerp(how["far"], how["near"], by.distance_to(at) - float(spot["r"])), 0.0, 1.0)
		if level > levels[kind] and (not spot.has("when") or spot["when"].call()):
			levels[kind] = level
			_from[kind] = Vector3(at.x, pip.y, at.y)


func _follow(kind: String, pip: Vector3, trim: float, delta: float) -> void:
	var p: AudioStreamPlayer3D = _players[kind]
	var level: float = levels[kind]
	var want := OFF_DB if level < 0.02 else lerpf(OFF_DB, float(LOOPS[kind]["db"]) + trim, pow(level, 0.45))
	p.volume_db = lerpf(p.volume_db, want, clampf(delta / EASE_S, 0.0, 1.0))
	if p.volume_db < OFF_DB + 2.0:
		if p.playing:
			p.stop()
		return
	var from: Vector3 = _from.get(kind, pip)
	if not p.playing:
		p.position = from
		p.play(_rng.randf() * p.stream.get_length() * 0.95)
	p.position = p.position.lerp(from, clampf(delta * 2.0, 0.0, 1.0))   # from one pond to the next without a jump


func _call_now_and_then(delta: float, pip: Vector3, hour: String, outdoors: bool, trim: float) -> void:
	_bird_in -= delta
	if _bird_in <= 0.0:
		_bird_in = _rng.randf_range(BIRD_EVERY.x, BIRD_EVERY.y) * (1.0 if outdoors else BIRD_IN_TOWN)
		if not hour in NO_BIRDS:
			var pigeon := not outdoors and _rng.randf() < 0.45
			call_out("pigeon" if pigeon else BIRDS[_rng.randi() % BIRDS.size()], _round(pip, 9.0, 26.0) + Vector3.UP * 5.0,
					_rng.randf_range(-27.0, -18.0) + trim, _rng.randf_range(0.93, 1.08))
	_frog_in -= delta
	if _frog_in <= 0.0:
		var late := hour in EVENING
		_frog_in = _rng.randf_range(2.5, 8.0) if late else _rng.randf_range(9.0, 24.0)
		var wet := maxf(levels["reeds"], levels["trickle"])
		if frogs and wet > 0.2 and hour != "murk":
			var from: Vector3 = _from["reeds" if levels["reeds"] > levels["trickle"] else "trickle"]
			call_out(CROAKS[_rng.randi() % CROAKS.size()], from, lerpf(-20.0, -11.0, wet) + trim, _rng.randf_range(0.9, 1.12))
	_owl_in -= delta
	if _owl_in <= 0.0:
		_owl_in = _rng.randf_range(30.0, 70.0)
		if hour in EVENING:
			call_out("owl", _round(pip, 20.0, 40.0), _rng.randf_range(-25.0, -19.0) + trim, _rng.randf_range(0.95, 1.05))


func _round(pip: Vector3, near: float, far: float) -> Vector3:
	var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(near, far)
	return pip + Vector3(off.x, 0.0, off.y)


## One sound from `at`: a file of DIR by name, or a path. Dropped if all the players are busy: it is only a bird.
func call_out(what: String, at: Vector3, db: float, pitch := 1.0) -> void:
	for p in _calls:
		if not p.playing:
			p.stream = load(what if what.begins_with("res://") else DIR + what + ".ogg")
			p.position = at
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			calls += 1
			return
