class_name WildHelping
extends HelpingQuest
## Small odd things to find in the wilds, off the roads (THE-497, docs/recipes/wild-country.md, "Odd things off the road"): two kettles on two hills, a front door with no
## house, an echo, a row of stones to knock over, some signs to follow, a very slow race and toadstools that play notes. None of it matters to anything else.
##   godot --headless --fixed-fps 60 --path . res://scenes/grey/wilds.tscn -- --check=helping

const KEPT: Array[String] = ["told", "tea", "echo_out", "fallen", "again", "race", "seen_race"]
const TED := {"creature": "toad_gent_bright", "height": 1.0, "hue": 0.06, "outfit": "cap"}
const OLIVE := {"creature": "otter", "height": 1.1}
const FROG := {"creature": "frog_slim_gent_bright", "height": 1.0, "hue": 0.1}
const TORTOISE := {"creature": "tortoise", "height": 1.0}
const MOLE := {"creature": "mole_bright", "height": 1.0}
const SNAIL := {"creature": "snail_bright", "height": 0.9}
const SNAIL_2 := {"creature": "snail_bright", "height": 0.9, "hue": 0.45}
# All in the wilds' own metres: `scratch/helping/wild_spots.tscn` finds level or high places.
const TED_AT := Vector2(1136, 274)
const OLIVE_AT := Vector2(1047, 195)
const DOOR := Vector2(653, 353)
const DOOR_FACES := -1.20              ## to the High Road
const ROCK := Vector2(1156, 698)
const STONES := Vector2(1476, 733)         ## the first of them
const MANY := 38
const EVERY := 0.8                         ## metres between two
const TALL := 1.5
const SIGNS: Array[Vector2] = [Vector2(599, 827), Vector2(588, 795), Vector2(578, 764), Vector2(592, 738), Vector2(618, 710), Vector2(640, 682), Vector2(656, 655)]
const SAY: Array[String] = ["THIS WAY", "KEEP GOING", "NOT FAR NOW", "FURTHER THAN THAT", "NEARLY", "HONESTLY", "HERE"]
const TRACK := Vector2(661, 1204)          ## the start,
const LONG := 5.0                          ## and how far it is to the lettuce
const RING := Vector2(587, 462)
const WIDE := 3.1
const NOTES: Array[float] = [0.5, 0.561, 0.63, 0.749, 0.841, 1.0, 1.122, 1.26]
## What the maps put a "?" on until Pip has been.
const PLACES := {"ted": TED_AT, "olive": OLIVE_AT, "door": DOOR, "echo": ROCK, "stones": STONES, "signs": Vector2(599, 827), "race": TRACK, "ring": RING}
const SEEN := 120.0
const AWAY := 110.0                        ## metres at which he has gone, and things may change
const STONE := Color("a9a49b")

var told := false                          ## Ted knows where she is,
var tea := false                           ## and they have had it
var echo_out := false                      ## the frog has shown himself
var fallen := false                        ## the stones are down,
var again := 0                             ## and have been, so many times
var race := 0                              ## how far the snails have got, 0 to 4
var seen_race := false                     ## Pip has talked to them since they last got on
var _running := 0.0                        ## Ted's on his way over, seconds
var _smoke: Steam
var _stones: Array[Node3D] = []
var _path: Array[Vector3] = []             ## x, z and which way the next one is
var _going := {}                           ## stone -> seconds until it goes, and which way
var _down_by := PackedFloat32Array()       ## how far over each is, radians, + along the row
var _caps: Array[Node3D] = []
var _on_cap := -1
var _played := {}
var _flap: Node3D
var _lettuce: Node3D
var _rug: Node3D


## Where nothing else may grow: x, z and a radius.
static func clear_of() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(TED_AT.x, TED_AT.y, 7), Vector3(OLIVE_AT.x, OLIVE_AT.y, 7), Vector3(DOOR.x, DOOR.y, 7), Vector3(ROCK.x, ROCK.y, 8), Vector3(TRACK.x + LONG * 0.5, TRACK.y, 6), Vector3(RING.x, RING.y, 6.5)]
	for s in SIGNS:
		out.append(Vector3(s.x, s.y, 3.5))
	out.append(Vector3(SIGNS[-1].x, SIGNS[-1].y, 7))
	for p in row():
		out.append(Vector3(p.x, p.y, 3.0))
	return out


## The stones: along, round a bend, and curling up at the end.
static func row() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var at := STONES
	var way := 0.15
	for i in MANY:
		out.append(Vector3(at.x, at.y, way))
		way += 0.0 if i < 8 else -0.11 if i < 16 else 0.17 + 0.008 * (i - 16)
		at += Vector2.from_angle(way) * EVERY
	return out


