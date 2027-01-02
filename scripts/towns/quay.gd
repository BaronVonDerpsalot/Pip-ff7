extends "res://scripts/towns/strand_road.gd"
## Bell Tower Quay, where Tidesend's tides are kept (docs/plans/quay-story.md, docs/recipes/quay.md): a bell tower he climbs on the outside, a bell that turns the
## tide, a basin that is two places, one at high water and one at low, and a house that is a bridge. Its shape is tools/town_map/maps/quay.json.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/quay.tscn -- --check       PASS or FAIL; =climb, tide, land or quest for a part of it
##   ... --fixed-fps 60 ... -- --shot=<dir>                                                      pictures (needs a display)

const TURN := 14.0           ## seconds from one tide to the next, left to itself
const TOWER := Vector2(160, 104)
const BRIDGE := Vector2(148.4, 148.2)   ## the middle of the bridge house's road, on Over the Arch
const BASIN := Rect2(202, 106, 66, 56)
const MUD_STRIDE := 0.86     ## the basin's mud is firm enough to run on
const LEAN := 0.11           ## radians the houses are out of true, until the lickers are off
## The houses that stand in the basin on their own long legs: [model, skin, where, turned (0 looks south), leans (x, z), floor's height over its feet, half its size].
const STILTS: Array[Array] = [
	["plumbs", "tar", Vector2(221, 141), -1.5, Vector2(0.3, 1.0), 4.95, Vector2(2.9, 2.2)], ["net_hut_high", "ox", Vector2(237.5, 143.5), -1.6, Vector2(-0.5, -0.9), 3.3, Vector2(1.7, 1.6)],
	["wheelhouse_high", "slate", Vector2(241.5, 124), -1.45, Vector2(0.7, -0.8), 2.95, Vector2(2.6, 2.0)], ["net_hut_high", "deep", Vector2(224.5, 121.5), 1.6, Vector2(-0.6, 0.9), 3.3, Vector2(1.7, 1.6)]]
const SAYS := {"low": "The sea slides out of the basin and leaves the floor of it behind.", "mid": "Middle tide.", "high": "The sea comes back in, up to everybody's knees."}

const TIPSY: Array[String] = ["stack", "twins", "wheelhouse", "net_hut", "net_hut_2", "net_hut_3"]

var _tipsy: Array[Node3D] = []       ## the houses in the streets that lean
var climb: QuayClimb
var bell: QuayBell
var stilts: Array[Dictionary] = []   ## {node, lean, at, up, model}: `up` 0 as crooked as it gets, 1 upright
var glow: MudGlow
var folk: QuayFolk
var quest: QuayQuest
var guide: TownGuide
var hour := ""               ## he has sat on the ledge until this time of day; "" goes by the town's
var at_leisure := false      ## sitting on the ledge
var _rest_pose: PipRestPose
var _swimming := false       ## in the sea for a moment, on his way out of it


func _map_id() -> String:
	return "quay"


func _called() -> String:
	return "Bell Tower Quay"


func _town() -> TownGround:
	var g := super()
	for h in g.houses:
		if h["name"] == "Bell tower":
			h["climb"] = true   # it is no box: QuayBell builds it
			h["block"] = "tower"
	return g


func _earth() -> Array[String]:
	return []


func _house_folder() -> String:
	return "res://assets/houses/quay/"


func _dressing_rules() -> Dictionary:
	var keep: Array[Vector3] = [Vector3(TOWER.x, TOWER.y, 9.0), Vector3(252.5, 176, 3.0)]
	for p: Vector2 in [QuayHelping.HOUSE, QuayHelping.SHIP, QuayHelping.ASHORE, QuayHelping.POLE, QuayHelping.NETS, QuayHelping.LANDS]:
		keep.append(Vector3(p.x, p.y, 2.6))
	return {"keep": keep, "swamp": false, "woods": 0.4}


func _scatter() -> Dictionary:
	return {"boulders": 5.0, "stones": 12.0, "bushes": 12.0, "scrub": 30.0, "flowers": 12.0, "driftwood": 6.0}


