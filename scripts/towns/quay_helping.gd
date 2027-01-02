class_name QuayHelping
extends Node3D
## People in trouble on Bell Tower Quay (THE-494, docs/recipes/in-trouble.md): Mr Hobday, who is holding up a house and can't scratch his nose; Captain Pugh, going
## down with his ship in the middle of the road; and a small bat called Pip, up a pole on her first day. What is kept is QuayQuest's (`sneezed`, `mat`,
## `housed`, `bat_down`).

const HOBDAY := {"creature": "badger_gent_bright", "height": 1.15}
const PUGH := {"creature": "newt_bright", "height": 1.05, "outfit": "captain"}
const BAT := {"creature": "bat_bright", "height": 0.75}
const HOUSE := Vector2(33.3, 125.05)     ## Mr Hobday's feet, his hands on the south wall of the house on Net Hill
const SHIP := Vector2(172, 148)
const SHIP_TURN := 0.9
const MAT_AT := Vector2(173.5, 150.3)
const ASHORE := Vector2(174.9, 151.3)    ## where the captain stands, once he comes and goes
const POLE := Vector2(263, 107)
const POLE_TALL := 6.0
const HANGS := Vector3(1.8, POLE_TALL + 1.95, -0.55)   ## the bat's feet, from the foot of the pole
const NETS := Vector2(266.3, 108.8)      ## what Pip jumps into
const LANDS := Vector2(267.0, 111.8)
const PAYS := {"hobday": 15, "pugh": 25}
const WOODEN := Color("96704b")
const ROPE := Color("cdb483")
const RED := Color("c8553d")
const PALE := Color("f6ead0")

var quest: QuayQuest
var town: Node3D
var folk: QuayFolk
var ground: TownGround
var _mat: Node3D
var _hands: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _flap := 0.0                         ## how far her wings are out
var _t := 0.0
var _sneezing := false


func _init(for_quest: QuayQuest) -> void:
	quest = for_quest
	town = quest.town
	folk = quest.folk
	ground = quest.ground
	name = "QuayHelping"


func _ready() -> void:
	_lean_on_it()
	_build_ship()
	_build_pole()
	_give_wings()
	folk.trouble.add("hobday", "qy_hobday_shouts", func() -> bool: return _heard("qy_hobday") or _heard("qy_hobday_straight"), func() -> bool: return quest.sneezed, "", false)
	folk.trouble.add("pugh", "qy_pugh_shouts", _heard.bind("qy_pugh"), func() -> bool: return quest.housed, "quay_doormat")
	folk.trouble.add("little_bat", "qy_bat_shouts", _heard.bind("qy_bat_below"), func() -> bool: return quest.bat_down, "quay_bat", false)


func _heard(id: String) -> bool:
	return folk.heard.has(id)


## Everything as the story has it.
func show_all() -> void:
	_mat.visible = quest.housed
	_put(folk.who("pugh"), folk._on(ASHORE) if quest.housed else _aboard(), SHIP_TURN if not quest.housed else TownFolk._towards(ASHORE, Vector2(180, 156)))
	var bat := folk.who("little_bat")
	if quest.bat_down:
		_put(bat, folk._on(LANDS), TownFolk._towards(LANDS, LANDS + Vector2(1, 4)))
		(bat["body"] as Node3D).rotation.z = 0.0
		bat.erase("over")
		bat.erase("reach")
	else:
		_put(bat, _foot() + HANGS, 0.0)
		(bat["body"] as Node3D).rotation.z = PI
		bat["over"] = 20.0
		bat["reach"] = 2.0


func _put(n: Dictionary, at: Vector3, turn: float) -> void:
	(n["body"] as Node3D).position = at
	(n["body"] as Node3D).rotation.y = turn
	n["pos"] = at
	n["turn"] = turn
	(n["stops"] as Array)[0]["at"] = at
	n["path"] = PackedVector3Array([at])