func cast() -> Dictionary:
	var first := row()[0]
	return {"ted": [TED, TED_AT + Vector2(-1.3, 0.5), TED_AT + Vector2(-1.0, 6)], "olive": [OLIVE, OLIVE_AT + Vector2(1.3, 0.5), OLIVE_AT + Vector2(1.0, 6)],
			"echo": [FROG, ROCK + Vector2(1.9, 0.9), ROCK + Vector2(2.0, 6)], "tortoise": [TORTOISE, Vector2(first.x + 2.5, first.y + 2.6), Vector2(first.x, first.y + 9)],
			"mole": [MOLE, SIGNS[-1] + Vector2(1.5, 0.4), SIGNS[-1] + Vector2(0, 9)],
			"snail": [SNAIL, TRACK + Vector2(0, -0.7), TRACK + Vector2(9, -0.7)], "snail_2": [SNAIL_2, TRACK + Vector2(0, 0.7), TRACK + Vector2(9, 0.7)]}


func people() -> Dictionary:
	return {"ted": "Ted", "olive": "Olive", "echo": "Frog", "tortoise": "Tortoise", "mole": "Painter", "snail": "First Snail", "snail_2": "Second Snail"}


func set_up() -> void:
	_smoke = Steam.new(town, [on(TED_AT) + Vector3.UP * 1.0, on(OLIVE_AT) + Vector3.UP * 1.0] as Array[Vector3], [] as Array[Vector3], [] as Array[Dictionary])
	add_child(_smoke)
	_lay_tea(TED_AT, 1.0)
	_rug = _lay_tea(OLIVE_AT, -1.0)
	_build_door()
	_build_rock()
	_build_stones()
	_build_signs()
	_build_track()
	_build_ring()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):   # nothing of it is drawn from across the hills, but the smoke
		mi.visibility_range_end = SEEN * Quality.reach()
	folk.trouble.add("ted", "wd_ted_shouts", heard.bind("wd_ted"), func() -> bool: return told, "", false)
	folk.trouble.add("olive", "wd_olive_shouts", heard.bind("wd_olive"), func() -> bool: return tea, "", false)


func show_all() -> void:
	_rug.visible = not tea
	if told and _running <= 0.0:
		put("ted", on(OLIVE_AT + Vector2(-1.3, 0.5)), TownFolk._towards(OLIVE_AT + Vector2(-1.3, 0.5), OLIVE_AT + Vector2(-1, 6)))
	var n := folk.who("echo")
	if echo_out:
		n.erase("gone")
	else:
		n["gone"] = true
	if _going.is_empty():
		for i in MANY:
			_down_by[i] = 0.0 if not fallen else 1.5 if i == MANY - 1 else 1.02
			_lean(i)
	_lettuce.visible = race < 4
	for i in 2:
		var at := TRACK + Vector2([0.0, 1.15, 2.3, 3.7, LONG + 0.5][race] + (0.15 if i == 0 else 0.0), -0.7 if i == 0 else 0.7)
		put(["snail", "snail_2"][i], on(at), PI * 0.5)


func here() -> Vector2:
	return Vector2(pip().position.x, pip().position.z)


func _process(delta: float) -> void:
	_t += delta
	if bool(town.get("asleep")):
		return
	_smoke.tick(delta)
	if _running > 0.0:
		_running -= delta
		var b := body("ted")
		var way := (OLIVE_AT - TED_AT).normalized()
		var at := Vector2(b.position.x, b.position.z) + way * delta * 4.6
		put("ted", on(at), atan2(way.x, way.y))
		if _running <= 0.0:
			does("ted", TownFolk.STAND)
			show_all()
	for i: int in _going.keys():
		var g: Dictionary = _going[i]
		g["in"] -= delta
		if g["in"] > 0.0:
			continue
		var most := 1.5 if (i == MANY - 1 and g["way"] > 0.0) or (i == 0 and g["way"] < 0.0) else 1.02
		g["fast"] = float(g["fast"]) + delta * 9.0
		_down_by[i] = move_toward(_down_by[i], most * float(g["way"]), float(g["fast"]) * delta)
		_lean(i)
		var next := i + int(g["way"])
		if absf(_down_by[i]) > 0.42 and not g["passed"]:
			g["passed"] = true
			sound("drum_high" if i % 2 == 0 else "drum_low", _stones[i].position, -7.0, 1.0 + 0.5 * i / MANY)
			if next >= 0 and next < MANY and not _going.has(next) and _down_by[next] == 0.0:
				_going[next] = {"in": 0.0, "way": g["way"], "fast": 1.3, "passed": false}
			elif next == MANY:
				sound("ting", _stones[i].position, 4.0)
		if absf(_down_by[i]) >= most - 0.001:
			_going.erase(i)
			if _going.is_empty():
				_all_down()
	for i in _caps.size():
		_caps[i].scale.y = lerpf(_caps[i].scale.y, 0.45 if i == _on_cap else 1.0, 1.0 - exp(-delta * (22.0 if i == _on_cap else 9.0)))


