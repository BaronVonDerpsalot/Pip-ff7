class_name RoadFoes
extends Node3D
## The foes on a road (THE-276, docs/recipes/road-fights.md): Pip sees them, and can sneak past, run from them or walk into
## them. Touching one opens the battle on top of the town (RoadFight). The road's own script adds this as its child:
##   add_child(RoadFoes.new(self, [{"at": Vector2(x, y), "radius": 14.0}, ...]))
## Clearings are in the road's own metres, from the end Pip first comes by; each holds the group at its place in GROUPS,
## and no foe leaves its circle. One with a "bed" sleeps there, not in the middle, and goes back to it. From the town it needs `pip` (a TownWalker), `ground.stand()`, `built`, `asleep`, `held`
## and `at_ease()`, which every grey_town district has. Stepping onto the road fills Pip up, brings beaten foes back and
## saves at the gate; while he is on it there are no autosaves, so losing costs the crossing.

## One entry a clearing. `lone`: it wanders the middle and notices anyone crossing, so the first fight can't be missed.
const GROUPS: Array[Dictionary] = [
	{"group": "road_lone_blob", "lone": true, "dozes": false},
	{"group": "road_blob_and_pups", "lone": false, "dozes": true},
	{"group": "road_frog_and_bloblings", "lone": false, "dozes": false},
	{"group": "road_hollow", "lone": false, "dozes": true},   # off the road, asleep beside something worth having
]
const PIP_TALL := 1.15       ## metres (TownWalker.TALL): foe sizes are in Pip-heights
const WANDER := 1.1          ## metres a second
const CHASE := 4.6           ## between Pip's walk (3.45) and his run (6.9): he can run from them, not stroll
const FLEE := 5.0
const CREEPING := 4.5        ## Pip moving slower than this is creeping
const SEES := 8.0            ## a wandering foe, ahead of it, when he runs
const HEARS := 6.5           ## a dozing one, when he runs
const NEAR := 2.6            ## anything, however he comes
const ALERT := 0.45          ## the "!" before it gives chase
const TOUCH := 1.0           ## metres from a foe's middle that starts the fight
const FART_COUNTS := 1.2     ## seconds a fart stays good for a first strike
const AFTER_RUN := 4.0       ## seconds a foe he got away from stands dazed
const TOO_STRONG := 4        ## levels over a foe's par at which it runs from him

enum State { IDLE, ALERT, CHASE, DAZED, GONE }

var town: Node3D
var clearings: Array = []
var foes: Array[Dictionary] = []
var _on := false             ## Pip is on the road
var _kept_autosave := true
var _was := Vector3.INF
var _pace := 0.0
var _farted := 99.0
var _fart_sound: AudioStreamPlayer
var _fighting := false


func _init(at_town: Node3D = null, spots: Array = []) -> void:
	town = at_town
	clearings = spots
	name = "RoadFoes"


func _ready() -> void:
	for i in mini(clearings.size(), GROUPS.size()):
		foes.append(_make(i))
	_fart_sound = AudioStreamPlayer.new()
	add_child(_fart_sound)


func _exit_tree() -> void:
	_leave()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED:
		_leave()


# --- The road as a journey ----------------------------------------------------------------------------------------------

## Pip has stepped onto the road: full again, everyone back, and a save at the gate.
func _arrive() -> void:
	_on = true
	_was = Vector3.INF
	for flag in ["battle_hp", "battle_fp", "battle_light"]:
		GameState.flags.erase(flag)
	GameState.set_flag(Combat.FIREFLY_FLAG, true)   # she is with him from Wickwater on
	var walker: Node3D = town.get("pip")
	var at := Vector2(walker.position.x, walker.position.z)
	for f in foes:
		_reset(f)
		# A save made beside one would open its fight the moment it loaded, every time: it starts dazed instead.
		if (f["at"] as Vector2).distance_to(at) < HEARS:
			f["state"] = State.DAZED
	_kept_autosave = SaveGame.autosave_enabled
	if RendererRelaunch.players_run() and _kept_autosave:
		await SaveGame.autosave(get_tree().current_scene)
	if _on:
		SaveGame.autosave_enabled = false