func _foot() -> Vector3:
	return Vector3(POLE.x, ground.height(POLE), POLE.y)


func _aboard() -> Vector3:
	return folk._on(SHIP) + Vector3(0, 0.22, 0)


func _process(delta: float) -> void:
	_t += delta
	if not _sneezing:   # he leans, whoever he is talking to
		(folk.who("hobday")["body"] as Node3D).rotation = Vector3(0.14, PI, 0)
	var bat := folk.who("little_bat")
	var body: Node3D = bat["body"]
	for i in _wings.size():
		var s := 1.0 if i == 0 else -1.0
		var out := Vector3(s * 0.6, 0.42 + 0.3 * sin(_t * 17.0), 0.0) if _flap > 0.5 else Vector3(s * 0.26, 0.26, 0.10) if not quest.bat_down else Vector3(s * 0.34, 0.12, 0.05)
		_wings[i].position = _wings[i].position.lerp(out * float(body.get("height")), minf(1.0, delta * 20.0))
	if not quest.bat_down and not quest.busy:   # she sways
		body.rotation.x = 0.05 * sin(_t * 1.1)


# --- For QuayQuest ------------------------------------------------------------------------------------------------------------------------

func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _heard("qy_pugh") and not quest.housed:
		var who: String = "pugh" if quest.mat else "keel"
		out.append({"at": (folk.who(who)["body"] as Node3D).position, "id": who, "quest": "quay_doormat", "kind": "talk"})
	if _heard("qy_bat_below") and not quest.bat_down:
		out.append({"at": _foot() + Vector3(0, 0, 0.6), "id": "pole", "quest": "quay_bat", "kind": "step", "lift": 2.4})
	return out


func _up_there() -> bool:
	return (town.get("pip") as Node3D).position.y > _foot().y + POLE_TALL - 1.0


## True if it has said something.
func talk(id: String) -> bool:
	match id:
		"hobday":
			if quest.sneezed:
				await folk.play(folk.next_talk("qy_hobday_ok", "qy_hobday_after" if quest.done else ""))
			elif _heard("qy_hobday") or _heard("qy_hobday_straight"):
				await folk.play("qy_hobday_again")
			else:
				_stand_by_him()
				await folk.play("qy_hobday_straight" if quest.done else "qy_hobday")
		"pugh":
			if quest.housed:
				await folk.play(folk.next_talk("qy_pugh_ok"))
			elif quest.mat:
				await _moves_in()
			elif _heard("qy_pugh"):
				await folk.play("qy_pugh_again")
			else:
				if not folk.quick:
					var at := folk._on(MAT_AT)
					(town.get("pip") as TownWalker).put(folk._on(ASHORE + Vector2(-2.6, 1.0)))
					folk._turn_pip(folk.who("pugh")["pos"])
					folk.view = [at + Vector3(2.3, 2.1, 4.9), at + Vector3(-0.9, 0.65, -0.7)]
				await folk.play("qy_pugh")
				QuestLog.start("quay_doormat")
		"keel":
			if not _heard("qy_pugh") or quest.mat or quest.housed:
				return false
			if not _heard("qy_keel"):
				await folk.play("qy_keel")
			quest.mat = true
			await folk.play("qy_keel_mat")
			if not folk.quick:
				town.call("say", "Mrs Keel's doormat.")
		"little_bat":
			if quest.bat_down:
				await folk.play(folk.next_talk("qy_bat_ok"))
			elif _up_there():
				await _lets_go()
			else:
				if not folk.quick:
					var pip: Vector3 = (town.get("pip") as Node3D).position
					folk.view = [pip + Vector3(-1.4, 0.5, 3.9), _foot() + Vector3(0.3, 4.2, -0.6)]
				await folk.play("qy_bat_below" if not _heard("qy_bat_below") else "qy_bat_below_again")
		_:
			return false
	return true


func _give(item: String) -> void:
	if not GameState.has_item(item):
		GameState.add_item(item)
		PipWear.put_on(item)