func targets() -> Array[Dictionary]:
	return []


func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var out_of := Vector2(sin(DOOR_FACES), cos(DOOR_FACES))
	out.append({"id": "door", "at": on(DOOR + out_of * 0.9), "say": "knock", "far": 1.3})
	out.append({"id": "door_back", "at": on(DOOR - out_of * 0.9), "say": "look round the back", "far": 1.3})
	if not echo_out:
		out.append({"id": "echo", "at": on(ROCK + Vector2(0, 2.8)), "say": "shout", "far": 2.4})
	if not fallen and _going.is_empty():
		out.append({"id": "stones", "at": on(Vector2(_path[0].x, _path[0].y) + Vector2.from_angle(_path[0].z) * -0.9), "say": "push", "far": 1.1})
	out.append({"id": "sign", "at": on(SIGNS[0]), "say": "look at the sign", "far": 2.0})
	return out


func use(id: String) -> void:
	begin_scene()
	match id:
		"door":
			folk._turn_pip(on(DOOR))
			_see(DOOR, Vector2(sin(DOOR_FACES + 0.75), cos(DOOR_FACES + 0.75)), 4.6, 1.0)
			await folk.play(folk.next_talk("wd_door"), _knocks)
		"door_back":
			folk._turn_pip(on(DOOR))
			_see(DOOR, Vector2(sin(DOOR_FACES + PI - 0.75), cos(DOOR_FACES + PI - 0.75)), 4.6, 1.0)
			await folk.play(folk.next_talk("wd_door_back"))
		"echo":
			folk._turn_pip(on(ROCK))
			_see(ROCK + Vector2(0, 1.4), Vector2(0.75, 0.9), 5.4, 1.0)
			await folk.play(folk.next_talk("wd_echo"))
		"sign":
			folk._turn_pip(on(SIGNS[0]))
			await folk.play("wd_sign")
		"stones":
			await _push()
	end_scene()


## The camera `far` metres off on the `side` side of `at`, looking at `up` metres over it.
func _see(at: Vector2, side: Vector2, far: float, up: float) -> void:
	if not folk.quick:
		folk.view = [on(at) + Vector3(side.x, 0.38, side.y).normalized() * far + Vector3.UP * 0.5, on(at) + Vector3.UP * (up - 0.35)]


func _knocks(_i: int, text: String) -> void:
	if text.begins_with("(Pip knocks"):
		for k in 3:
			get_tree().create_timer(0.17 * k).timeout.connect(sound.bind("drum_high", on(DOOR), -3.0, 0.62))


func talk(id: String) -> void:
	match id:
		"ted", "olive":
			if tea:
				await folk.play(folk.next_talk("wd_tea"))
			elif told:
				folk.look_between(pip().position, on(OLIVE_AT), 1.2)
				await folk.play("wd_tea", func(_i: int, text: String) -> void:
					if text.begins_with("(She shakes the crumbs"):
						_rug.visible = false
						give("picnic_blanket"))
				give("picnic_blanket")
				tea = true
				show_all()
				folk.trouble.look()
			elif id == "olive":
				await folk.play("wd_olive" if not heard("wd_olive") else "wd_olive_again")
				QuestLog.start("wild_kettles")
			else:
				if not heard("wd_ted"):
					await folk.play("wd_ted")
				elif not heard("wd_olive"):
					await folk.play("wd_ted_again")
				QuestLog.start("wild_kettles")
				if heard("wd_olive"):
					await folk.play("wd_ted_told")
					told = true
					folk.trouble.look()
					if folk.quick:
						show_all()
					else:
						does("ted", "run")
						_running = 7.0
		"echo":
			await folk.play(folk.next_talk("wd_echo_ok"))
		"tortoise":
			if fallen:
				await folk.play("wd_stones_down")
			elif again > 0:
				await folk.play("wd_stones_again")
			else:
				await folk.play("wd_stones_1" if not heard("wd_stones_1") else "wd_stones_ready")
		"mole":
			await folk.play(folk.next_talk("wd_here"))
		"snail", "snail_2":
			folk.look_between(pip().position, folk.who(id)["pos"], 0.9)
			if race == 4:
				await folk.play("wd_race_end" if not heard("wd_race_end") else "wd_race_end_1")
			else:
				await folk.play("wd_race_%d" % (race + 1))
			seen_race = true
	keep()


