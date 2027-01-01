class_name DivideCave
extends Node3D
## The Short Way Through (THE-437, docs/recipes/divide-cave.md): Wilf in the middle of the cave with his ear to the rock, the tapping in it, the three
## digs (DigGame), and the two of them up at the lookout afterwards, where Pip tells them the view. How far it has got is only which of the talks
## have been heard, so whatever keeps those keeps this.

const LINES := "res://lines/cave.txt"
const QUEST := "divide_dig"
const WILF := {"creature": "old_mole", "height": 0.98, "outfit": "miner"}
const ENID := {"creature": "old_mole", "height": 0.86, "hue": 0.03, "bright": 1.18, "outfit": "miner_red"}
const MIDDLE := Vector2(171, 6.6)        ## of the cave, about
const FOUND: Array[String] = ["cave_flask", "cave_sandwich", "cave_found"]   ## what he comes back with from each dig
const PAYS := 20
const AHEAD := 0.12   ## seconds into the moles' idle, where the head points the way the body does
const TAPS := 2.6                        ## seconds between them, in the cave
const HEARD_FROM := 15.0

var town: Node3D
var folk: DivideFolk
var game: DigGame
var _wall := Vector3.ZERO                ## where he has got his ear
var _spot := Vector3.ZERO
var _in := Vector3.ZERO                  ## from the wall into the cave
var _bench := Vector3.ZERO
var _tap := AudioStreamPlayer3D.new()
var _next := 1.0
var _knocks := 0


func _init(for_town: Node3D, for_folk: DivideFolk) -> void:
	town = for_town
	folk = for_folk
	name = "DivideCave"


func _ready() -> void:
	for rock in folk.ground.rocks:
		if not rock.cave.is_empty() and rock.inside(MIDDLE) > 0.0:
			_find_the_wall(rock)
	_tap.bus = GameSettings.bus("Effects")
	add_child(_tap)
	_tap.stream = preload("res://assets/audio/rooms/knock.ogg")
	_tap.unit_size = 5.0
	_tap.max_distance = 40.0
	_tap.position = _wall + Vector3.UP * 0.9
	var lamp := OmniLight3D.new()   # the one on his hat, which he can be found by
	lamp.light_color = Color("ffdf9a")
	lamp.light_energy = 1.6
	lamp.omni_range = 5.5
	lamp.position = _spot + _in * 1.5 + Vector3.UP * 1.9
	add_child(lamp)


func _find_the_wall(rock: TownRock) -> void:
	var out := Vector2.UP   # north, away from the way through
	var p := MIDDLE
	while rock.hollow(p).x > 0.0:
		p += out * 0.05
	var stand := p - out * 0.62
	_wall = Vector3(p.x, rock.hollow(p).y, p.y)
	_spot = Vector3(stand.x, folk.ground.stand(stand, 0.0), stand.y)
	_in = Vector3(-out.x, 0, -out.y)


func add_them() -> void:
	folk.person("wilf", WILF, [_stop(_spot, _wall)])
	await town.call("_breath")
	folk.person("enid", ENID, [_stop(_spot, _wall)])
	folk.trouble.add("wilf", "cave_shouts", func() -> bool: return folk.heard.has("cave_wilf"), met, QUEST, false)
	stand()


static func _stop(at: Vector3, look: Vector3, clip := TownFolk.STAND) -> Dictionary:
	return {"at": at, "turn": atan2(look.x - at.x, look.z - at.z), "clip": clip, "secs": 30.0}


## How many digs are done.
func dug() -> int:
	var n := 0
	while n < FOUND.size() and folk.heard.has(FOUND[n]):
		n += 1
	return n


func met() -> bool:
	return dug() == FOUND.size()


func seen_it() -> bool:
	return folk.heard.has("cave_view")


## Is the bench there theirs just now?
func waiting_at(seat: Vector3) -> bool:
	return met() and not seen_it() and seat.distance_to(bench()) < 1.0


## The one on top of the cliff.
func bench() -> Vector3:
	if _bench == Vector3.ZERO:
		var best := INF
		for b: Vector3 in (town.get("dressing") as TownDressing).benches:
			var d := Vector2(b.x, b.z).distance_to(Vector2(186, 10)) - b.y * 5.0
			if d < best:
				best = d
				_bench = b
	return _bench


