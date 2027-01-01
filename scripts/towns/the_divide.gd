extends "res://scripts/towns/tidesend_town.gd"
## The Divide, Tidesend's first district (docs/plans/divide-story.md): the Tidesend look, with the Leaning Fifteen on the Archduke's bank, the
## longhouse and the warren on the Duchess's, and the Jammed Gate across the harbour mouth.

const LAP: Array[String] = ["West Front", "Under the Bluff", "Quay Steps", "Ledge Lane", "The Jammed Gate"]   ## as tools/town_map/lap.py finds it
const WEST := Rect2(0, 60, 84, 150)
const EAST := Rect2(112, 40, 118, 180)
const STUCK := [0.86, 0.72]          ## radians each half of the gate stands at while it is jammed
const LEAF := 25.0                   ## metres, hinge to tip, as the model is made
const POST_OUT := 7.2                ## from the middle of the gate to its posts
const FOV := 46.0
const FALL := 2.4                    ## seconds it takes to come down

var _down := 0.0                     ## 0 jammed, 1 lying flat
## The bench talk's angles: [round whom, where the camera stands, what it looks at], in metres toward her, up, and out at the view.
const BENCH_ANGLES := {
	"shoulder": ["him", Vector3(1.0, 1.9, -3.0), Vector3(0.2, 0.5, 4.0)],
	"vista": ["him", Vector3(-3.6, 3.4, -4.6), Vector3(0.4, -0.6, 10.0)],
	"pip": ["him", Vector3(-0.7, 1.1, 1.9), Vector3(0.0, 0.85, 0.0)],
	"her": ["her", Vector3(0.1, 0.15, 1.9), Vector3(0.0, -0.05, 0.0)],
	"profile": ["him", Vector3(-3.0, 0.7, 0.5), Vector3(0.4, 0.7, 0.0)],
	"two": ["him", Vector3(1.1, 1.2, 3.6), Vector3(0.45, 0.8, 0.0)],
	"away": ["him", Vector3(0.6, 3.0, -6.5), Vector3(0.3, 0.3, 3.0)],
	"moles": ["him", Vector3(-1.5, 1.0, 2.5), Vector3(-1.45, 0.62, 0.0)],
	"all": ["him", Vector3(0.2, 1.9, -5.0), Vector3(-0.5, 0.7, 4.0)],
}
const BENCH_SHOTS := {   ## one for each line, in order
	"dv_bench": ["shoulder", "vista", "pip", "her", "profile", "two", "pip", "away"],
	"dv_bench_again": ["shoulder", "her", "pip", "two"],
	"cave_view": ["moles", "moles", "vista", "moles", "tower", "moles", "pip", "moles", "pip", "moles", "pip", "all"],   # two of a kind running stay put
}
const BENCH_HIGH := 0.5                ## its seat over the ground, and how far in front of its middle Pip perches
const BENCH_EDGE := 0.3
var _hinges: Array[Dictionary] = []  ## {foot, dir, swing, arm, ropes, big}
var _wheel: Node3D
var _jars: Array = []                ## per half of the gate: its dull, lit and glow MultiMeshInstance3Ds
var _lit_steps := 12                 ## how many pairs of jars across the bridge are lit, once it is down
var _murk: Node3D
var _unlit: ShaderMaterial
var folk: DivideFolk                 ## the people (THE-356)
var _cards_up := true
var _look_in := 0.0                  ## how far the camera has gone over to whoever is talking
var _look_at := Transform3D.IDENTITY
var quest: DivideQuest               ## the Jammed Gate (THE-368)
var guide: TownGuide                 ## the marks to where the quest wants him, and Firefly's hotter and colder
var _dark := false                   ## the gate is down and its jars aren't lit yet
var tune: DivideMusic                ## the song the two banks have half each of (THE-365)
var race: KartTown                   ## the kart race, its starter and the winner's flags (THE-357)