## A fart does something to nearly all of it.
func farted() -> void:
	var at := here()
	if at.distance_to(DOOR) < 3.2:
		begin_scene()
		_see(DOOR, Vector2(sin(DOOR_FACES + 0.75), cos(DOOR_FACES + 0.75)), 4.6, 1.0)
		await folk.play("wd_door_fart", func(_i: int, text: String) -> void:
			if text.begins_with("(The letterbox"):
				var go := create_tween()
				go.tween_property(_flap, "rotation:x", -1.3, 0.25)
				go.tween_interval(0.7)
				go.tween_property(_flap, "rotation:x", 0.0, 0.1)
				go.tween_callback(sound.bind("slam", on(DOOR), -8.0, 1.8)))
		end_scene()
	elif not echo_out and at.distance_to(ROCK) < 6.5:
		begin_scene()
		_see(ROCK + Vector2(0.6, 1.2), Vector2(0.5, 1.0), 6.2, 1.1)
		await folk.play("wd_echo_fart", func(_i: int, text: String) -> void:
			if text.begins_with("(A frog"):
				_frog_comes_out())
		_frog_comes_out()
		end_scene()
	elif at.distance_to(RING) < WIDE + 1.0:
		for i in _caps.size():
			_caps[i].scale.y = 0.4
			sound("boing" if i % 3 == 0 else "ting", on(RING), -6.0, NOTES[i])
	else:
		for i in MANY:
			if at.distance_to(Vector2(_path[i].x, _path[i].y)) < 1.6:
				_knock(i)
				break


func _frog_comes_out() -> void:
	if echo_out:
		return
	echo_out = true
	show_all()
	sound("pop", on(ROCK), 0.0, 0.8)


func watch(_delta: float) -> void:
	var at := here()
	# on a toadstool?
	var was := _on_cap
	_on_cap = -1
	if at.distance_to(RING) < WIDE + 1.0:
		for i in _caps.size():
			if at.distance_to(_cap_at(i)) < 0.62:
				_on_cap = i
		if _on_cap >= 0 and _on_cap != was:
			sound("ting", on(_cap_at(_on_cap)), 0.0, NOTES[_on_cap])
			_played[_on_cap] = true
			if _played.size() == NOTES.size() and not heard("wd_ring"):
				begin_scene()
				await folk.play("wd_ring")
				end_scene()
	# into a stone?
	if not fallen and _going.is_empty() and at.distance_to(STONES) < MANY * EVERY:
		for i in MANY:
			if at.distance_to(Vector2(_path[i].x, _path[i].y)) < 0.52:
				_knock(i)
				break
	# things get on while nobody's looking
	if fallen and _going.is_empty() and at.distance_to(STONES) > AWAY:
		fallen = false
		show_all()
		keep()
	if seen_race and race < 4 and at.distance_to(TRACK) > AWAY:
		seen_race = false
		race += 1
		show_all()
		keep()


# --- The stones -----------------------------------------------------------------------------------------------------------------------------

func _lean(i: int) -> void:
	_stones[i].basis = Basis(Vector3.UP, PI * 0.5 - _path[i].z) * Basis(Vector3.RIGHT, _down_by[i])


## One goes, and takes the rest with it, both ways from there.
func _knock(i: int) -> void:
	_going[i] = {"in": 0.0, "way": 1.0, "fast": 1.0, "passed": false}
	if i > 0:
		_going[i - 1] = {"in": 0.12, "way": -1.0, "fast": 1.0, "passed": false}


## The first one, and the camera goes along.
func _push() -> void:
	folk._turn_pip(_stones[0].position)
	await wait(0.2)
	_knock(0)
	var eye := on(STONES) + Vector3(-1.5, 2.2, 5.5)
	while not _going.is_empty():
		var far := 0
		for i: int in _going:
			far = maxi(far, i)
		if not folk.quick:
			var to := _stones[far].position
			eye = eye.lerp(to + Vector3(-2.6, 3.0, 5.4), 0.05)
			folk.view = [eye, to + Vector3.UP * 0.4]
		await get_tree().process_frame
		if not is_inside_tree():
			return
	await wait(0.8)
	folk.look_between(pip().position, folk.who("tortoise")["pos"], 1.1)
	await folk.play("wd_stones_fell")