func _sound(file: String, at: Vector3, loud := 0.0, pitch := 1.0) -> void:
	var sounds: PlaceSounds = town.get("sounds")
	if sounds != null and not folk.quick:
		sounds.call_out("res://assets/audio/pokes/%s.ogg" % file, at, loud, pitch)


# --- Mr Hobday ----------------------------------------------------------------------------------------------------------------------------

## Does a fart set him off? Only once he has said what he needs.
func wants_a_fart(n: Dictionary) -> bool:
	return n.get("id", "") == "hobday" and not quest.sneezed and (_heard("qy_hobday") or _heard("qy_hobday_straight"))


## Close enough for a button, and seen from the road.
func _stand_by_him() -> void:
	if folk.quick:
		return
	var at := folk._on(HOUSE)
	(town.get("pip") as TownWalker).put(folk._on(HOUSE + Vector2(0.75, 0.95)))
	folk._turn_pip(at)
	folk.view = [at + Vector3(4.4, 1.9, 2.7), at + Vector3(0.2, 0.75, 0.1)]


func sneeze() -> void:
	var n := folk.who("hobday")
	var body: Node3D = n["body"]
	folk.talking = true
	quest.busy = true
	folk.hush()
	_stand_by_him()
	_sneezing = true
	await folk.play("qy_hobday_sneeze", func(_i: int, text: String) -> void:
		if folk.quick:
			return
		if text.begins_with("Ah"):
			create_tween().tween_property(body, "rotation:x", -0.16, 1.2).set_trans(Tween.TRANS_SINE)
		elif text.begins_with("(CHOO"):
			var go := create_tween()
			go.tween_property(body, "rotation:x", 0.34, 0.07)
			go.tween_property(body, "rotation:x", 0.14, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_jolt()
			_sound("slam", body.position, 2.0)
			for i in 5:
				get_tree().create_timer(0.25 + 0.16 * i).timeout.connect(_sound.bind(["ting", "pop", "slam"][i % 3], body.position, -6.0, 0.7 + 0.15 * i)))
	_sneezing = false
	quest.sneezed = true
	folk.view = []
	folk.talking = false
	quest.busy = false
	folk.paid(PAYS["hobday"])
	quest.keep()


## The house he is holding up jumps, and comes down where it was.
func _jolt() -> void:
	var best: Node3D = null
	for node in (town.get("_houses") as PlankHouses).get_children():
		if node.has_meta("model") and node is Node3D and (best == null or _off(node) < _off(best)):
			best = node
	if best == null or _off(best) > 5.0:
		return
	var y := best.position.y
	var go := create_tween()
	go.tween_property(best, "position:y", y + 0.38, 0.1)
	go.tween_property(best, "position:y", y, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _off(node: Node3D) -> float:
	return Vector2(node.position.x, node.position.z).distance_to(HOUSE)


# --- Captain Pugh --------------------------------------------------------------------------------------------------------------------------

func _moves_in() -> void:
	var n := folk.who("pugh")
	if not _heard("qy_pugh"):
		await folk.play("qy_pugh")
	quest.busy = true
	quest.housed = true
	var pip: TownWalker = town.get("pip")
	if not folk.quick and pip.position.distance_to(folk._on(ASHORE)) < 1.3:   # he is about to want to stand there
		pip.put(folk._on(ASHORE + Vector2(-2.6, 1.0)))
		folk._turn_pip(n["pos"])
	if not folk.quick:
		var at := folk._on(MAT_AT)
		folk.view = [at + Vector3(2.9, 2.1, 4.4), at + Vector3(-0.5, 0.6, -0.7)]
	await folk.play("qy_pugh_mat", func(_i: int, text: String) -> void:
		if text.begins_with("(Pip puts"):
			_mat.visible = true
			_sound("slam", folk._on(MAT_AT), -8.0, 1.4)
		elif text.begins_with("(He climbs") and not folk.quick:
			var body: Node3D = n["body"]
			var go := create_tween()
			go.tween_property(body, "position", folk._on(MAT_AT) + Vector3.UP * 0.04, 0.6).set_trans(Tween.TRANS_SINE)
			for i in 4:
				go.tween_property(body, "rotation:y", body.rotation.y + (0.35 if i % 2 == 0 else -0.35), 0.16)
			go.tween_property(body, "position", folk._on(ASHORE), 0.5).set_trans(Tween.TRANS_SINE)
			go.tween_callback(func() -> void: n["pos"] = body.position))
	_mat.visible = true
	_put(n, folk._on(ASHORE), TownFolk._towards(ASHORE, Vector2(180, 156)))
	if not folk.quick:
		folk.frame_two(n["pos"], n)
	_give_after_first_line.call_deferred()
	await folk.play("qy_pugh_hat")
	_give("pugh_hat")
	quest.busy = false
	folk.paid(PAYS["pugh"])
	quest.keep()


func _give_after_first_line() -> void:
	if not folk.quick:
		await get_tree().create_timer(0.6).timeout
	_give("pugh_hat")


# --- The small bat ----------------------------------------------------------------------------------------------------------------------------

## Pip goes first, into the nets. Then she does, and misses them altogether.
func _lets_go() -> void:
	var n := folk.who("little_bat")
	var body: Node3D = n["body"]
	var pip: TownWalker = town.get("pip")
	var foot := _foot()
	quest.busy = true
	folk.cinematic = true
	if not folk.quick:
		pip.put(foot + Vector3(0.45, POLE_TALL + 0.06, HANGS.z))
		folk._turn_pip(n["pos"])
		folk.view = [foot + Vector3(2.2, POLE_TALL + 1.35, 3.6), foot + Vector3(1.05, POLE_TALL + 0.75, HANGS.z)]
		folk.firefly_at = foot + Vector3(-0.5, POLE_TALL + 1.3, -0.6)
	await folk.play("qy_bat")
	var nets := folk._on(NETS)
	if folk.quick:
		pip.put(folk._on(NETS + Vector2(0.2, 1.6)))
	else:
		folk.view = [foot + Vector3(7.0, 4.4, 11.5), foot + Vector3(1.4, 2.2, 0.2)]
		folk.firefly_at = nets + Vector3(-1.0, 1.5, 0.8)
		var from := pip.position
		pip.look.rotation.y = atan2(nets.x - from.x, nets.z - from.z)
		await get_tree().create_timer(0.5).timeout
		var go := create_tween()
		go.tween_method(func(k: float) -> void:
			pip.position = from.lerp(nets + Vector3.UP * 0.35, k) + Vector3.UP * (1.3 * sin(minf(k * 1.6, 1.0) * PI) * (1.0 - k)), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await go.finished
		if not is_inside_tree():
			return
		_sound("rustle", nets, 4.0, 0.7)
		_sound("boing", nets, -4.0, 0.9)
		pip.look.rotation.y = atan2(foot.x - nets.x, 1.0)
	var flown := [null]
	await folk.play("qy_bat_jump", func(_i: int, text: String) -> void:
		if text.contains("Then she lets go") and not folk.quick:
			flown[0] = _glide(body))
	if flown[0] != null and (flown[0] as Tween).is_running():
		await (flown[0] as Tween).finished
	_flap = 0.0
	quest.bat_down = true
	show_all()
	if not folk.quick:
		pip.put(folk._on(NETS + Vector2(0.0, 1.9)))
		folk._turn_pip(n["pos"])
		folk.firefly_at = Vector3.INF
		folk.frame_two(n["pos"], n)
	await folk.play("qy_bat_bell", func(_i: int, text: String) -> void:
		if text.begins_with("You have my bell"):
			_give("pips_bell"))
	_give("pips_bell")
	folk.firefly_at = Vector3.INF
	folk.cinematic = false
	quest.busy = false
	quest.keep()


## Off the bar, down, and then not down at all: twice round the pole, and on to her feet.
func _glide(body: Node3D) -> Tween:
	var foot := _foot()
	var from := body.position
	var end := folk._on(LANDS)
	_flap = 1.0
	_sound("slide_up", from, -4.0, 1.2)
	var go := create_tween()
	var was := [from]
	go.tween_method(func(t: float) -> void:
		var a := t * TAU * 1.9
		var r := 2.05 + 2.0 * sin(t * PI)
		var drop := 2.6 * sin(minf(t * 7.0, 1.0) * PI * 0.5)
		var ring := foot + Vector3(cos(a) * r, POLE_TALL + 1.2 - drop - 1.5 * t + 0.25 * sin(t * 22.0), sin(a) * r)
		var at := from.lerp(ring, smoothstep(0.0, 0.1, t)).lerp(end, smoothstep(0.88, 1.0, t))
		var way := at - (was[0] as Vector3)
		body.position = at
		body.rotation.z = PI * (1.0 - smoothstep(0.0, 0.09, t)) - 0.35 * sin(clampf(t * 1.1, 0.0, 1.0) * PI)
		body.rotation.x = 0.85 * smoothstep(0.02, 0.12, t) * (1.0 - smoothstep(0.9, 1.0, t))
		if Vector2(way.x, way.z).length() > 0.005:
			body.rotation.y = lerp_angle(body.rotation.y, atan2(way.x, way.z), 0.3)
		folk.view = [foot + Vector3(4.9, 4.3, 6.6), (foot + Vector3(1.0, 2.4, 0.5)).lerp(at, 0.72)]
		was[0] = at, 0.0, 1.0, 7.5)
	return go


# --- Things made by script -------------------------------------------------------------------------------------------------------------------

## His hands on the wall.
func _lean_on_it() -> void:
	var body: KitCreature = folk.who("hobday")["body"]
	if body._skeleton == null:
		return
	var holds := KitHoldArms.new()
	for s: float in [1.0, -1.0]:
		var at := Node3D.new()
		at.position = Vector3(s * 0.2, 0.86, 0.62) * body.height
		body.add_child(at)
		_hands.append(at)
	holds.left_target = _hands[0]
	holds.right_target = _hands[1]
	body._skeleton.add_child(holds)


func _give_wings() -> void:
	var body: KitCreature = folk.who("little_bat")["body"]
	if body._skeleton == null:
		return
	var holds := KitHoldArms.new()
	for s: float in [1.0, -1.0]:
		var at := Node3D.new()
		at.position = Vector3(s * 0.26, 0.26, 0.10) * body.height
		body.add_child(at)
		_wings.append(at)
	holds.left_target = _wings[0]
	holds.right_target = _wings[1]
	body._skeleton.add_child(holds)


## A skiff, on the cobbles, and the mat that makes a house of it.
func _build_ship() -> void:
	var kit: PlankHouses = town.get("_houses")
	var at := folk._on(SHIP)
	var boat := kit.stand("skiff", "slate", at + Vector3.UP * 0.02, SHIP_TURN)
	boat.rotation.z = 0.06
	_mat = Node3D.new()
	_mat.position = folk._on(MAT_AT) + Vector3.UP * 0.03
	_mat.rotation.y = TownFolk._towards(SHIP, MAT_AT)
	folk._box(Vector3(1.15, 0.06, 0.72), Color("a9793f"), Vector3.ZERO, Vector3.ZERO, _mat)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(1.15, 0.065, 0.07), RED, Vector3(0, 0.003, s * 0.3), Vector3.ZERO, _mat)
	_mat.visible = false
	add_child(_mat)


## Pegs all the way up, something to stand on, and an arm with nothing on it but a bat. At its foot, a heap of nets.
func _build_pole() -> void:
	var foot := _foot()
	folk._pole(0.2, 0.15, POLE_TALL + 2.2, WOODEN.darkened(0.2), foot + Vector3(0, (POLE_TALL + 2.2) * 0.5, 0), Vector3.ZERO, self)
	folk._box(Vector3(2.3, 0.14, 0.14), WOODEN, foot + Vector3(1.0, HANGS.y + 0.02, HANGS.z), Vector3.ZERO, self)
	folk._box(Vector3(0.14, 0.14, 0.7), WOODEN, foot + Vector3(0, HANGS.y + 0.02, -0.3), Vector3.ZERO, self)
	folk._box(Vector3(1.9, 0.14, 1.5), WOODEN, foot + Vector3(0, POLE_TALL - 0.05, -0.62), Vector3.ZERO, self)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(0.08, 0.08, 1.2), WOODEN.darkened(0.2), foot + Vector3(s * 0.5, POLE_TALL - 0.5, -0.4), Vector3(0.7, 0, 0), self)
	for i in 10:
		folk._box(Vector3(0.85, 0.08, 0.08), ROPE.darkened(0.15), foot + Vector3(0, 0.5 + i * 0.57, 0.19), Vector3(0, 0, 0.05 * (i % 3 - 1)), self)
	folk._box(Vector3(0.8, 0.5, 0.03), RED, foot + Vector3(-0.45, POLE_TALL + 2.25, 0), Vector3(0, 0.2, -0.1), self)
	var body := StaticBody3D.new()
	body.add_to_group("climb")
	for part: Array in [[Vector3(1.9, 0.2, 1.5), Vector3(0, POLE_TALL - 0.08, -0.62)], [Vector3(0.4, POLE_TALL - 0.3, 0.4), Vector3(0, (POLE_TALL - 0.3) * 0.5, 0)]]:
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = part[0]
		shape.position = part[1]
		body.add_child(shape)
	body.position = foot
	add_child(body)
	(town.get("climb") as QuayClimb).faces.append({"mid": foot + Vector3(0, 0, 0.2), "out": Vector3.BACK, "side": Vector3.RIGHT, "half": 0.3, "tall": POLE_TALL, "name": "the bat's pole"})
	var heap := Node3D.new()
	heap.position = folk._on(NETS)
	add_child(heap)
	for lump: Array in [[Vector3(0, 0.0, 0), 1.15, 0.62], [Vector3(0.75, 0.0, 0.3), 0.72, 0.42], [Vector3(-0.6, 0.0, -0.45), 0.8, 0.45]]:
		var ball := SphereMesh.new()
		ball.radius = lump[1]
		ball.height = float(lump[2]) * 2.0
		ball.radial_segments = 16
		ball.rings = 8
		folk._thing(ball, Color("5f8a7c"), lump[0], Vector3.ZERO, heap)
		for i in 5:   # its ropes, lying over it
			var ring := TorusMesh.new()
			ring.outer_radius = float(lump[1]) * sqrt(maxf(0.05, 1.0 - pow(i * 0.19, 2.0))) + 0.03
			ring.inner_radius = ring.outer_radius - 0.06
			ring.rings = 18
			ring.ring_segments = 5
			folk._thing(ring, ROPE, (lump[0] as Vector3) + Vector3.UP * float(lump[2]) * i * 0.19, Vector3.ZERO, heap)
	for i in 6:   # and its floats
		var a := i * 1.1
		folk._pole(0.11, 0.11, 0.14, RED if i % 2 == 0 else PALE, Vector3(cos(a) * 1.0, 0.33, sin(a) * 1.0), Vector3(0.5, a, 0.9), heap)


# --- Checking it -------------------------------------------------------------------------------------------------------------------------------

func check(ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	var cam: Camera3D = town.get("cam")
	var at := func(p: Vector2) -> void:
		town.call("put_pip", p)
		cam.position = Vector3(p.x, 6, p.y + 5)   # nobody is there to talk to who is too far from it to be drawn
		for i in 20:
			pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		for i in 4:
			await get_tree().process_frame
	var by := func() -> String: return folk.near(pip.position, true).get("id", "")
	while (town.get("climb") as QuayClimb).busy:   # still coming over the top of the mast, if that was checked first
		await get_tree().process_frame
		if not is_inside_tree():
			return
	# Mr Hobday
	await at.call(HOUSE + Vector2(0.6, 1.5))
	ok.call(by.call() == "hobday", "he can talk to Mr Hobday: %s" % by.call())
	ok.call(not folk._takes_it_their_own_way(folk.who("hobday")), "a fart before he has asked is only a fart")
	await folk.talk(folk.who("hobday"))
	var had := GameState.pebbles
	folk._farting = false
	await folk.let_fart()
	ok.call(quest.sneezed and GameState.pebbles - had == PAYS["hobday"] and not quest.busy, "and after it, it's what he needed")
	# Captain Pugh
	await at.call(SHIP + Vector2(1.6, 1.9))
	ok.call(by.call() == "pugh", "he can talk to Captain Pugh: %s" % by.call())
	await folk.talk(folk.who("pugh"))
	ok.call(QuestLog.is_active("quay_doormat") and targets()[0]["id"] == "keel", "who needs a doormat")
	await folk.talk(folk.who("keel"))
	ok.call(quest.mat and folk.heard.has("qy_keel") and targets()[0]["id"] == "pugh", "and Mrs Keel has one")
	await folk.talk(folk.who("pugh"))
	ok.call(quest.housed and PipWear.on("head") == "pugh_hat" and _mat.visible, "it's a house")
	# the small bat
	await at.call(POLE + Vector2(0.4, 1.7))
	ok.call(by.call() == "little_bat", "he can shout up to the bat from under her: %s" % by.call())
	await folk.talk(folk.who("little_bat"))
	ok.call(folk.said[-1] == "qy_bat_below" and targets()[0]["id"] == "pole", "she says where the pegs are")
	var foot := _foot()
	pip.put(foot + Vector3(0, 0.4, 1.3))
	var t := 0
	while t < 700 and pip.position.y < foot.y + POLE_TALL - 0.1:
		town.call("step", Vector2(0, -1), 1.0 / 60.0)
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		t += 1
	for i in 40:
		await get_tree().physics_frame
	cam.position = pip.position + Vector3(0, 2, 6)
	for i in 4:
		await get_tree().process_frame
	ok.call(_up_there() and by.call() == "little_bat", "up the pole in %.1f s, and there she is: %s" % [t / 60.0, by.call()])
	await folk.talk(folk.who("little_bat"))
	ok.call(quest.bat_down and PipWear.on("neck") == "pips_bell" and targets().is_empty() and folk.who("little_bat")["pos"].y < foot.y + 2.0, "she's a bat")
	ok.call(ground.can_walk(Vector2(pip.position.x, pip.position.z)), "and he can walk away from the nets")
	for id: String in ["hobday", "pugh", "little_bat"]:
		for i in 7:
			await folk.talk(folk.who(id))
		var as_who := "qy_bat" if id == "little_bat" else "qy_" + id
		ok.call(["_ok", "_ok_1", "_ok_2", "_after"].filter(func(e: String) -> bool: return folk.heard.has(as_who + e)).size() >= 3 and not folk.trouble.needs(id), "%s has three things to say after" % id)
	show_all()


func acts() -> Array[String]:
	return ["hobday", "sneeze", "pugh", "little_bat", "pole"]


func act(what: String) -> void:
	var pip: TownWalker = town.get("pip")
	match what:
		"sneeze":
			if wants_a_fart(folk.who("hobday")):
				town.call("put_pip", HOUSE + Vector2(0.6, 1.5))
				await sneeze()
		"pole":
			pip.put(_foot() + Vector3(0, POLE_TALL + 0.1, -0.7))
			await folk.talk(folk.who("little_bat"))
		_:
			if what == "little_bat":   # from under her
				town.call("put_pip", POLE + Vector2(0.4, 1.7))
			await folk.talk(folk.who(what))