func _raise() -> void:
	await super()
	race = KartTown.new()
	race.town = self
	add_child(race)
	await _breath()
	if _peopled():
		folk = DivideFolk.new(self)
		folk.played.connect(race.talked)
		add_child(folk)
		while not folk.settled:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		quest = DivideQuest.new(self, folk)
		folk.quest = quest
		add_child(quest)
		await _breath()
		folk.played.connect(func(_id: String) -> void: quest.keep())
		_as_he_left_it()
		tune = DivideMusic.new(self)
		add_child(tune)
		guide = TownGuide.new(self, folk, quest)
		add_child(guide)


## The gate and the water as the quest has them, with no words about it.
func _as_he_left_it() -> void:
	var words := _said.text
	if quest.done:
		ground.freed = true
		_set_gate(1.0)
		if quest.sign_said != "":
			folk._true_sign(quest.sign_said)
	folk.flooded = folk.flooded or quest.flooded
	folk.bridge_moved()
	if quest.tad.evening():   # they were stood before the bridge was down under them
		quest.tad.cousins_wait()
	folk.posy.stand()
	folk.cave.stand()
	set_tide(ground.tide, true)
	say(words)
	_said_t = 10.0


## Whether its people are out. The crowd test (busy_town_test.gd) brings its own.
func _peopled() -> bool:
	return true


## Tad's garage is shut until he has met Pip and flown back to it (KartTown).
func tad_home() -> bool:
	return quest == null or quest.tad.out and quest.tad.heard("dv_tad_measure")


## Has the light gone? His garage looks out on it (KartTown).
func is_evening() -> bool:
	return quest != null and quest.tad.dusk.look != "day"


func tad_not_yet() -> Array[String]:
	return quest.tad.not_yet() if quest != null else [] as Array[String]


func _near() -> String:
	if folk != null and folk.cave.waiting_at(_bench()):   # the moles are stood round it
		return "bench"
	if folk != null and not folk.near(pip.position, true).is_empty():
		return "folk"
	if quest != null and quest.near(pip.position) != "":
		return "quest"
	if race != null and race.near(Vector2(pip.position.x, pip.position.z)):
		return "race"
	if race != null and race.near_garage(pip.position):
		return "garage"
	if folk != null and _bench() != Vector3.INF:
		return "bench"
	var here := super()
	if here == "ferry" and folk != null:
		# somebody or something by a landing is still talked to or read: the press that meant them took him across the water
		if not folk.words_near(pip.position).is_empty():
			return "words"
		if not folk.door_near(pip.position).is_empty():
			return "door"
		if not folk.near(pip.position).is_empty():
			return "stranger"
	if here in ["tide", "gate"] and folk != null:
		if not folk.words_near(pip.position).is_empty():
			return "words"
		if not folk.door_near(pip.position).is_empty():
			return "door"
		if not folk.near(pip.position).is_empty():
			return "stranger"
		if _at_jammed_gate():
			return "jammed"
		# the water and the gate are the winch house's business, not a word anywhere's
		return "again" if quest.begun() and Vector2(pip.position.x, pip.position.z).distance_to(_first_step()) < 4.0 else ""
	return here


## The bench Pip is stood by, or INF.
func _bench() -> Vector3:
	for b: Vector3 in dressing.benches:
		if pip.position.distance_to(b) < 2.0:
			return b
	return Vector3.INF