func _all_down() -> void:
	fallen = true
	again += 1
	keep()
	if not busy and not folk.talking:   # he walked into them
		begin_scene()
		await folk.play("wd_stones_fell")
		end_scene()


# --- Made by script ---------------------------------------------------------------------------------------------------------------------------

func _build_stones() -> void:
	_path = row()
	_down_by.resize(MANY)
	for i in MANY:
		var s := Node3D.new()
		s.position = on(Vector2(_path[i].x, _path[i].y)) - Vector3.UP * 0.04
		add_child(s)
		var tall := TALL * (1.0 + 0.06 * sin(i * 2.3))
		folk._box(Vector3(0.78, tall, 0.2), STONE.lerp(Color("c9bda6"), fposmod(i * 0.37, 1.0)).darkened(0.1 * fposmod(i * 0.61, 1.0)), Vector3(0, tall * 0.5, 0), Vector3.ZERO, s)
		_stones.append(s)


## A fire with a kettle over it, and a cup each. Returns the blanket.
func _lay_tea(at: Vector2, side: float) -> Node3D:
	var all := Node3D.new()
	all.position = on(at)
	add_child(all)
	for i in 3:
		folk._pole(0.07, 0.07, 0.75, Color("6b4a32"), Vector3(0, 0.07, 0), Vector3(PI * 0.5, i * TAU / 6.0, 0), all)
	for i in 3:
		var flame := CylinderMesh.new()
		flame.top_radius = 0.0
		flame.bottom_radius = 0.13 - 0.02 * i
		flame.height = 0.42 - 0.08 * i
		var mi := MeshInstance3D.new()
		mi.mesh = flame
		mi.material_override = BeachThings.glow([Color("ff8a2e"), Color("ffc53d"), Color("ff6a2e")][i])
		mi.position = Vector3([0.0, 0.12, -0.12][i], 0.25, [0.06, -0.08, -0.04][i])
		all.add_child(mi)
	for i in 3:   # three sticks, and the kettle hangs from them
		var a := i * TAU / 3.0 + 0.5
		PipWear._rod(all, Vector3(sin(a) * 0.62, 0.0, cos(a) * 0.62), Vector3(sin(a) * -0.06, 1.35, cos(a) * -0.06), 0.03, folk._shade(Color("7d5a3c")))
	PipWear._rod(all, Vector3(0, 1.28, 0), Vector3(0, 0.95, 0), 0.012, folk._shade(Color("3a3540")))
	folk._thing(_ball(0.23, 0.38), Color("4c6a8a"), Vector3(0, 0.72, 0), Vector3.ZERO, all)
	folk._pole(0.03, 0.05, 0.26, Color("4c6a8a"), Vector3(0.27 * side, 0.78, 0), Vector3(0, 0, -0.8 * side), all)
	folk._pole(0.05, 0.05, 0.05, Color("2f4660"), Vector3(0, 0.93, 0), Vector3.ZERO, all)
	var cloth := Vector3(1.05 * side * -1.0, 0.0, 1.15)
	var rug := Node3D.new()
	all.add_child(rug)
	folk._box(Vector3(1.1, 0.03, 0.9), Color("e4574f"), cloth + Vector3(0, 0.03, 0), Vector3(0, 0.2, 0), rug)
	for s: float in [-0.3, 0.3]:
		folk._pole(0.085, 0.06, 0.13, Color("f5f0e2"), cloth + Vector3(s, 0.12, 0.2), Vector3.ZERO, all)
	folk._thing(_ball(0.16, 0.26), Color("f5f0e2"), cloth + Vector3(0, 0.17, -0.15), Vector3.ZERO, all)
	folk._pole(0.02, 0.035, 0.16, Color("f5f0e2"), cloth + Vector3(0.19, 0.2, -0.15), Vector3(0, 0, -0.8), all)
	solid(on(at), Vector3(0.9, 1.4, 0.9))
	return rug