func _leave() -> void:
	if _on:
		_on = false
		SaveGame.autosave_enabled = _kept_autosave


# --- The foes -----------------------------------------------------------------------------------------------------------

func _make(i: int) -> Dictionary:
	var spec: Dictionary = GROUPS[i]
	var spot: Dictionary = clearings[i]
	var ids: Array = BattleData.group(spec["group"])["foes"]
	var body := Node3D.new()
	add_child(body)
	var shape := Node3D.new()   # squashed and stretched; the words over it are not
	body.add_child(shape)
	var tallest := 0.0
	var par := 1
	var kits: Array[KitCreature] = []
	var wides: Array[float] = []
	var models: Array[Node3D] = []
	for id: String in ids:
		var data := BattleData.foe(id)
		var tall := float(data["size"]["height"]) * PIP_TALL
		tallest = maxf(tallest, tall)
		par = maxi(par, int((data.get("generated", {}) as Dictionary).get("par", 1)))
		var stood := Node3D.new()
		shape.add_child(stood)
		var look: Dictionary = data["look"]
		if look.has("kit"):
			var kit := KitCreature.new()
			kit.creature = look["kit"]
			kit.height = float(data["size"]["height"])
			kit.swirl_eyes = bool(look.get("swirl", false))
			kit.action = "sleep" if spec["dozes"] else "idle"
			kit.walking = true
			kit.scale = Vector3.ONE * PIP_TALL
			stood.add_child(kit)
			kits.append(kit)
			wides.append(tall * 0.35)
		else:
			var model := (load(look["model"]) as PackedScene).instantiate() as Node3D
			stood.add_child(model)
			var box := _bounds(model)
			var by := tall / maxf(box.size.y, 0.001)
			model.scale = Vector3.ONE * by
			model.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * by
			wides.append(maxf(box.size.x, box.size.z) * by * 0.5)
		models.append(stood)
	# The first of the group in the middle, the others at its elbows and a little in front.
	var reach := 0.0
	for k in range(1, models.size()):
		var out := wides[0] + wides[k] + 0.15
		models[k].position = Vector3(out if k == 1 else -out, 0.0, out * 0.45)
		reach = maxf(reach, out)
	var words := Label3D.new()
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.font_size = 96
	words.pixel_size = 0.006
	words.outline_size = 24
	body.add_child(words)
	return {"i": i, "group": spec["group"], "lone": spec["lone"], "dozes": spec["dozes"], "par": par,
			"home": spot["at"] as Vector2, "bed": spot.get("bed", spot["at"]) as Vector2, "radius": float(spot["radius"]), "body": body, "shape": shape, "words": words,
			"kits": kits, "tall": tallest, "wide": reach * 0.7, "state": State.IDLE, "t": 0.0, "at": spot.get("bed", spot["at"]) as Vector2,
			"to": spot["at"] as Vector2, "facing": Vector2.DOWN}