## Up on the bench with his feet swinging, and a word with Firefly while he looks at it all.
func _sit() -> void:
	var seat := _bench()
	if seat == Vector3.INF or folk.talking:
		return
	folk.talking = true
	folk.hush()
	var stood := pip.position
	var pose := quest.tad.rest.pose
	var view := Vector2(TownDressing.BENCH_VIEW.x - seat.x, TownDressing.BENCH_VIEW.y - seat.z).normalized()
	pip.position = seat + Vector3(view.x, 0.0, view.y) * BENCH_EDGE
	pip.look.rotation.y = atan2(view.x, view.y)
	pose.seat = BENCH_HIGH / KartPip.SIZE
	var out := Vector3(view.x, 0.0, view.y)
	var side := out.cross(Vector3.UP)
	folk.cinematic = true
	folk.firefly_at = seat + side * 0.85 + Vector3.UP * 0.85   # she settles beside him, and stays through every angle
	folk.firefly.watches = Vector3(TownDressing.BENCH_VIEW.x, seat.y, TownDressing.BENCH_VIEW.y)   # the view, not the camera behind her
	folk.view = [seat + out * 4.2 + side * 2.6 + Vector3.UP * 2.0, seat + Vector3.UP * 0.9]
	var kick: Tween
	if folk.quick:
		pose.perch = 1.0
	else:
		create_tween().tween_property(pose, "perch", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		kick = create_tween().set_loops()
		kick.tween_property(pose, "swing", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		kick.tween_property(pose, "swing", -1.0, 0.7).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.9).timeout
	var talk := "cave_view" if folk.cave.waiting_at(seat) else folk.next_talk("dv_bench")
	var shots: Array = BENCH_SHOTS.get(talk, [])
	var her := folk.firefly_at
	var him := pip.position
	var turn := Basis(side, Vector3.UP, out)   # x toward her, z toward the view
	await folk.play(talk, func(i: int, _t: String) -> void:
		if i < shots.size():
			if shots[i] == "tower":   # the bell tower, from over his head
				folk.view = _tower_view(him)
			else:
				var shot: Array = BENCH_ANGLES[shots[i]]
				var from: Vector3 = her if shot[0] == "her" else him
				folk.view = [from + turn * (shot[1] as Vector3), from + turn * (shot[2] as Vector3)]
			_look_at = Transform3D(Basis.IDENTITY, folk.view[0]).looking_at(folk.view[1], Vector3.UP))   # a cut, not a swoop through him
	if kick != null:
		kick.kill()
		var up := create_tween()
		up.tween_property(pose, "perch", 0.0, 0.35)
		await up.finished
	pose.perch = 0.0
	pose.swing = 0.0
	pip.position = stood
	folk.firefly_at = Vector3.INF
	folk.firefly.watches = Vector3.INF
	folk.cinematic = false
	folk.view = []
	folk.talking = false
	quest.keep()


## Under one of the raised leaves, with the gate still jammed.
func _at_jammed_gate() -> bool:
	var at := Vector2(pip.position.x, pip.position.z)
	return not ground.freed and pip.position.y < TownGround.LAND + 2.0 and _hinges.any(func(h: Dictionary) -> bool: return at.distance_to(h["foot"]) < 6.0)


func _offer(near: String) -> String:
	if near == "jammed":
		return "look at the gate"
	if near == "bench":
		return "sit on the bench"
	if near == "quest":
		return quest.offer(quest.near(pip.position))
	return {"": "", "again": "start again", "race": "the kart race", "garage": "Tad's garage", "folk": "talk", "stranger": "talk", "door": "knock", "words": "read"}.get(near, "") if near in ["", "again", "race", "garage", "folk", "stranger", "door", "words"] else super(near)


func _use() -> void:
	match _near():
		"": pass
		"jammed": say("That needs a stronger fart. Ask Mr Tolliver about the soup." if quest.wants_soup() else "Only the murk is left on the hinges. Fart on it." if quest.held else "Jammed fast, with purple murk round both hinges. The winch house works it.")
		"quest": quest.use(quest.near(pip.position))
		"bench": _sit()
		"again": quest.start_again()
		"race": race.ask()
		"garage": race.open_garage()
		"folk": folk.talk(folk.near(pip.position, true))
		"stranger": folk.talk(folk.near(pip.position))
		"words": folk.read_out(folk.words_near(pip.position))
		"door": folk.knock(folk.door_near(pip.position))
		_: super()


func step(dir: Vector2, delta: float) -> void:
	super(folk.round_them(dir, pip.position) if folk != null else dir, delta)


func _physics_process(delta: float) -> void:
	if folk == null or held:
		super(delta)
		return
	if folk.talking or folk._farting:   # he stands still, and the water doesn't
		if folk.talking and not folk.walking_him and _gait != "pip_idle":
			_gait = "pip_idle"
			_anim.speed_scale = 1.0
			_anim.play("pip_idle")
		_tide_tick(delta)
		return
	super(delta)
	if _auto or _riding or held:
		return
	if Input.is_action_just_pressed("fart"):
		var frees := quest.can_free(pip.position)
		var strong := quest.stinks
		folk.freeing = frees
		await folk.let_fart()
		folk.freeing = false
		if frees and is_inside_tree():
			if strong:
				quest.free_it()
			else:
				quest.wobble()
	elif not folk.watch(pip.position):
		quest.watch(pip.position)


## The levers have moved it, or a race has: while the quest needs the water somewhere, there it goes.
func _tide_level() -> float:
	return DivideQuest.STUCK if ground.tide == "mid" and quest != null and quest.stuck() else float(TownGround.LEVELS[ground.tide])


func _hint_words() -> String:
	var here := _near()
	return super() if folk == null or here != "" else TIDE_WORDS[ground.tide]


func _ride() -> void:
	if quest != null and quest.dilly_owes():
		await quest.dilly_owns_up()
	else:
		await super()


func _under_way() -> void:
	if quest != null:
		quest.about_susan(_boat)


func _ride_pace(t: float) -> float:
	return quest.ride_pace(t) if quest != null else 1.0


func _process(delta: float) -> void:
	super(delta)
	if folk == null:
		return
	folk.tick(delta, cam, pip.position)
	if folk.talking:
		_hint.text = ""
	elif not held:
		_hint.text += "    ·    Fart"


## While somebody talks the camera goes to them, and comes back after.
func _follow(delta: float, now := false) -> void:
	super(delta, now)
	if folk == null:
		return
	if _cards_up == folk.talking:   # no names hanging in the air behind a scene
		_cards_up = not folk.talking
		get_tree().call_group(TownDressing.CARDS, "set_visible", _cards_up)
	if folk.film.size() == 2:
		cam.transform = folk.film[0]
		cam.fov = folk.film[1]
		_look_in = 0.0
		return
	if not held:
		cam.fov = FOV
	if folk.view.size() == 2:
		var want := Transform3D(Basis.IDENTITY, folk.view[0]).looking_at(folk.view[1], Vector3.UP)
		if _look_in > 0.99 and _look_at.origin.distance_to(want.origin) > 12.0:   # too far to fly: a cut
			_look_at = want
		_look_at = want if _look_in <= 0.0 else _look_at.interpolate_with(want, minf(1.0, delta * 5.0))
	_look_in = move_toward(_look_in, 1.0 if folk.view.size() == 2 and not now else 0.0, delta * 2.2)
	if now:
		_look_in = 0.0
	if _look_in > 0.0:
		if folk.view.size() == 2 and _look_at.origin.distance_to(cam.position) > 25.0:
			_look_in = 1.0
		elif folk.view.is_empty() and _look_at.origin.distance_to(cam.position) > 25.0:
			_look_in = 0.0
			return
		cam.transform = cam.transform.interpolate_with(_look_at, smoothstep(0.0, 1.0, _look_in))


## A talk or a scene has faces near the top of the picture.
func _blurred() -> bool:
	return super() and (folk == null or folk.view.is_empty() and folk.film.is_empty())


## Where the camera stands and what it looks at, to see the bell tower over his head: to one side, or a cypress is in the way.
func _tower_view(him: Vector3) -> Array:
	var quay := _bell_tower()
	var back := ((him - Vector3(quay.x, 0, quay.y)) * Vector3(1, 0, 1)).normalized()
	return [him + back * 5.0 + back.cross(Vector3.DOWN) * 5.0 + Vector3.UP * 3.0, Vector3(quay.x, him.y + 32.0, quay.y)]


func free_gate(on: bool) -> void:
	super(on)
	if folk != null:
		folk.bridge_moved()


func set_tide(to: String, at_once := false) -> void:
	super(tide_wanted(to), at_once)
	if folk != null and not held:
		folk.tide_moved()


func tide_wanted(now: String) -> String:
	return quest.tide() if quest != null and not folk.away and quest.tide() != "" else now


## Tad's evening belongs to this district: it is dusk here and nowhere else.
func kept_in() -> String:
	return "It's getting dark. Not tonight." if quest != null and quest.tad.evening() else ""


func at_ease() -> bool:
	return super() and folk != null and not folk.talking and not folk._farting and not folk.away and race.building == null


func wake(from: Dictionary) -> void:
	super(from)
	folk.firefly.visible = true
	folk.firefly.jump_to(pip.look.global_position + Vector3(0.7, 1.6, 0.4))


func fall_asleep() -> void:
	quest.keep()
	folk.firefly.visible = false   # she goes where he goes
	super()


## `--check=folk`: the people. `--check=quest`: the Jammed Gate, in several orders. `--check=shop`: Posy's cart, the shelf and being paid. `--check=cave`: Wilf, Enid and the digs. The roads and the rest are grey_town.gd's.
func _check(only := "") -> void:
	if only == "quest":
		await _settle()
		folk.quick = true
		folk.hurry()
		await quest.check(_ok)
		print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
		get_tree().quit(1 if _bad > 0 else 0)
		return
	if only == "shop":
		await _settle()
		folk.hurry()
		await folk.posy.check(_ok)
		await DivideGearCheck.run(self, _ok)
		print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
		get_tree().quit(1 if _bad > 0 else 0)
		return
	if only == "trouble":
		await _settle()
		folk.hurry()
		await folk.trouble.check(_ok)
		await guide.check(_ok)
		print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
		get_tree().quit(1 if _bad > 0 else 0)
		return
	if only == "cave":
		await _settle()
		folk.hurry()
		await folk.cave.check(_ok)
		print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
		get_tree().quit(1 if _bad > 0 else 0)
		return
	if only != "folk":
		await super(only)
		return
	await _settle()
	ground.freed = false
	set_tide("mid", true)
	await _settle()
	folk.quick = true
	await folk.check(_ok, _flood(_first_step())["dist"])
	# the race clears the streets, and they come back
	ground.freed = false
	bridge_was(false)
	race_day(true)
	_ok(folk.folk.all(func(n: Dictionary) -> bool: return not (n["body"] as Node3D).is_visible_in_tree()) and folk.near(folk.who("tolliver")["pos"]).is_empty()
			and folk.door_near(_houses.doors[0]["at"] + Vector3(_houses.doors[0]["out"].x, 0, _houses.doors[0]["out"].y)).is_empty(), "on race day nobody is out, and no door answers")
	race_day(false)
	folk.tick(0.1, cam, pip.position)
	_ok(folk.who("tolliver")["body"].get_parent().visible, "and afterwards they are back")
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func bridge_was(on: bool) -> void:
	ground.freed = on
	folk.bridge_moved()


func _ferry_moves(off: bool) -> void:
	if folk != null:
		folk.ferry_moves(off, _boat, _berth)


func race_day(on: bool) -> void:
	if folk != null:
		folk.race_day(on)
		quest.race_day(on)


func _earth() -> Array[String]:
	return ["Drain Head"]


func _house_rules() -> Dictionary:
	return {"homes": {"tenement": WEST, "longhouse": EAST, "warren": EAST}, "blocks": 3}


func _dressing_rules() -> Dictionary:
	var keep: Array[Vector3] = []
	for h in _find_hinges():
		for q: Vector2 in [h["post"], h["foot"]]:
			keep.append(Vector3(q.x, q.y, 13.0))   # nothing grows in front of the landmark
	var ferry: PackedVector2Array = ground.way("ferry")["line"]
	for e: Vector2 in [ferry[0], ferry[-1]]:
		keep.append(Vector3(e.x, e.y, 5.0))
	keep.append(Vector3(DivideFolk.POSY_AT.x, DivideFolk.POSY_AT.y, 5.5))
	for stall: Array in DivideFolk.STALLS.values():
		keep.append(Vector3(stall[0].x, stall[0].y, 4.5))
	return {"lap": LAP, "keep": keep, "broad": ["w14"]}   # the Mud Cut: a race may want it wider (THE-357)


func _stand_houses() -> PlankHouses:
	var kit := super()
	for h in _hinges:
		ground._add_house(h["post"], 1.9, 1.9, 0.0, 9.0, "")
	KartHut.plot(ground, KartTown.garage("divide"))
	PosyCart.plot(ground, DivideFolk.POSY_AT, DivideFolk.POSY_FACES)
	for stall: Array in DivideFolk.STALLS.values():
		GearStall.plot(ground, stall[0], stall[1])
	_strew(kit)
	return kit


## Rock down off the Broken Bluff, shingle by the water, and scrub wherever nobody has built.
func _scatter() -> Dictionary:
	return {"outcrops": 7.0, "boulders": 22.0, "stones": 30.0, "gravel": 19.0, "bushes": 46.0, "gorse": 14.0, "scrub": 18.0, "ferns": 14.0, "flowers": 10.0, "driftwood": 5.0}


## Off the causeway onto the grass, for Tad's garage and Posy's cart.
func _rail_gaps() -> PackedVector3Array:
	return PackedVector3Array([Vector3(30.5, 222.3, 3.2)])


## Where the gate's two halves are hinged: the last dry spot on each side of the harbour mouth.
func _find_hinges() -> Array[Dictionary]:
	if not _hinges.is_empty():
		return _hinges
	var w := _freed_way()
	var ways: PlankWays = PlankWays.new(ground, {})
	var long: float = w["at"][-1]
	var wet := PackedFloat32Array()
	var s := 0.0
	while s < long:
		if ground.water_at(ways._along(w, s)["p"]) > 0.0:
			wet.append(s)
		s += 0.25
	var ends := [wet[0] - 0.6, wet[-1] + 0.6]
	var mid: Vector2 = ways._along(w, (float(ends[0]) + float(ends[1])) * 0.5)["p"]
	for i in 2:
		var here: Dictionary = ways._along(w, ends[i])
		var foot: Vector2 = here["p"]
		var dir := (mid - foot).normalized()
		var sea := Vector2(0, 1)   # the posts stand on the open-water side, clear of the winch house
		sea = (sea - dir * sea.dot(dir)).normalized()
		_hinges.append({"foot": foot, "dir": dir, "sea": sea, "post": foot - dir * 1.2 + sea * POST_OUT, "y": float(here["y"]), "big": foot.distance_to(mid) / LEAF, "at": ends[i]})
	return _hinges


# --- The Jammed Gate ----------------------------------------------------------------------------------------------------------------------------

func _dress_way(mi: MeshInstance3D, w: Dictionary) -> void:
	super(mi, w)
	if w["open"] == "freed":   # what he walks on is there once it is down; what he sees is the gate itself
		mi.mesh = ArrayMesh.new()


## The foot of the warren's top stair has an open outer corner, and he could walk off it sideways.
func _rail_warren() -> void:
	for c in _houses.climbs:
		if c["model"] == "warren":
			var trail: PackedVector3Array = c["trail"]
			var on := ((trail[13] - trail[12]) * Vector3(1, 0, 1)).normalized()   # 12 is the landing below that stair, 13 its head
			var out := Vector3(-on.z, 0.0, on.x) * 0.3
			var a := trail[12] + out + on * 0.5 + Vector3.DOWN * 0.3
			var b := trail[12] + out + on * 2.4 + Vector3.DOWN * 0.3
			var up := Vector3.UP * 2.2
			_fence(PackedVector3Array([a, b, b + up, a, b + up, a + up]))


func _build_gate() -> void:
	_rail_warren()
	_gate = Node3D.new()
	add_child(_gate)
	var w := _freed_way()
	_unlit = _houses.paint("grey").duplicate()
	_unlit.set_shader_parameter("wash", Vector3(0.30, 0.42, 0.50))
	for i in 2:
		var h := _hinges[i]
		# the raised leaf stops him at its hinge, not where the river does
		var across := Vector2(-(h["dir"] as Vector2).y, (h["dir"] as Vector2).x) * (float(w["w"]) * 0.5 + 0.4)
		var on: Vector2 = (h["foot"] as Vector2) - (h["dir"] as Vector2) * 0.7
		var a := Vector3(on.x - across.x, float(h["y"]) - 1.0, on.y - across.y)
		var b := Vector3(on.x + across.x, float(h["y"]) - 1.0, on.y + across.y)
		var up := Vector3.UP * 4.0
		var bar := _fence(PackedVector3Array([a, b, b + up, a, b + up, a + up]))
		h["bar"] = bar
		bar.disabled = ground.freed
		_wood(_gate, _boards.boards(w, 0.0, h["at"]) if i == 0 else _boards.boards(w, h["at"]))
		var dir: Vector2 = h["dir"]
		var foot := Node3D.new()
		foot.position = Vector3(h["foot"].x, float(h["y"]) + TownGround.LIFT, h["foot"].y)
		foot.rotation.y = -dir.angle()
		_gate.add_child(foot)
		var swing := Node3D.new()
		foot.add_child(swing)
		h["swing"] = swing
		var leaf := _houses.stand("gate_leaf", "grey", Vector3.ZERO)
		leaf.reparent(swing, false)
		leaf.scale = Vector3(h["big"], 1, 1)
		_hang_jars(swing, h["big"])
		var post: Vector2 = h["post"]
		var sea: Vector2 = h["sea"]
		var stood := _houses.stand("gate_post", "grey", Vector3(post.x, ground.height(post), post.y), sea.angle() * -1.0 + PI, 1.15)
		h["arm"] = stood.transform * Vector3(4.2, 18.0, 0)
		var ropes: Array[MeshInstance3D] = []
		for k in 2:
			var rope := MeshInstance3D.new()
			rope.mesh = BoxMesh.new()
			(rope.mesh as BoxMesh).size = Vector3(0.12, 0.12, 1.0)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("a8854f")
			m.roughness = 1.0
			rope.material_override = m
			_gate.add_child(rope)
			ropes.append(rope)
		h["ropes"] = ropes
		if i == 0:   # the great wheel hangs on the Landing's post, facing the town
			var at := post - sea * 1.6
			_wheel = _houses.stand("gate_wheel", "grey", Vector3(at.x, ground.height(post) + 6.4, at.y), -dir.angle() + (0.0 if dir.angle() < PI * 0.5 else PI), 1.0)
	var s := float(_hinges[0]["at"]) + 3.4
	while s < float(_hinges[1]["at"]) - 2.0:
		var here: Dictionary = _boards._along(w, s)
		_houses.stand("weir", "grey", Vector3(here["p"].x, 0.0, here["p"].y), -(here["dir"] as Vector2).angle())
		s += 6.0
	_build_murk()
	_set_gate(1.0 if ground.freed else 0.0)


## Jars along both rails, dull until it is down, and then a string of lights over the water. Each half keeps three sets of six pairs: dull
## glass, lit glass and glows. The last two are in order across the bridge and the dull ones against it, so showing the first few of each
## lights the pairs one after another from one bank to the other.
func _hang_jars(swing: Node3D, big: float) -> void:
	var glow := PlankHouses.halo()
	var far := not _jars.is_empty()   # the second half, which is crossed from its tip back to its hinge
	var half: Array[MultiMeshInstance3D] = []
	for part in 3:   # dull, lit, glow
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = glow if part == 2 else _houses.mesh("jar_lamp")
		mm.instance_count = 12
		for i in 12:
			var pair := 5 - i / 2 if far else i / 2
			var x := (1.6 + pair * (LEAF - 3.0) / 5.0) * big
			var at := Vector3(x, 1.72 + 0.7 * sin(minf(x / LEAF / big, 1.0) * PI * 0.5), (5.05 if i % 2 == 0 else -5.05))
			mm.set_instance_transform(11 - i if part == 0 else i,
					Transform3D(Basis().scaled(Vector3.ONE * (1.0 if part == 2 else 1.9)), at + Vector3.DOWN * (0.45 if part == 2 else 0.0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part == 0:
			mmi.material_override = _unlit
		swing.add_child(mmi)
		half.append(mmi)
	_jars.append(half)


## Lights the first `steps` pairs of jars, counting across the bridge (12 is all of them).
func _show_jars(steps: int) -> void:
	for h in _jars.size():
		var half: Array[MultiMeshInstance3D] = _jars[h]
		var lit := clampi(steps - h * 6, 0, 6) * 2
		half[0].multimesh.visible_instance_count = 12 - lit
		for part in [1, 2]:
			half[part].multimesh.visible_instance_count = lit
			if lit > 0:
				half[part].material_override = _houses.paint("grey") if part == 1 else null


## What has jammed it: murk, grown over both hinges. The quest farts it off; here it goes when the gate does.
func _build_murk() -> void:
	_murk = Node3D.new()
	_gate.add_child(_murk)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode specular_disabled;
varying float deep;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX *= 1.0 + 0.10 * sin(TIME * 1.3 + at.x * 3.0 + VERTEX.y * 4.0);
	deep = NORMAL.y;
}
void fragment() {
	ALBEDO = mix(vec3(0.045, 0.012, 0.075), vec3(0.24, 0.07, 0.36), smoothstep(-0.2, 0.9, deep));
	EMISSION = vec3(0.10, 0.02, 0.18) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
}
"""
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for h in _hinges:
		for i in 16:
			var side := rng.randf_range(-4.6, 4.6)
			var r := rng.randf_range(0.35, 0.95)
			var p: Vector2 = h["foot"] + (h["sea"] as Vector2) * side + (h["dir"] as Vector2) * rng.randf_range(0.0, 1.6)
			var ball := MeshInstance3D.new()
			ball.mesh = SphereMesh.new()
			(ball.mesh as SphereMesh).radius = r
			(ball.mesh as SphereMesh).height = r * 1.7
			(ball.mesh as SphereMesh).radial_segments = 10
			(ball.mesh as SphereMesh).rings = 6
			ball.material_override = m
			ball.position = Vector3(p.x, float(h["y"]) + rng.randf_range(-0.3, 0.7), p.y)
			_murk.add_child(ball)


func _show_gate() -> void:
	if _wheel == null:
		return
	for h in _hinges:
		(h["bar"] as CollisionShape3D).set_deferred("disabled", ground.freed)
	var want := 1.0 if ground.freed else 0.0
	if is_equal_approx(_down, want) or _riding:
		return
	if _auto:
		_set_gate(want)
		return
	_riding = true   # he stands and watches it go
	_anim.play("pip_idle")
	_gait = "pip_idle"
	var t := create_tween()
	t.tween_method(_set_gate, _down, want, FALL).set_trans(Tween.TRANS_BOUNCE if want > 0.5 else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void: _riding = false)


## The murk comes away in one long ribbon and is gone over the sea.
func murk_blows_off(secs: float) -> void:
	if _auto:
		return
	for i in _murk.get_child_count():
		var ball := _murk.get_child(i) as Node3D
		var sea: Vector2 = _hinges[i * 2 / _murk.get_child_count()]["sea"]
		var t := ball.create_tween()
		t.tween_interval(secs * 0.5 * (i % 16) / 16.0)
		t.tween_property(ball, "position", ball.position + Vector3(sea.x * 9.0, 4.0 + 0.8 * sin(i * 1.1), sea.y * 9.0), secs * 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(ball, "position", ball.position + Vector3(sea.x * 60.0, 13.0, sea.y * 60.0), secs * 0.6)
		t.parallel().tween_property(ball, "scale", Vector3.ONE * 0.05, secs * 0.6).set_ease(Tween.EASE_IN)


## All along the bridge, one pair of jars after another, from one bank to the other. It waits for the gate to finish falling.
func light_up(secs: float) -> void:
	_dark = false
	if _auto:
		_set_gate(_down)
		return
	_lit_steps = 0
	_set_gate(_down)
	while _riding:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	create_tween().tween_method(func(v: float) -> void:
		_lit_steps = ceili(v)
		_show_jars(_lit_steps), 0.0, 12.0, secs)


## The gate, from jammed (0) to flat (1), with its ropes, its wheel and its lights.
func _set_gate(t: float) -> void:
	_down = t
	for i in 2:
		var h := _hinges[i]
		var swing: Node3D = h["swing"]
		swing.rotation = Vector3((0.035 if i == 0 else -0.05) * (1.0 - t), 0, float(STUCK[i]) * (1.0 - t))
		for k in 2:
			var tip := swing.global_transform * Vector3((LEAF - 0.6) * float(h["big"]), 1.2, 4.6 * (1.0 if k == 0 else -1.0))
			var arm: Vector3 = h["arm"]
			var rope: MeshInstance3D = h["ropes"][k]
			rope.global_transform = Transform3D(Basis.looking_at(tip - arm, Vector3.UP).scaled_local(Vector3(1, 1, arm.distance_to(tip))), (arm + tip) * 0.5)
	_wheel.rotation.z = -t * 5.0
	_show_jars(_lit_steps if t > 0.97 and not _dark else 0)
	_murk.visible = t < 0.05