## Both of them where they are now.
func stand() -> void:
	if not met():
		_put("wilf", _stop(_spot, _wall))
		_put("enid", _stop(_spot, _wall))
		folk.who("enid")["gone"] = true
		(folk.who("enid")["body"] as Node3D).visible = false
		return
	var seat := bench()
	var view := Vector3(TownDressing.BENCH_VIEW.x - seat.x, 0, TownDressing.BENCH_VIEW.y - seat.z).normalized()
	var side := view.cross(Vector3.UP)
	var i := 0
	var spots: Array[Vector3] = []
	for id: String in ["enid", "wilf"]:
		var at := seat - side * (1.25 + 0.72 * i) + view * 0.35
		at.y = folk.ground.stand(Vector2(at.x, at.z), INF)
		spots.append(at)
		i += 1
	i = 0
	for id: String in ["enid", "wilf"]:
		folk.who(id).erase("gone")
		# turned to each other, not the view: "that's love" (the user, 2027-01-01)
		_put(id, _stop(spots[i], spots[1 - i] + view * 0.25))
		i += 1


func _put(id: String, s: Dictionary) -> void:
	var n := folk.who(id)
	n["stops"] = [s] as Array[Dictionary]
	n["stop"] = 0
	n["turn"] = s["turn"]
	n["clip"] = s["clip"]
	n["on"] = ""
	n["pos"] = s["at"]
	n["path"] = PackedVector3Array([s["at"]])
	n["until"] = INF
	(n["body"] as Node3D).position = s["at"]
	(n["body"] as Node3D).rotation.y = s["turn"]


# --- Talking to them -----------------------------------------------------------------------------------------------------------------------

func next_talk(id: String) -> String:
	if not met():
		return "cave_wilf_again" if folk.heard.has("cave_wilf") else "cave_wilf"
	if not seen_it():
		return "cave_wait"
	if not folk.heard.has("cave_enid_pays"):
		return "cave_enid_pays"
	return folk.next_talk("cave_" + id, "cave_%s_1" % id)


func talk(n: Dictionary) -> void:
	var id := next_talk(n["id"])
	if not met():
		var ear := func(i: int, _t: String) -> void:   # to the rock, until Pip has something to say
			if i < 4 or i == 11:
				n.erase("faces")
			else:
				n["faces"] = folk._pip
		if await folk.ask(id, "Dig", "Not now", ear if id == "cave_wilf" else Callable()):
			dig.call_deferred()
		return
	await folk.play(id)
	if id == "cave_enid_pays":
		folk.paid(PAYS)


## Down he goes for the next of her things.
func dig() -> void:
	if game != null or met():
		return
	var which := dug()
	QuestLog.start(QUEST)
	if folk.quick:
		await _back(which, int(DigRules.bot(which)["got"]))
		return
	GameState.flags.erase("skipped_divide_dig")
	game = DigGame.new(town, folk, which)
	add_child(game)
	game.over.connect(func(got: int) -> void:
		game.queue_free()
		game = null
		if got >= 0 or GameState.get_flag("skipped_divide_dig") == true:   # "Skip this game" finds it too
			_back(which, maxi(got, 0)))


func _back(which: int, got: int) -> void:
	folk.talking = true
	var wilf := folk.who("wilf")
	var pip: TownWalker = town.get("pip")
	var by := _spot + _in * 1.15 + _in.cross(Vector3.UP) * 1.05
	pip.put(Vector3(by.x, _spot.y + 0.05, by.z))
	folk._turn_pip(wilf["pos"])
	wilf["faces"] = folk._pip
	if got > 0:
		folk.paid(got)
	if which == 2:
		await _meet(wilf)
	else:
		_two_of_them()
		if await folk.ask(FOUND[which], "Dig some more", "Have a breather"):
			dig.call_deferred()
	wilf.erase("faces")
	folk.view = []
	folk.talking = false
	(folk.quest as DivideQuest).keep()


## Pip and Wilf, from out in the cave.
func _two_of_them(near := 0.0) -> void:
	var side := _in.cross(Vector3.UP)
	folk.view = [_spot + _in * (4.0 - near) - side * 0.9 + Vector3.UP * 1.45, _spot + _in * 0.35 + side * 0.4 + Vector3.UP * 0.72] as Array[Vector3]