func _ball(r: float, tall: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = tall
	m.radial_segments = 16
	m.rings = 8
	return m


func _build_door() -> void:
	var d := Node3D.new()
	d.position = on(DOOR)
	d.rotation.y = DOOR_FACES
	add_child(d)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(0.16, 2.35, 0.24), Color("f5f0e2"), Vector3(s * 0.66, 1.17, 0), Vector3.ZERO, d)
	folk._box(Vector3(1.6, 0.2, 0.3), Color("f5f0e2"), Vector3(0, 2.42, 0), Vector3.ZERO, d)
	folk._box(Vector3(1.5, 0.14, 0.9), Color("b9b2a6"), Vector3(0, 0.05, 0.3), Vector3.ZERO, d)
	folk._box(Vector3(1.16, 2.2, 0.1), Color("d8433f"), Vector3(0, 1.22, 0), Vector3.ZERO, d)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.62, 1.78]:
			for z: float in [-1.0, 1.0]:
				folk._box(Vector3(0.4, 0.62, 0.03), Color("b9332f"), Vector3(s * 0.28, y, z * 0.055), Vector3.ZERO, d)
	folk._thing(_ball(0.055, 0.11), Color("e9b63c"), Vector3(0.45, 1.15, 0.11), Vector3.ZERO, d)
	folk._thing(_ball(0.055, 0.11), Color("e9b63c"), Vector3(0.45, 1.15, -0.11), Vector3.ZERO, d)
	folk._box(Vector3(0.42, 0.14, 0.02), Color("2a1a20"), Vector3(0, 1.2, 0.055), Vector3.ZERO, d)
	_flap = Node3D.new()
	_flap.position = Vector3(0, 1.27, 0.08)
	d.add_child(_flap)
	folk._box(Vector3(0.4, 0.13, 0.025), Color("e9b63c"), Vector3(0, -0.065, 0), Vector3.ZERO, _flap)
	folk._box(Vector3(0.9, 0.04, 0.55), Color("8a6a44"), Vector3(0, 0.14, 0.95), Vector3.ZERO, d)   # a mat
	folk._pole(0.16, 0.12, 0.3, Color("c8714a"), Vector3(-1.05, 0.15, 0.35), Vector3.ZERO, d)   # somebody waters this
	folk._thing(_ball(0.26, 0.46), Color("5f9a4a"), Vector3(-1.05, 0.46, 0.35), Vector3.ZERO, d)
	for i in 5:
		folk._thing(_ball(0.06, 0.1), Color("ffd24d"), Vector3(-1.05 + sin(i * 1.26) * 0.2, 0.56 + 0.05 * (i % 2), 0.35 + cos(i * 1.26) * 0.2), Vector3.ZERO, d)
	solid(on(DOOR), Vector3(1.5, 2.6, 0.3), DOOR_FACES)


func _build_rock() -> void:
	var kit := WildGrowth.kit_of(ground, "tidesend")
	kit.visible = true
	add_child(kit)
	for r: Array in [[Vector2(0, 0), 2.5, 0.4], [Vector2(-2.9, -0.9), 3.2, 1.4], [Vector2(3.2, -1.7), 2.8, 2.6], [Vector2(-2.4, 1.9), 0.9, 0.0]]:
		kit.stand("boulder", "grey", on(ROCK + r[0]) - Vector3.UP * 0.15, r[2], r[1])
		if float(r[1]) > 1.0:
			solid(on(ROCK + r[0]), Vector3(0.85, 3.0, 0.75) * Vector3(r[1], 1, r[1]), r[2])