## The model's box in its own space, before it is in the tree.
static func _bounds(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b := mi.get_aabb()
		if not mi.skin:
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != null and n != model:
				if n is Node3D:
					t = (n as Node3D).transform * t
				n = n.get_parent()
			b = t * b
		box = b if first else box.merge(b)
		first = false
	return box


func _reset(f: Dictionary) -> void:
	f["state"] = State.IDLE
	f["t"] = 0.0
	f["at"] = f["bed"]
	f["to"] = f["home"]
	(f["body"] as Node3D).visible = true


func _physics_process(delta: float) -> void:
	# A district being built next door is built and awake for a moment, but only Pip's own has the camera.
	if town == null or not bool(town.get("built")) or bool(town.get("asleep")) or not (town.get("cam") as Camera3D).current:
		return
	if not _on:
		_arrive()
	var walker: Node3D = town.get("pip")
	var at := Vector2(walker.position.x, walker.position.z)
	_pace = 0.0 if _was == Vector3.INF else Vector2(walker.position.x - _was.x, walker.position.z - _was.z).length() / delta
	_was = walker.position
	var free := not _fighting and not bool(town.get("held")) and bool(town.call("at_ease")) and not ScreenChanger.busy
	_farted += delta
	if free and Input.is_action_just_pressed("fart"):
		_farted = 0.0
		_fart(walker)
	for f in foes:
		if f["state"] != State.GONE:
			_tick(f, at, delta, free)
			_show(f, delta)


func _tick(f: Dictionary, pip: Vector2, delta: float, free: bool) -> void:
	f["t"] += delta
	var here: Vector2 = f["at"]
	var to_pip := pip - here
	var far := to_pip.length()
	var strong: bool = Combat.level() >= int(f["par"]) + TOO_STRONG
	if not free:
		return
	match f["state"]:
		State.IDLE:
			var dozing: bool = f["dozes"]
			if not dozing:
				if here.distance_to(f["to"]) < 0.2 or f["t"] > 4.0:
					var r: float = f["radius"] * (0.25 if f["lone"] else 0.5)
					f["to"] = (f["home"] as Vector2) + Vector2.from_angle(randf() * TAU) * randf() * r
					f["t"] = 0.0
				_go(f, f["to"], WANDER, delta)
			elif not in_bed(f):
				_go(f, f["bed"], WANDER, delta)
			var reach := NEAR
			if _pace > CREEPING:
				if dozing:
					reach = HEARS
				elif (f["facing"] as Vector2).dot(to_pip.normalized()) > 0.2:
					reach = SEES
				else:
					reach = SEES * 0.5
			if f["lone"] and pip.distance_to(f["home"]) < float(f["radius"]):
				reach = maxf(reach, float(f["radius"]) * 2.0)
			if far < reach:
				f["state"] = State.ALERT
				f["t"] = 0.0
		State.ALERT:
			f["facing"] = to_pip.normalized()
			if f["t"] >= ALERT:
				f["state"] = State.CHASE
		State.CHASE:
			if strong:
				_go(f, here - to_pip.normalized() * 4.0, FLEE, delta)
			else:
				_go(f, pip, CHASE, delta)
			# given up once he is out of its clearing and away
			if pip.distance_to(f["home"]) > float(f["radius"]) + 3.0 and far > 5.0:
				f["state"] = State.IDLE
				f["to"] = f["home"]
				f["t"] = 0.0
		State.DAZED:
			if f["t"] >= AFTER_RUN:
				f["state"] = State.IDLE
				f["t"] = 0.0
			return
	if (f["at"] as Vector2).distance_to(pip) < TOUCH + float(f["wide"]):
		_touched(f, pip)


## Is it where it sleeps? The ones that doze walk back there after a chase.
func in_bed(f: Dictionary) -> bool:
	return (f["at"] as Vector2).distance_to(f["bed"]) < 0.3


## A step towards `to`, never out of its clearing.
func _go(f: Dictionary, to: Vector2, speed: float, delta: float) -> void:
	var here: Vector2 = f["at"]
	var next := here.move_toward(to, speed * delta)
	var home: Vector2 = f["home"]
	next = home + (next - home).limit_length(maxf(float(f["radius"]) - 0.8, 0.5))
	if next.distance_to(here) > 0.001:
		f["facing"] = (next - here).normalized()
	f["at"] = next


func _show(f: Dictionary, _delta: float) -> void:
	var body: Node3D = f["body"]
	var shape: Node3D = f["shape"]
	var words: Label3D = f["words"]
	var at: Vector2 = f["at"]
	var ground: Object = town.get("ground")
	body.position = Vector3(at.x, float(ground.call("stand", at)), at.y)
	shape.rotation.y = atan2((f["facing"] as Vector2).x, (f["facing"] as Vector2).y)
	var now := Time.get_ticks_msec() * 0.001 + float(f["i"]) * 2.1
	var state: State = f["state"]
	var asleep_now: bool = state == State.IDLE and f["dozes"] and in_bed(f)
	var squash := sin(now * (2.0 if asleep_now else 4.0)) * 0.05
	if asleep_now:
		squash -= 0.25
	elif state == State.CHASE:
		squash = absf(sin(now * 9.0)) * 0.18 - 0.06
	shape.scale = Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5)
	for kit: KitCreature in f["kits"]:   # these have clips of their own
		var clip := "sleep" if asleep_now else "run" if state == State.CHASE else "walk" if state == State.IDLE else "idle"
		if clip != String(f.get("clip", "sleep" if f["dozes"] else "idle")):
			kit.play_clip(clip)
			f["clip"] = clip
	words.position.y = float(f["tall"]) * (0.45 if asleep_now and not (f["kits"] as Array).is_empty() else 1.0) + 0.55   # those lie down to sleep
	words.text = "z z" if asleep_now else "!" if state in [State.ALERT, State.CHASE] else "?" if state == State.DAZED else ""
	words.modulate = Color(0.75, 0.85, 1.0) if asleep_now else Color(1.0, 0.85, 0.3)