## Out she comes. Then up they both go, and that is the last the cave sees of them.
func _meet(wilf: Dictionary) -> void:
	var enid := folk.who("enid")
	var side := _in.cross(Vector3.UP)
	enid.erase("gone")
	_put("enid", _stop(_spot - side * 1.15 + _in * 0.1, _spot))
	(enid["body"] as Node3D).visible = true
	wilf["faces"] = enid["body"]
	enid["faces"] = wilf["body"]
	_two_of_them(0.3)
	var act := func(i: int, _t: String) -> void:
		match i:
			0: folk.view = [_spot + _in * 2.3 - side * 2.3 + Vector3.UP * 1.1, _spot - side * 1.0 + Vector3.UP * 0.7] as Array[Vector3]
			1: folk.view = [_spot + _in * 2.2 - side * 1.4 + Vector3.UP * 1.1, _spot + Vector3.UP * 0.75] as Array[Vector3]
			2: _two_of_them()
			5: folk.view = [_spot + _in * 2.4 - side * 4.4 + Vector3.UP * 1.6, _spot + side * 1.6 + _in * 0.7 + Vector3.UP * 0.8] as Array[Vector3]
	await folk.play("cave_found", act)
	var quest := folk.quest as DivideQuest
	await quest.fade(1.0, 0.4)
	quest._play("res://assets/audio/pokes/rustle.ogg", 0.8)
	enid.erase("faces")
	stand()
	folk.trouble.look()
	folk.view = []
	town.call("_follow", 1.0, true)
	await quest.fade(0.0, 0.5)


# --- The tapping ---------------------------------------------------------------------------------------------------------------------------

## The idle clip looks all round, which two moles who have just found each other wouldn't: once they are together it stays at
## the one moment where the head is to the front, and only breathes about it.
func _gaze() -> void:
	var enid := folk.who("enid")
	var together := not enid.is_empty() and not enid.has("gone")
	for id: String in ["enid", "wilf"]:
		var n := folk.who(id)
		if n.is_empty() or not n.get("body") is KitCreature:
			continue
		var body := n["body"] as KitCreature
		if not together:
			if body.clip_speed != 1.0:
				body.clip_speed = 1.0
		elif absf(body.clip_at() - AHEAD) > 0.08:
			body.play_clip("idle", 0.0, AHEAD, 0.0)
			body.show_now()
		else:
			body.clip_speed = 0.1 * sin(Time.get_ticks_msec() * 0.002)


func _process(delta: float) -> void:
	_gaze()
	if game != null or folk.quick or folk.away or folk.talking or met():
		return
	_next -= delta
	if _next > 0.0:
		return
	_knocks = (_knocks + 1) % 3   # tap, tap tap
	_next = TAPS if _knocks == 0 else 0.32 if _knocks == 2 else 0.9
	if (town.get("pip") as TownWalker).position.distance_to(_wall) < HEARD_FROM:
		_tap.pitch_scale = randf_range(1.05, 1.2)
		_tap.play()


# --- For the check --------------------------------------------------------------------------------------------------------------------------