func _build_signs() -> void:
	for i in SIGNS.size():
		var to := SIGNS[i + 1] if i + 1 < SIGNS.size() else SIGNS[i] + Vector2(0, -9)
		var from := SIGNS[i - 1] if i > 0 else SIGNS[i] + Vector2(-3, 12)
		var s := Node3D.new()
		s.position = on(SIGNS[i])
		s.scale = Vector3.ONE * 1.45
		s.rotation.y = atan2(from.x - SIGNS[i].x, from.y - SIGNS[i].y)
		add_child(s)
		folk._pole(0.055, 0.07, 2.0, Color("7d6248"), Vector3(0, 0.95, -0.06), Vector3(0, 0, 0.05 * sin(i * 2.1)), s)
		var board := Node3D.new()
		board.position = Vector3(0, 1.65, 0)
		board.rotation.z = 0.06 * sin(i * 1.7 + 0.6)
		s.add_child(board)
		folk._box(Vector3(2.0, 0.52, 0.07), Color("efe2bd"), Vector3.ZERO, Vector3.ZERO, board)
		if i < SIGNS.size() - 1:   # an arrow's point, on the side the next one is
			var right := 1.0 if (to - SIGNS[i]).rotated(s.rotation.y).x >= 0.0 else -1.0
			folk._box(Vector3(0.37, 0.37, 0.068), Color("efe2bd"), Vector3(right * 1.0, 0, 0), Vector3(0, 0, PI * 0.25), board)
		var l := Label3D.new()
		l.text = SAY[i]
		l.font_size = 48
		l.pixel_size = 0.0041 if SAY[i].length() < 14 else 0.0031
		l.outline_size = 0
		l.modulate = Color("4a2c22")
		l.position = Vector3(0, 0, 0.05)
		l.visibility_range_end = 60.0
		UIStyle.paint_sign(l, "notice")
		board.add_child(l)
		solid(on(SIGNS[i]), Vector3(0.3, 2.0, 0.3))
	var stool := on(SIGNS[-1] + Vector2(-1.5, 0.6))
	folk._pole(0.27, 0.27, 0.08, Color("b9854f"), stool + Vector3(0, 0.45, 0), Vector3.ZERO, self)
	for k in 3:
		var a := k * TAU / 3.0
		folk._pole(0.03, 0.03, 0.45, Color("7d5a3c"), stool + Vector3(sin(a) * 0.18, 0.22, cos(a) * 0.18), Vector3.ZERO, self)
	var pot := on(SIGNS[-1] + Vector2(2.3, 0.9))
	folk._pole(0.14, 0.12, 0.24, Color("c9c2b8"), pot + Vector3(0, 0.12, 0), Vector3.ZERO, self)
	folk._pole(0.125, 0.125, 0.02, Color("4a2c22"), pot + Vector3(0, 0.235, 0), Vector3.ZERO, self)


func _build_track() -> void:
	for x: float in [-0.45, LONG]:
		for k in 8:
			folk._box(Vector3(0.14, 0.03, 0.32), Color("f7f1de") if (k % 2 == 0) or x < 0.0 else Color("2f2a35"), on(TRACK + Vector2(x, -1.25 + k * 0.357)) + Vector3.UP * 0.02, Vector3.ZERO, self)
	for z: float in [-1.5, 1.5]:
		var foot := on(TRACK + Vector2(LONG, z))
		folk._pole(0.035, 0.035, 1.5, Color("7d6248"), foot + Vector3.UP * 0.75, Vector3.ZERO, self)
	var top := on(TRACK + Vector2(LONG, 0)) + Vector3.UP * 1.5
	for k in 9:
		folk._box(Vector3(0.03, 0.26, 0.2), [Color("ff5d6c"), Color("ffc53d"), Color("39b8b0")][k % 3], top + Vector3(0, -0.1 - 0.12 * sin(PI * (k + 0.5) / 9.0), -1.35 + k * 0.3375), Vector3.ZERO, self)
	_lettuce = Node3D.new()
	_lettuce.position = on(TRACK + Vector2(LONG + 0.5, 0))
	add_child(_lettuce)
	for k in 7:
		var a := k * TAU / 7.0
		folk._thing(_ball(0.17, 0.2), [Color("8fae4a"), Color("a8a14e"), Color("7f9a44")][k % 3], Vector3(sin(a) * 0.14, 0.14, cos(a) * 0.14), Vector3(cos(a) * 0.7, 0, -sin(a) * 0.7), _lettuce)
	folk._thing(_ball(0.16, 0.28), Color("b7bf62"), Vector3(0, 0.2, 0), Vector3.ZERO, _lettuce)


func _cap_at(i: int) -> Vector2:
	return RING + Vector2.from_angle(i * TAU / NOTES.size()) * WIDE


## Flat ones, a hand high, so that he walks over them.
func _build_ring() -> void:
	const HUES: Array[Color] = [Color("e4574f"), Color("f08a3c"), Color("f2c53d"), Color("8fc04a"), Color("3fb5a4"), Color("4c8fd0"), Color("8d6be0"), Color("e070b0")]
	for i in NOTES.size():
		var s := Node3D.new()
		s.position = on(_cap_at(i))
		add_child(s)
		_caps.append(s)
		var big := 1.25 - 0.055 * i
		folk._pole(0.2 * big, 0.26 * big, 0.3, Color("f5ead2"), Vector3(0, 0.12, 0), Vector3.ZERO, s)
		folk._thing(_ball(0.56 * big, 0.44), HUES[i], Vector3(0, 0.3, 0), Vector3.ZERO, s)
		for k in 5:
			var a := k * 1.3 + i
			folk._thing(_ball(0.085, 0.07), Color("fff6de"), Vector3(sin(a) * 0.3 * big, 0.475, cos(a) * 0.3 * big), Vector3.ZERO, s)