func _hill_stop() -> float:
	return INF


func _stand_houses() -> PlankHouses:
	var kit := PlankHouses.new(ground, _house_folder(), {"tide_mark": TIDE_MARK, "blocks": 0})
	_boards = PlankWays.new(ground, kit.rows)
	ground._add_house(QuayHelping.SHIP, 1.5, 3.4, QuayHelping.SHIP_TURN, 1.0, "")
	dressing = TownDressing.new(ground, kit, _dressing_rules())
	_strew(kit)
	if not bool((GameState.towns.get("quay", {}) as Dictionary).get("done", false)) or _auto:
		_tip(kit)
	return kit


## Every house that is only a house leans, each its own way, until the quest stands them up (`straighten`).
func _tip(kit: PlankHouses) -> void:
	for node in kit.get_children():
		if node.has_meta("model") and String(node.get_meta("model")) in TIPSY:
			var at := (node as Node3D).position
			var much := 0.085 + 0.055 * fposmod(at.x * 0.37 + at.z * 0.23, 1.0)
			node.set_meta("plumb", (node as Node3D).rotation)
			(node as Node3D).rotation += Vector3(0.4 * much * (1.0 if fposmod(at.z, 2.0) > 1.0 else -1.0), 0, much * (1.0 if fposmod(at.x * 0.7, 2.0) > 1.0 else -1.0))
			(node as Node3D).position.y -= much * 1.4   # so that the side that lifts stays in the ground
			node.set_meta("sunk", much * 1.4)
			_tipsy.append(node)