func check(ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	for i in DigRules.DIGS.size():
		var bots := [DigRules.bot(i), DigRules.bot(i, false)]
		ok.call(bots.all(func(b: Dictionary) -> bool: return b["secs"] > 0.0), "dig %d can be dug, farting or not: %s" % [i + 1, bots])
	_check_rules(ok)
	var wilf := folk.who("wilf")
	ok.call(_spot.y < 9.0 and folk.ground.rocks.any(func(r: TownRock) -> bool: return r.hollow(Vector2(_spot.x, _spot.z)).x > 0.4), "Wilf is in the cave, not on top of it: %s" % _spot)
	pip.put(_spot + _in * 1.2 + Vector3.UP * 0.05)
	town.call("_follow", 1.0, true)
	folk.tick(0.1, town.get("cam"), pip.position)
	ok.call(folk.near(pip.position, true).get("id", "") == "wilf" and folk.who("enid").has("gone"), "he is there to talk to, and she isn't: %s from %s, seen %s" % [pip.position, wilf["pos"], (wilf["body"] as Node3D).visible])
	folk.quick = true
	var had := GameState.pebbles
	var said_before := folk.said.size()
	await folk.talk(wilf)
	await dig()
	var kept := func() -> void:   # as DivideQuest.keep does when it isn't a check
		GameState.towns[DivideQuest.KEY] = {"heard": folk.heard.duplicate()}
		QuestLog.refresh()
	kept.call()
	ok.call(QuestLog.is_active(QUEST) and QuestLog.is_step_done(QUEST, "flask") and dug() == 1, "one dig, and he has her flask")
	await dig()
	await dig()
	ok.call(met() and dug() == 3 and folk.said.slice(said_before).has("cave_found"), "three, and he has her")
	ok.call(GameState.pebbles > had, "he keeps the pebbles he dug up: %d" % (GameState.pebbles - had))
	ok.call(waiting_at(bench()) and (wilf["pos"] as Vector3).y > 15.0 and not folk.who("enid").has("gone"), "they are up at the lookout: %s" % wilf["pos"])
	pip.put(bench() + Vector3(0.4, 0.05, 0.4))
	await folk.talk(folk.who("enid"))
	ok.call(folk.said[-1] == "cave_wait", "they are waiting for him to sit")
	await town.call("_sit")
	kept.call()
	ok.call(seen_it() and QuestLog.is_done(QUEST), "he tells them the view, and that is it done")
	await town.call("_sit")
	ok.call(String(folk.said[-1]).begins_with("dv_bench"), "after that the bench is his and Firefly's again")
	for i in 5:
		await folk.talk(folk.who(["enid", "wilf"][i % 2]))
	ok.call(folk.said.slice(-5).has("cave_enid_pays") and folk.said.slice(-4).all(func(s: String) -> bool: return s.begins_with("cave_wilf_") or s.begins_with("cave_enid_")), "and they have more to say: %s" % ", ".join(folk.said.slice(-5)))
	(folk.quest as DivideQuest).forget()


## One of each thing that can happen down there.
func _check_rules(ok: Callable) -> void:
	var g := DigRules.new(0)
	var told := {}
	var run := func(secs: float, stick: Vector2, fart := false) -> void:
		for i in int(secs * 60.0):
			g.step(stick, fart and i == 0, 1.0 / 60.0)
		for e in g.events:
			told[e["what"]] = true
		g.events.clear()
	g.ends.clear()
	g.rocks = [{"at": Vector2(5, 3), "state": "still", "t": 0.0, "id": 0}]
	g.blobs = []
	g.open[Vector2i(5, 5)] = true
	g.pip = Vector2(5, 4)
	run.call(0.2, Vector2.ZERO)
	var held: bool = g.rocks[0]["state"] == "still"
	g.open[Vector2i(5, 4)] = true
	g.pip = Vector2(4, 4)
	g.open[Vector2i(4, 4)] = true
	run.call(0.1, Vector2.ZERO)
	g.pip = Vector2(1, 3)
	g.blobs = [{"at": Vector2(5, 5), "home": Vector2(5, 5), "state": "sit", "t": -99.0, "id": 0}]
	run.call(1.5, Vector2.ZERO)
	ok.call(held and told.has("shake") and told.has("squash") and g.blobs.is_empty(), "a rock waits while he is under it, then drops on whatever is below: %s %s %s" % [held, told.keys(), g.blobs])
	g.pip = Vector2(5, 7)
	g.open[Vector2i(5, 7)] = true
	g.rocks = [{"at": Vector2(5, 3), "state": "fall", "t": 0.0, "id": 1}]
	g.open[Vector2i(5, 6)] = true
	run.call(2.5, Vector2.ZERO)
	ok.call(g.bonks == 1 and g.pip == Vector2(g.start) and g.open.has(Vector2i(5, 7)), "on him too, and he is back where he came in with his tunnels as they were")
	g.blobs = [{"at": Vector2(3, 3), "home": Vector2(3, 3), "state": "sit", "t": 0.0, "id": 2}]
	g.open[Vector2i(3, 3)] = true
	g.heading = Vector2i.LEFT
	run.call(1.6, Vector2.ZERO, true)
	ok.call(told.has("swell") and told.has("pop") and g.blobs.is_empty() and g.bonks == 1, "a blob that breathes it goes pop before it gets to him")
	g.blobs = [{"at": Vector2(9, 5), "home": Vector2(9, 5), "state": "sit", "t": 0.0, "id": 3}]
	run.call(4.0, Vector2.ZERO)
	ok.call(g.blobs[0]["state"] == "seep", "one with no way to him comes through the earth")