# --- Meeting one ---------------------------------------------------------------------------------------------------------

## Who gets the first turn: Pip with a fart as they touch, the foe if it ran into his back.
func first_strike(f: Dictionary, pip: Vector2) -> String:
	if _farted <= FART_COUNTS:
		return "pip"
	var turn: float = ((town.get("pip") as Object).get("look") as Node3D).rotation.y
	var facing := Vector2(sin(turn), cos(turn))
	if f["state"] == State.CHASE and facing.dot(((f["at"] as Vector2) - pip).normalized()) < -0.35:
		return "foes"
	return ""


func _touched(f: Dictionary, pip: Vector2) -> void:
	_fighting = true
	var first := first_strike(f, pip)
	var place := {"ground": func(at: Vector2) -> float: return town.get("ground").call("stand", at),
			"at": BattleStage.middle_for(pip, f["home"], float(f["radius"])), "hide": [town.get("pip"), f["body"]]}
	if town.get("firefly") != null:   # the fight brings its own
		(place["hide"] as Array).append(town.get("firefly"))
	var result: String = await RoadFight.open(get_tree(), f["group"], first, place)
	_fighting = false
	_was = Vector3.INF
	_farted = 99.0
	after_fight(f, result)


## "won" and "freed" clear it off the road; after "ran" it stands dazed while he gets away. "lost" has already gone to
## the last save.
func after_fight(f: Dictionary, result: String) -> void:
	if result in ["won", "freed"]:
		f["state"] = State.GONE
		(f["body"] as Node3D).visible = false
	elif result == "ran":
		f["state"] = State.DAZED
		f["t"] = 0.0


## The road has no people to fart at, so it makes its own noise and puff.
func _fart(walker: Node3D) -> void:
	_fart_sound.stream = PipSounds.fart_stream()
	_fart_sound.play()
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.amount = 14
	puff.lifetime = 0.8
	puff.direction = Vector3.UP
	puff.spread = 70.0
	puff.gravity = Vector3(0, 0.4, 0)
	puff.initial_velocity_min = 0.4
	puff.initial_velocity_max = 1.2
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	ball.radial_segments = 8
	ball.rings = 4
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.72, 0.85, 0.42, 0.6)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material = paint
	puff.mesh = ball
	puff.position = walker.position + Vector3(0, 0.4, 0)
	add_child(puff)
	puff.finished.connect(puff.queue_free)
	puff.emitting = true