## All of them, in a wave from the point to the hill, with everybody's crockery.
func straighten(secs: float) -> void:
	for node in _tipsy:
		if secs <= 0.0:
			node.rotation = node.get_meta("plumb")
			node.position.y += float(node.get_meta("sunk"))
			continue
		var wait := clampf(node.position.distance_to(Vector3(268, 0, 204)) / 170.0, 0.0, 1.0) * secs * 0.65
		var t := create_tween()
		t.tween_interval(wait)
		t.tween_property(node, "rotation", node.get_meta("plumb") as Vector3, secs * 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(node, "position:y", node.position.y + float(node.get_meta("sunk")), secs * 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var tall := node.scale.y
		t.parallel().tween_method(func(k: float) -> void: node.scale.y = tall * (1.0 + 0.13 * sin(k * PI) - 0.05 * sin(k * TAU)), 0.0, 1.0, secs * 0.16)   # up on its toes
	if secs > 0.0:
		if _houses._windows != null:
			_houses._windows.visible = false   # they are all one mesh, laid where the walls were
		for i in 9:
			get_tree().create_timer(secs * i / 9.0).timeout.connect(func() -> void:
				if sounds != null:
					sounds.call_out("res://assets/audio/pokes/%s.ogg" % ["squeak", "rustle", "ting"][i % 3], cam.position + cam.basis * Vector3(i - 4, 0, -7), -7.0, [0.4, 0.8, 0.9][i % 3] + 0.05 * i))
		await get_tree().create_timer(secs * 1.06).timeout
	_tipsy.clear()
	if is_inside_tree():
		_houses._hang_rooms()


func _raise() -> void:
	tide_time = TURN
	await super()
	bell = QuayBell.new(self, Vector3(TOWER.x, ground.height(TOWER), TOWER.y))
	add_child(bell)
	await _breath()
	climb = QuayClimb.new(self)
	climb.tower(bell.at)
	add_child(climb)
	_build_bridge_house()
	await _breath()
	for s in STILTS:
		_stand_on_stilts(s)
	await _breath()
	glow = MudGlow.new(self, BASIN)
	add_child(glow)
	await _breath()
	_rest_pose = PipRester.give(pip.look.get_child(0) as Node3D).pose
	bell.rang.connect(_rang)
	if ResourceLoader.exists("res://lines/quay.txt") or FileAccess.file_exists("res://lines/quay.txt"):
		await _settle_in()
	if ground.tide == "mid":
		set_tide("high", true)


## Its people, and what they want of him.
func _settle_in() -> void:
	firefly.queue_free()   # his folk bring her
	firefly = null
	var people := QuayFolk.new(self)
	folk = people
	add_child(people)
	while not people.settled:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	quest = QuayQuest.new(self, people)
	people.quest = quest
	people.played.connect(func(_id: String) -> void: quest.keep())
	add_child(quest)
	await _breath()
	guide = TownGuide.new(self, people, quest)
	add_child(guide)


## The road goes in at one side of it and out at the other, under the clock.
func _build_bridge_house() -> void:
	var w := ground.way("w0")
	var line: PackedVector2Array = w["line"]
	var best := Vector2.ZERO
	var along := Vector2.RIGHT
	var off := INF
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(BRIDGE, line[i], line[i + 1])
		if q.distance_to(BRIDGE) < off:
			off = q.distance_to(BRIDGE)
			best = q
			along = (line[i + 1] - line[i]).normalized()
	_houses.raise("bridge_house", "ox", Vector3(best.x, ground.deck(w, best), best.y), atan2(along.x, along.y))


func _stand_on_stilts(s: Array) -> void:
	var at: Vector2 = s[2]
	var node := _houses.stand(s[0], s[1], Vector3(at.x, ground.height(at) - 0.1, at.y), s[3])
	_houses._age(node, s[0], s[1], at)
	var half: Vector2 = s[6]
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group("climb")
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	(box.shape as BoxShape3D).size = Vector3(half.x * 2.0, 4.0, half.y * 2.0)
	box.position = Vector3(0, float(s[5]) + 1.9, 0)
	body.add_child(box)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg := CollisionShape3D.new()
			leg.shape = CylinderShape3D.new()
			(leg.shape as CylinderShape3D).radius = 0.25
			(leg.shape as CylinderShape3D).height = float(s[5])
			leg.position = Vector3(x * half.x * 0.9, float(s[5]) * 0.5, z * half.y * 0.9)
			body.add_child(leg)
	node.add_child(body)
	stilts.append({"node": node, "lean": (s[4] as Vector2).normalized() * LEAN, "at": at, "up": 0.0, "model": s[0], "half": half, "floor": float(s[5]), "turn": float(s[3])})
	lean(stilts.size() - 1, 0.0)


## How upright one of them stands, 0 to 1. Its feet stay where they are.
func lean(i: int, up: float) -> void:
	var h := stilts[i]
	h["up"] = up
	var out: Vector2 = (h["lean"] as Vector2) * (1.0 - up)
	(h["node"] as Node3D).rotation = Vector3(out.x, float(h["turn"]), out.y)


## With a long creak, past it and back.
func creak_upright(i: int, secs := 1.6) -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void: lean(i, v), float(stilts[i]["up"]), 1.0, secs).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(_houses._hang_rooms)   # the glass goes with it
	if sounds != null:
		var at: Vector2 = stilts[i]["at"]
		sounds.call_out("res://assets/audio/pokes/squeak.ogg", Vector3(at.x, 4, at.y), 1.0, 0.45)


# --- The tide ---------------------------------------------------------------------------------------------------------------------------

## It goes by the bell and nothing else.
func _rang(_from_below: bool) -> void:
	if quest != null and quest.rang():
		return
	rush("high" if ground.tide == "low" else "low", 7.0)


## Brings the water to `to` in about `secs` seconds.
func rush(to: String, secs: float) -> void:
	set_tide(to)
	tide_time = 0.9 * secs / maxf(absf(_tide_level() - ground.level), 0.1)


## The bell has called it already, louder than the one the other districts hear.
func set_tide(to: String, at_once := false) -> void:
	ground.tide = tide_wanted(to)
	if at_once:
		ground.level = _tide_level()
		_after_tide()
	elif folk == null or not folk.talking:
		say(SAYS[ground.tide])


func _tide_level() -> float:
	return float(TownGround.LEVELS[ground.tide])


func tide_wanted(now: String) -> String:
	if quest != null and quest.tide() != "":
		return quest.tide()
	return "high" if now == "mid" else now


## Nobody has to wade here: what the sea leaves is packed hard, and it is a race.
func _in_the_mud(speed: float, delta: float) -> float:
	var at := Vector2(pip.position.x, pip.position.z)
	if BASIN.grow(6.0).has_point(at):
		return speed * (MUD_STRIDE if pip.under == _land and ground.soft(at) else 1.0)
	return super(speed, delta)


func _ashore() -> void:
	if bell != null and (bell.riding and film_on() or climb != null and climb.on >= 0):
		return
	if pip != null and pip.position.y > ground.stand(Vector2(pip.position.x, pip.position.z)) + 1.2:   # up the tower or the mast: the sea hasn't got him
		return
	super()


## Up the wrecked mast with the sea back in round its foot: there is nothing but water to walk off on to.
func _marooned() -> bool:
	return pip.position.y > ground.level + 1.2 and _by_the_mast() and not ground.firm(QuayQuest.MAST)


func _by_the_mast() -> bool:
	return Vector2(pip.position.x, pip.position.z).distance_to(QuayQuest.MAST) < 3.0


## He let go of the mast over the sea, or jumped: a splash, and he comes up on the nearest dry ground.
func _into_the_sea() -> void:
	_swimming = true
	pip.put(Vector3(pip.position.x, ground.level - 0.4, pip.position.z))
	await bell.splash()
	_swimming = false


func film_on() -> bool:
	return bell != null and not bell.film.is_empty()


# --- The people, and what Talk does -----------------------------------------------------------------------------------------------------

func _people() -> TownFolk:
	return folk


func _up() -> bool:
	return pip.position.y > bell.at.y + 3.0 and Vector2(pip.position.x, pip.position.z).distance_to(TOWER) < 9.0


func _near() -> String:
	if bell == null or climb.on >= 0:
		return "" if bell == null else "climb"
	if quest != null and quest.near(pip.position) != "":
		return "quest"
	var on := bell.near()
	if on != "":
		return on
	if _marooned():
		return "jump"
	if folk == null:
		return ""
	if not folk.near(pip.position, true).is_empty():
		return "folk"
	if not folk.words_near(pip.position).is_empty():
		return "words"
	if not folk.door_near(pip.position).is_empty():
		return "door"
	return "" if folk.near(pip.position).is_empty() else "stranger"


func _offer(near: String) -> String:
	if near == "quest":
		return quest.offer(quest.near(pip.position))
	return {"climb": "let go", "bell": "ring it with his head", "cord": "pull the bell rope", "ride": "ride the rope down", "ledge": "sit for a bit", "jump": "jump in", "folk": "talk", "stranger": "talk", "door": "knock", "words": "read"}.get(near, "")


func _use() -> void:
	match _near():
		"climb": climb.let_go()
		"bell":
			if quest != null:
				await quest.before_ring()
			bell.headbutt(quest != null and quest.wants_it_seen())
		"cord": bell.pull()
		"ride": bell.ride()
		"ledge": _sit()
		"jump": _into_the_sea()
		"quest": quest.use(quest.near(pip.position))
		"folk": folk.talk(folk.near(pip.position, true))
		"stranger": folk.talk(folk.near(pip.position))
		"words": folk.read_out(folk.words_near(pip.position))
		"door": folk.knock(folk.door_near(pip.position))


## On the ledge with his feet over nothing, until the evening has come in and the bats have gone out; and the next time, until morning.
func _sit() -> void:
	if at_leisure or (folk != null and folk.talking):
		return
	at_leisure = true
	if folk != null:
		folk.talking = true
		folk.hush()
	var stood := pip.position
	var seat := bell.at + QuayBell.SEAT
	pip.position = seat + Vector3.DOWN * 0.42
	pip.look.position = Vector3.ZERO
	pip.look.rotation = Vector3(0, PI * 0.5, 0)
	_rest_pose.seat = 0.42 / KartPip.SIZE
	_gait = "pip_idle"
	_anim.play("pip_idle")
	if folk != null:
		folk.cinematic = true
		folk.firefly_at = seat + Vector3(0.45, 0.55, 1.05)   # on his far side from the camera
	create_tween().tween_property(_rest_pose, "perch", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	var kick := create_tween().set_loops()
	kick.tween_property(_rest_pose, "swing", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	kick.tween_property(_rest_pose, "swing", -1.0, 0.7).set_trans(Tween.TRANS_SINE)
	var near_him := Transform3D(Basis.IDENTITY, seat + Vector3(-0.9, 1.5, -4.9)).looking_at(seat + Vector3(1.9, -0.7, 3.0), Vector3.UP)
	bell.film = [near_him, 50.0]
	await _pause(0.8)
	if quest != null:
		await quest.on_the_ledge()
	var dusk := TownDusk.of(self)
	var evening := dusk.look != "night"
	if evening:
		hour = "dusk"
		dusk.turn("dusk", 6.0)
		bell.bats.go()
		await _watch_the_bats(seat, near_him)
		hour = "night"
		dusk.turn("night", 7.0)
		await _pause(7.5)
	else:
		# back to the daytime the story has got to; it is only held where the town's own hour would be dusk or night
		hour = TidesendDays.stage() if TadDay.late() or TadDay.later_evening() else ""
		dusk.turn(TidesendDays.stage(), 6.0)
		await _pause(6.5)
	if not is_inside_tree():
		return
	kick.kill()
	var up := create_tween()
	up.tween_property(_rest_pose, "perch", 0.0, 0.35)
	await up.finished
	_rest_pose.swing = 0.0
	pip.put(stood)
	bell.film = []
	_yaw = PI * 0.75
	if folk != null:
		folk.firefly_at = Vector3.INF
		folk.cinematic = false
		folk.talking = false
	at_leisure = false
	_focus = Vector3.INF


## The camera leaves him, for as long as they take to go round: out to see the whole ribbon and the tower in it, and back beside him as they pass.
func _watch_the_bats(seat: Vector3, home_shot: Transform3D) -> void:
	var t := 0.0
	var out := Transform3D(Basis.IDENTITY, seat + Vector3(9, 4.5, -22)).looking_at(seat + Vector3(-1.5, -3.0, 2), Vector3.UP)
	while t < 21.0 and is_inside_tree():
		t += get_process_delta_time()
		var far := smoothstep(4.0, 9.0, t) * (1.0 - smoothstep(15.0, 20.0, t))
		bell.film = [home_shot.interpolate_with(out, far), 50.0]
		if Input.is_action_just_pressed("talk") and t > 1.5:
			break
		await get_tree().process_frame


func _pause(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func hour_here() -> String:
	return hour


## He has rested since he sat on the ledge.
func hour_passed() -> void:
	hour = ""


# --- Every frame ------------------------------------------------------------------------------------------------------------------------

func busy_here() -> bool:
	return at_leisure or _swimming or (bell != null and (bell.busy or bell.riding)) or (climb != null and climb.busy)


func at_ease() -> bool:
	return super() and not busy_here() and (climb == null or climb.on < 0) and (folk == null or (not folk.talking and not folk._farting and not quest.busy))


func step(dir: Vector2, delta: float) -> void:
	if climb != null and climb.tick(dir, delta):
		return
	super(folk.round_them(dir, pip.position) if folk != null else dir, delta)


func _physics_process(delta: float) -> void:
	if held or bell == null:
		super(delta)
		return
	if at_leisure or _swimming or bell.busy or bell.riding or (folk != null and (folk.talking or folk._farting)):
		if bell.riding and Input.is_action_just_pressed("talk"):
			bell.drop()
		elif not bell.riding and _gait != "pip_idle" and not (folk != null and folk.walking_him):
			_gait = "pip_idle"
			_anim.speed_scale = 1.0
			_anim.play("pip_idle")
		_tide_tick(delta)
		return
	super(delta)
	if _auto or held:
		return
	if climb.on < 0 and not climb.busy and not _swimming and pip.under == _land and _by_the_mast() and not ground.firm(Vector2(pip.position.x, pip.position.z)):
		_into_the_sea()
		return
	if Input.is_action_just_pressed("fart"):
		if climb.on >= 0:
			if climb.boost() and folk != null:
				folk.puff()
		elif folk != null:
			await folk.let_fart()
			if quest != null:
				quest.farted(pip.position)
	elif quest != null:
		quest.watch(pip.position)


func _process(delta: float) -> void:
	super(delta)
	if glow != null:
		var dusk := TownDusk.found(self)
		glow.night = move_toward(glow.night, {"morning": 0.0, "day": 0.0, "golden": 0.1, "dusk": 0.45, "night": 1.0}[dusk.look if dusk != null else "day"], delta * 0.2)
	if folk == null:
		return
	folk.tick(delta, cam, pip.position)
	if folk.talking:
		_hint.text = ""


func _follow(delta: float, now := false) -> void:
	super(delta, now)
	if bell == null or climb == null:
		return
	if not bell.film.is_empty() and (folk == null or folk.film.is_empty()):
		cam.transform = bell.film[0]
		cam.fov = bell.film[1]
	else:
		if folk == null:
			cam.fov = FOV
		cam.transform = climb.camera(cam.transform, delta)


func _hint_words() -> String:
	if bell == null or busy_here():
		return "Talk: let go" if bell != null and bell.riding and film_on() else ""
	var what := _offer(_near())
	if climb.on >= 0:
		return "Climb    ·    Talk: let go    ·    Fart: a boost"
	return TIDE_WORDS[ground.tide] + ("    ·    Talk: " + what if what != "" else "") + "    ·    Fart"


# --- Coming and going -------------------------------------------------------------------------------------------------------------------

func wake(from: Dictionary) -> void:
	super(from)
	if folk != null:
		folk.firefly.visible = true
		folk.firefly.jump_to(pip.look.global_position + Vector3(0.7, 1.6, 0.4))


func fall_asleep() -> void:
	hour = ""
	if quest != null:
		quest.keep()
	if folk != null:
		folk.firefly.visible = false
	super()


# --- Checking it ------------------------------------------------------------------------------------------------------------------------

func _check(only := "") -> void:
	var part := func(id: String) -> bool: return only == "" or only.split(",").has(id)
	await _settle()
	if part.call("land"):
		await _check_way_round()
	if part.call("climb"):
		await _check_climb()
	if part.call("tide"):
		await _check_bell()
	if part.call("quest") and quest != null:
		folk.quick = true
		folk.hurry()
		await quest.check(_ok)
	if part.call("helping") and quest != null:
		folk.quick = true
		folk.hurry()
		await quest.helping.check(_ok)
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _check_way_round() -> void:
	for id: String in ["w0", "w2", "w1", "w3"]:
		var line: PackedVector2Array = ground.way(id)["line"]
		put_pip(line[1])
		var t := _run_along(line.slice(1, -1))
		_ok(t > 0.0, "he runs %s in %.0f s" % [ground.way(id)["name"], t])
	for t: String in ["high", "low"]:
		ground.tide = t
		ground.level = _tide_level()
		_after_tide()
		await get_tree().physics_frame
		var line: PackedVector2Array = ground.way("w7")["line"]
		_ok(ground.can_walk(line[line.size() / 2]) == (t == "low"), "%s: the basin's floor is %s" % [t, "dry" if t == "low" else "under water"])
	var row: PackedVector2Array = ground.way("w7")["line"]
	put_pip(row[1])
	_ok(_run_along(row.slice(1, -1)) > 0.0, "low: he runs along Piling Row")
	for h in stilts:
		put_pip((h["at"] as Vector2) + Vector2(0, 5))
		_ok(ground.can_walk(Vector2(pip.position.x, pip.position.z)) or ground.soft(Vector2(pip.position.x, pip.position.z)), "low: he can stand by the %s" % h["model"])


## Up all four pitches as a player would, by pushing at the wall, and the way round each ledge between them.
func _check_climb() -> void:
	var go := func(to: Vector3, secs: float) -> void:
		for i in int(secs * 60.0):
			var way := Vector2(to.x - pip.position.x, to.z - pip.position.z)
			if way.length() < 0.15:
				return
			step(way.normalized() * minf(1.0, way.length() * 3.0), 1.0 / 60.0)
			await get_tree().physics_frame
	var at := bell.at
	var legs := [[Vector3(0.0, 0, 5.5)], [Vector3(3.6, 0, 3.6), Vector3(3.6, 0, 0.0)], [Vector3(3.6, 0, -3.7), Vector3(-1.5, 0, -3.7)], [Vector3(-3.7, 0, -3.7), Vector3(-3.7, 0, 0.8)]]
	legs[2] = [Vector3(2.1, 0, -3.7), Vector3(-1.5, 0, -3.7)]
	put_pip(Vector2(at.x, at.z + 6.5))
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	for n in 4:
		for p: Vector3 in legs[n]:
			await go.call(at + p, 4.0)
		var into := -(climb.faces[n]["out"] as Vector3)
		var i := 0
		while i < 900 and not (pip.position.y > at.y + 5.0 * (n + 1) - 0.1 and climb.on < 0 and not climb.busy):
			if climb.on >= 0 and climb.lickers.any(func(l: Dictionary) -> bool: return not l["gone"] and (l["node"] as Node3D).position.distance_to(pip.position) < 1.5):
				climb.boost()   # as Firefly says: let one go as you get to it
			step(Vector2(into.x, into.z), 1.0 / 60.0)
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			i += 1
		_ok(i < 900, "up %s: %.1f s, to %s" % [climb.faces[n]["name"], i / 60.0, (pip.position - at).snapped(Vector3.ONE * 0.1)])
	await go.call(at + Vector3(-1.6, 0, 0.8), 3.0)
	_ok(bell.near() == "bell", "and there's the bell: '%s' at %s" % [bell.near(), (pip.position - at).snapped(Vector3.ONE * 0.1)])


func _check_bell() -> void:
	set_tide("high", true)
	pip.put(bell.at + Vector3(-1.9, QuayBell.TOP + 0.05, 0.8))
	_ashore()
	set_tide("low", true)
	set_tide("high", true)
	_ok(pip.position.y > bell.at.y + QuayBell.TOP - 0.5, "the sea can't fetch him down off the tower: %s" % (pip.position - bell.at).snapped(Vector3.ONE * 0.1))
	pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	await bell.headbutt()
	for i in 60 * 12:
		_tide_tick(1.0 / 60.0)
		if i % 4 == 0:
			await get_tree().physics_frame
	_ok(is_equal_approx(ground.level, TownGround.LEVELS["low"]), "the bell empties the basin: %.2f" % ground.level)
	await bell.ride()
	_ok(pip.under != null and Vector2(pip.position.x, pip.position.z).distance_to(Vector2(252.5, 176)) < 4.0, "the rope puts him down in Basin Row: %s" % pip.position)


func _shots(dir: String) -> void:
	await _pictures(dir, [["1_in_from_the_divide", Vector2(30, 137), Vector2(1, -0.2), "high"], ["2_the_tower", Vector2(140, 122), Vector2(1, -0.9), "high"], ["3_bridge_house", Vector2(130, 167), Vector2(0.7, -0.7), "high"],
			["4_under_the_arch", Vector2(180, 156), Vector2(-0.7, -0.7), "high"], ["5_basin_high", Vector2(262, 172), Vector2(-1, -0.9), "high"], ["6_basin_low", Vector2(262, 172), Vector2(-1, -0.9), "low"],
			["7_on_the_mud", Vector2(230, 152), Vector2(0.1, -1), "low"], ["8_the_blunt_end", Vector2(272, 140), Vector2(1, -0.5), "high"], ["9_boneyard", Vector2(272, 190), Vector2(0.3, 1), "low"], ["10_lamp_house", Vector2(204, 178), Vector2(-1, 0.6), "high"]], Vector3(170, 150, 290), Vector3(170, 0, 120))