# --- Checking it -----------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	for id: String in cast():
		var c: Array = cast()[id]
		ok.call(ground.firm(c[1]) and ground.can_walk(c[1]), "%s is on firm ground" % id)
	# the two kettles
	await by(TED_AT + Vector2(-1.5, 2.4))
	await folk.talk(folk.who("ted"))
	await folk.talk(folk.who("ted"))
	var who := await by(OLIVE_AT + Vector2(1.5, 2.4))
	ok.call(who == "olive", "he can talk to Olive: %s" % who)
	await folk.talk(folk.who("olive"))
	await folk.talk(folk.who("olive"))
	who = await by(TED_AT + Vector2(-1.5, 2.4))
	ok.call(who == "ted", "he can talk to Ted: %s" % who)
	await folk.talk(folk.who("ted"))
	ok.call(told and QuestLog.is_active("wild_kettles"), "who goes")
	who = await by(OLIVE_AT + Vector2(-1.5, 2.4))
	ok.call(who == "ted", "and is there: %s" % who)
	await folk.talk(folk.who("ted"))
	ok.call(tea and PipWear.on("back") == "picnic_blanket", "and they have their tea")
	await small_talk("olive")
	# the door
	var out_of := Vector2(sin(DOOR_FACES), cos(DOOR_FACES))
	town.call("put_pip", DOOR + out_of * 1.2)
	ok.call(near(pip().position) == "door", "he can knock at the door")
	for i in 3:
		await use("door")
	town.call("put_pip", DOOR - out_of * 1.2)
	ok.call(near(pip().position) == "door_back", "and look behind it")
	for i in 2:
		await use("door_back")
	await farted()
	# the echo
	town.call("put_pip", ROCK + Vector2(0, 2.9))
	ok.call(near(pip().position) == "echo", "he can shout at the rock")
	for i in 3:
		await use("echo")
	await farted()
	who = await by(ROCK + Vector2(1.9, 2.5))
	ok.call(echo_out and who == "echo", "the echo comes out: %s" % who)
	await small_talk("echo")
	# the stones
	var first := Vector2(_path[0].x, _path[0].y)
	who = await by(Vector2(first.x + 2.5, first.y + 4.2))
	ok.call(who == "tortoise", "he can talk to the tortoise: %s" % who)
	await folk.talk(folk.who("tortoise"))
	await folk.talk(folk.who("tortoise"))
	town.call("put_pip", first + Vector2.from_angle(_path[0].z) * -1.0)
	ok.call(near(pip().position) == "stones", "he can push the first")
	await use("stones")
	while busy:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	ok.call(fallen and Array(_down_by).all(func(d: float) -> bool: return d > 1.0), "and every one of them goes")
	await folk.talk(folk.who("tortoise"))
	town.call("put_pip", STONES + Vector2(-AWAY - 5.0, 0))
	watch(0.1)
	ok.call(not fallen and _down_by[20] == 0.0, "and they're up again when he comes back")
	await folk.talk(folk.who("tortoise"))
	town.call("put_pip", Vector2(_path[20].x, _path[20].y))
	watch(0.1)
	var t := 0
	while not fallen and t < 1200:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += 1
	ok.call(fallen and _down_by[0] < -1.0 and _down_by[MANY - 1] > 1.0, "knocked in the middle, they go both ways")
	while busy:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	# the signs
	town.call("put_pip", SIGNS[0] + Vector2(0, 1.4))
	ok.call(near(pip().position) == "sign", "the first sign can be read")
	await use("sign")
	who = await by(SIGNS[-1] + Vector2(1.5, 2.2))
	ok.call(who == "mole", "the mole is at the last: %s" % who)
	for i in 4:
		await folk.talk(folk.who("mole"))
	# the race
	for i in 5:
		who = await by(Vector2(folk.who("snail")["pos"].x, folk.who("snail")["pos"].z) + Vector2(0.2, -1.6))
		if i == 0:
			ok.call(who == "snail", "he can talk to the snails: %s" % who)
		await folk.talk(folk.who("snail"))
		town.call("put_pip", TRACK + Vector2(0, -AWAY - 5.0))
		watch(0.1)
	ok.call(race == 4 and not _lettuce.visible, "and in the end they get there")
	await folk.talk(folk.who("snail"))
	await folk.talk(folk.who("snail"))
	# the ring
	for i in NOTES.size():
		town.call("put_pip", _cap_at(i))
		watch(0.1)
		while busy:
			await get_tree().process_frame
			if not is_inside_tree():
				return
	ok.call(heard("wd_ring"), "the toadstools play")
