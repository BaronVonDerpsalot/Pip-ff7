class_name TownFolk
extends TownCrowd
## The people of a town from the map tool (THE-356, docs/recipes/town-folk.md): named folk with stops they go between and things to say, strangers with one
## line each, shut doors that answer a knock, and Pip's hellos and farts (NpcReact). A district is a script that extends this one, says who lives
## there and what they are doing, and picks what each says next (divide_folk.gd). TownCrowd does the walking and keeps it cheap.

signal played(id: String)    ## a conversation is over
signal farted(at: Vector2, near: int)   ## he let one go himself, with `near` of them close enough to be sick

const WORK := "res://lines/town_work.txt"   ## what the ones with jobs say about them, in any town
const TALK := 2.6            ## metres: near enough to talk to
const WANTED := 0.7          ## metres: of two standing close, whoever has the gold mark counts as this much nearer
const KNOCK := 1.7
const EARSHOT := 3.4         ## a stranger's line shows from here
const SAME_FLOOR := 1.5
const ELBOWS := 0.62         ## Pip keeps this far from the middle of anybody
const KEEP_MS := 25000       ## somebody he comes back to within this is still on the same line
const READ_MS := 900
const LINGER := 2.5          ## seconds a stranger's words stay up once there has been time to read them
const STAND := "idle"
const WOOD := Color("7d6248")
const FACE := 5.0            ## how fast somebody turns, radians a second or so
const CLOUD := preload("res://scripts/fart/fluid_fart_cloud.gd")

var wanted: Array[String] = []   ## who has a mark over them just now (TownGuide)
var town: Node3D             ## the scene (grey_town.gd)
var lines := ""              ## the file of conversations
var react := NpcReact.new()
var firefly: Firefly3D
var trouble: InTrouble             ## whoever here needs help, and calls out for it
var hiring := false               ## whoever is being made just now has a job
var work: TownWork                ## the strangers with jobs, once `set_to_work` has found them some
var cinematic := false             ## a scene is framing its own shots: the corner map stays out of them
var firefly_at := Vector3.INF        ## where a scene wants her to hover, instead of at his shoulder
var talking := false
var walking_him := false   ## a scene is walking Pip somewhere: he is not to be stood idle
var away := false            ## race day: nobody is out
var view: Array[Vector3] = []   ## where the camera stands and what it looks at, while somebody talks. Empty: it follows Pip
var to_read: Array[Dictionary] = []   ## signs worth stopping at: {at, talk}
var film: Array = []         ## [Transform3D, fov]: a scene that flies the camera itself. Empty: `view` decides
var alone := false           ## a close picture of somebody: Firefly keeps out of it
var heard := {}              ## conversation -> times
var puffed := false          ## the fart a talk is about to tell of has been seen already
var quick := false           ## for checks: conversations are looked up and counted, not shown
var remembers := false       ## for the wandering test player: what it does while `quick` is kept as in play (TownQuest.act)
var said: Array[String] = [] ## what has been played, in order
var _active_npcs: Array[Dictionary]
var _pip: Node3D
var _pip_sounds := PipSounds.new()
var _cloud: FluidFartCloud
var _knock := AudioStreamPlayer3D.new()
var _sets: Array[Dictionary] = []
var _line := Label3D.new()
var _speaking := {}          ## the stranger whose line is up
var _line_count := {}        ## a stranger's line -> when it was last read
var _clock := 0.0
var _cells := {}
var _farting := false
var _models: Array[Resource] = []   ## kept until everybody is made
var _shades := {}
var _turns := {}             ## who -> how far round their small talk is


func _init(for_town: Node3D) -> void:
	town = for_town
	super(town.get("ground"))
	name = "TownFolk"
	_active_npcs = folk


func _ready() -> void:
	_pip = (town.get("pip") as TownWalker).look
	react.setup(self)
	add_child(react)
	add_child(_pip_sounds)
	_cloud = CLOUD.new()
	add_child(_cloud)
	_knock.stream = preload("res://assets/audio/rooms/knock.ogg")
	add_child(_knock)
	_line = react._make_label()
	trouble = InTrouble.new(self)
	add_child(trouble)
	firefly = Firefly3D.new()
	add_child(firefly)
	firefly.jump_to(_pip.global_position + Vector3(0.7, 1.6, 0.4))
	firefly.settle()


# --- Who is here -----------------------------------------------------------------------------------------------------------------

## Their body as it looks before it is in the scene, and `dress` for what can only go on after.
static func body_for(who: Dictionary) -> KitCreature:
	var body := Tad.new() if who["creature"] == "tad" else KitCreature.new()
	body.creature = who["creature"]
	body.skin = who.get("skin", "")
	body.height = who.get("height", 1.0)
	body.width = who.get("width", 1.0)
	body.hue_turn = who.get("hue", 0.0)
	body.brightness = who.get("bright", 1.0)
	body.saturation = who.get("rich", 1.0)
	body.tint = who.get("tint", Color.WHITE)
	body.swirl_eyes = who.get("eyes", false)
	return body


static func dress(body: KitCreature, who: Dictionary) -> void:
	body.show_swirl(false)
	if who.has("outfit"):
		KitOutfit.wear(body, who["outfit"], who.get("colours"))


## Somebody with a name. `who`: {creature, skin, height, width, hue, bright, tint, outfit, eyes (built with the swirls ready)}; `stops`: [{at, turn, clip, secs, path}],
## the first is where they start. `path` is the way there from the stop before, for those who don't go along the ground.
func person(id: String, who: Dictionary, stops: Array[Dictionary]) -> Dictionary:
	var body := body_for(who)
	body.action = stops[0].get("clip", STAND)
	body.walking = true
	body.scale = Vector3.ONE * float(who.get("scale", SCALE))
	body.position = stops[0]["at"]
	body.rotation.y = stops[0].get("turn", 0.0)
	add_child(body)
	dress(body, who)
	TownEffects.edge(body)
	body.set_process(false)
	body._process(_rng.randf() * 3.0)
	var n := {"id": id, "story": id, "body": body, "stops": stops, "stop": 0, "until": float(stops[0].get("secs", 0.0)) * _rng.randf_range(0.5, 1.0), "path": PackedVector3Array([body.position]), "at": 0.0, "way": 1.0,
			"pace": 0.0, "since": 0.0, "clip": body.action, "on": body.action, "turn": body.rotation.y, "inked": true, "pos": body.position, "named": who.get("named", true)}
	folk.append(n)
	return n


func who(id: String) -> Dictionary:
	for n in folk:
		if n.get("id", "") == id:
			return n
	return {}


## Strangers keep clear of where the named ones stand.
func _free(p: Vector2) -> bool:
	if not super(p):
		return false
	for n in folk:
		if n.has("stops"):
			for s: Dictionary in n["stops"]:
				if Vector2(s["at"].x, s["at"].z).distance_to(p) < 1.8:
					return false
	return true


## Off to somewhere along `path`, then `clip` there, facing `turn`.
func send(n: Dictionary, path: PackedVector3Array, turn: float, clip := STAND, quickly := 1.0) -> void:
	n["path"] = path
	n["at"] = 0.0
	n["way"] = 1.0
	n["pace"] = WALK * quickly
	n["clip"] = "walk"
	n["then"] = clip
	n["turn"] = turn
	if path.size() < 2:
		_arrive(n)


func _arrive(n: Dictionary) -> void:
	n["pace"] = 0.0
	n["clip"] = n["then"]
	_show_clip(n, n["clip"])


## A way over paving from a to b, in metre steps round whatever is there. Straight, if there is none.
func route(a: Vector2, b: Vector2) -> PackedVector3Array:
	var from := Vector2i(a.round())
	var to := Vector2i(b.round())
	var open := [[0.0, from]]
	var cost := {from: 0.0}
	var back := {}
	var looked := 0
	while not open.is_empty() and looked < 6000:
		var best := 0
		for i in open.size():
			if open[i][0] < open[best][0]:
				best = i
		var c: Vector2i = open[best][1]
		open[best] = open[-1]
		open.pop_back()
		looked += 1
		if c == to:
			break
		for x in range(-1, 2):
			for z in range(-1, 2):
				var q := c + Vector2i(x, z)
				if q == c or (q != to and not _paved(q)):
					continue
				var g := float(cost[c]) + Vector2(x, z).length()
				if g < float(cost.get(q, INF)):
					cost[q] = g
					back[q] = c
					open.append([g + Vector2(q - to).length(), q])
	var spots := PackedVector2Array([b])
	if back.has(to):
		var c: Vector2i = back[to]
		while c != from:
			spots.append(Vector2(c))
			c = back[c]
	spots.append(a)
	spots.reverse()
	var path := PackedVector3Array()
	for p in spots:
		path.append(Vector3(p.x, ground.stand(p, -INF), p.y))
	return path


func _paved(c: Vector2i) -> bool:
	if not _cells.has(c):
		var p := Vector2(c)
		_cells[c] = super._free(p)
	return _cells[c]


## Gives up to `n` of the town's strangers something to do (TownWork) and says how many got it: call it before `add`, with that many fewer.
func set_to_work(n: int) -> int:
	work = TownWork.new(self)
	add_child(work)
	return work.hire(n)


# --- Every frame ------------------------------------------------------------------------------------------------------------------

func tick(delta: float, cam: Camera3D, pip: Vector3) -> void:
	if away:
		return
	_clock += delta
	for n in folk:
		if n.has("reacting"):
			n["on"] = ""   # whatever they were doing, they start it again after
			continue
		if float(n["pace"]) > 0.0:
			continue
		if n["on"] == "":
			_show_clip(n, n["clip"])
		var body: Node3D = n["body"]
		if n.has("faces"):
			var to: Vector3 = (n["faces"] as Node3D).global_position - body.position
			body.rotation.y = rotate_toward(body.rotation.y, body.rotation.y + angle_difference(body.rotation.y, atan2(to.x, to.z)), FACE * delta)
		else:
			body.rotation.y = rotate_toward(body.rotation.y, body.rotation.y + angle_difference(body.rotation.y, n["turn"]), FACE * delta)
		if n.has("stops") and not n.has("busy") and not talking and (n["stops"] as Array).size() > 1 and _clock > float(n["until"]) and body.position.distance_to(pip) > TALK + 0.6:
			_go_on(n)
	super(delta, cam, pip)
	if work != null:
		work.tick(delta, cam)
	_strangers(pip)
	var side := (cam.global_basis.x * 0.75 + Vector3.UP * 1.55) if cam != null else Vector3.UP * 1.55
	if view.size() == 2:   # beside him on the side away from whoever he talks to, and never between them and the camera
		var right := (view[1] - view[0]).cross(Vector3.UP).normalized()
		side = right * (0.85 if right.dot(pip - view[1]) > 0.0 else -0.85) + Vector3.UP * 1.25
	firefly.visible = not alone
	firefly.fly_to(firefly_at if firefly_at != Vector3.INF else pip + side, delta, 5.0)


func _go_on(n: Dictionary) -> void:
	var stops: Array[Dictionary] = n["stops"]
	n["stop"] = (int(n["stop"]) + 1) % stops.size()
	var s := stops[n["stop"]]
	var here: Vector3 = (n["body"] as Node3D).position
	var to: Vector3 = s["at"]
	n["until"] = INF
	var path := PackedVector3Array([here, to])   # along a walkway
	if s.has("path"):
		path = s["path"]
	elif absf(here.y - ground.stand(Vector2(here.x, here.z), -INF)) < 0.4:
		path = route(Vector2(here.x, here.z), Vector2(to.x, to.z))
	send(n, path, s.get("turn", 0.0), s.get("clip", STAND))


func _waits(f: Dictionary, pip: Vector3) -> bool:
	return f.has("reacting") or f.has("faces") or (super(f, pip) and not f.has("hurry"))


func _show_clip(f: Dictionary, clip: String) -> void:
	if not f.has("reacting"):
		super(f, clip)


func _step(f: Dictionary, delta: float) -> void:
	super(f, delta)
	if f.has("then") and (float(f["way"]) < 0.0 or (f["path"] as PackedVector3Array).size() < 2):   # there
		f["way"] = 1.0
		(f["body"] as Node3D).position = f["path"][-1]
		_arrive(f)
		f.erase("then")
		if f.has("stops"):
			f["until"] = _clock + float(f["stops"][f["stop"]].get("secs", 20.0)) * _rng.randf_range(0.8, 1.2)


## Which way he really goes: round people, not through them.
func round_them(dir: Vector2, pip: Vector3) -> Vector2:
	if away or talking or dir == Vector2.ZERO:
		return dir
	for n in folk:
		var p: Vector3 = n["pos"]
		var to := Vector2(p.x - pip.x, p.z - pip.z)
		if absf(p.y - pip.y) > SAME_FLOOR or to.length() > ELBOWS or n.has("floor") or n.has("small"):
			continue
		var into := dir.dot(to.normalized())
		if into > 0.0:
			var past := to.normalized().orthogonal()
			dir = (dir - to.normalized() * into) + past * (into * 0.8 if dir.dot(past) >= 0.0 else into * -0.8)
	return dir


## The one he would talk to: somebody with a name first, then a stranger (`names` for the named only).
func near(pip: Vector3, names := false) -> Dictionary:
	var best := {}
	var bd := TALK
	if away:
		return best
	for n in folk:
		var p: Vector3 = n["pos"]
		var named := bool(n.get("named", false))
		if (names and not named) or absf(p.y - pip.y) > float(n.get("over", SAME_FLOOR)) or not (n["body"] as Node3D).visible:
			continue
		var d := Vector2(p.x, p.z).distance_to(Vector2(pip.x, pip.z)) - float(n.get("reach", 0.0)) + (0.0 if named else 1.0)
		var rank := d - (WANTED if wanted.has(String(n.get("id", ""))) else 0.0)
		if d < TALK and rank < bd:
			bd = rank
			best = n
	return best


# --- Strangers ----------------------------------------------------------------------------------------------------------------------

func _strangers(pip: Vector3) -> void:
	var best := {}
	var bd := EARSHOT
	if not talking and not _farting and not SoundMix.wanted() and (not RoadChat.anybody() or not _speaking.is_empty()):   # Pip and Firefly may finish what they are saying
		for n in folk:
			if n.get("named", false) or n.has("reacting") or n.has("busy") or absf((n["pos"] as Vector3).y - pip.y) > SAME_FLOOR:
				continue
			var d := (n["pos"] as Vector3).distance_to(pip) - (0.5 if is_same(n, _speaking) else 0.0)
			if d < bd:
				bd = d
				best = n
	if not is_same(best, _speaking):
		_quiet()
		_speaking = best
		if best.is_empty():
			return
		var now := Time.get_ticks_msec()
		if not best.has("saying") or now - int(best["said_at"]) > KEEP_MS:
			best["saying"] = stranger_line(best)
		best["said_at"] = now
		best["said_from"] = now
	if best.is_empty():
		return
	if Time.get_ticks_msec() - int(best["said_from"]) > (RoadChat.reading_time(best["saying"]) + LINGER) * 1000.0:
		_line.visible = false   # said, and read
		return
	_line.text = best["saying"]
	_line.visible = true
	_line.scale = Vector3.ONE
	_line.global_position = (best["body"] as Node3D).position + Vector3.UP * (NpcReact._tall(best["body"]) + 0.6)


## Whoever was calling out to him stops: a scene is starting.
func hush() -> void:
	_quiet()
	_speaking = {}


func _quiet() -> void:
	_line.visible = false
	if _speaking.has("saying"):   # it may have been taken back: the bridge came down as they said it
		_speaking["said_at"] = Time.get_ticks_msec()
		if Time.get_ticks_msec() - int(_speaking["said_from"]) > READ_MS:
			_line_count[_speaking["saying"]] = _line_count.size() + 1


## Something they'd say here and now: one he hasn't read yet, while there is one.
func stranger_line(n: Dictionary) -> String:
	var fresh: Array[String] = []
	var all: Array[String] = []
	for s in _sets:
		if (s["in"] != "" and s["in"] != side_of(n)) or not (s["when"] as Array).all(func(c: String) -> bool: return QuestLog.passes(c)):
			continue
		for l: String in s["lines"]:
			all.append(l)
			if not _line_count.has(l) and not folk.any(func(o: Dictionary) -> bool: return o.get("saying", "") == l):
				fresh.append(l)
	if not fresh.is_empty():
		return fresh.pick_random()
	all.sort_custom(func(a: String, b: String) -> bool: return int(_line_count.get(a, 0)) < int(_line_count.get(b, 0)))
	return "" if all.is_empty() else all[_rng.randi() % mini(5, all.size())]


## Which part of town they are of, as `in:` names it in the file of street talk.
func side_of(_n: Dictionary) -> String:
	return ""


# --- Talking ----------------------------------------------------------------------------------------------------------------------

## What `n` says next. The district decides; this is the everyday order: the first talk, the standing one, then small talk going round. `after`: the
## talk that has taken their place, "" for none.
func next_talk(as_who: String, after := "") -> String:
	var small: Array[String] = []
	while has(as_who + "_%d" % (small.size() + 1)):
		small.append(as_who + "_%d" % (small.size() + 1))
	small = small.filter(func(s: String) -> bool: return not stale(s))
	var firsts: Array[String] = [after]
	if after == "":
		firsts = [as_who, as_who + "_again"]
	for f in firsts:
		if not heard.has(f) and has(f) and not stale(f):
			return f
	if has(firsts[-1]) and not stale(firsts[-1]):
		small.append(firsts[-1])
	if small.is_empty():
		return firsts[-1]
	_turns[as_who] = int(_turns.get(as_who, -1)) + 1
	return small[int(_turns[as_who]) % small.size()]


## No longer true, whoever says it. The district decides.
func stale(_id: String) -> bool:
	return false


func has(id: String) -> bool:
	return ids_in(file_of(id)).has(id)


var _ids := {}
## Every conversation in a file, in its order.
func ids_in(file: String) -> Dictionary:
	if not _ids.has(file):
		_ids[file] = {}
		for m in RegEx.create_from_string("(?m)^== (\\S+)").search_all(FileAccess.get_file_as_string(file)):
			_ids[file][m.get_string(1)] = true
	return _ids[file]


## The next of the short talks called `<prefix>12`, or `<prefix>west_3` for the ones that need one of `tags` to be so. Whatever he has heard least comes
## first, so everything is told once before any comes round again. `teller` (a door, or somebody in the street) keeps hold of its own: one with a
## `b` after it (`<prefix>12b`, then `c`) is what the same one says the next time.
func next_short(prefix: String, tags: Array[String], teller: Dictionary) -> String:
	var last: String = teller.get("told", "")
	var needs := last.trim_prefix(prefix).get_slice("_", 0) if last.trim_prefix(prefix).contains("_") else ""
	if last != "" and (needs == "" or tags.has(needs)):   # the bridge may have come down since
		var on := last + "b" if last[-1].is_valid_int() else last.left(-1) + char(last.unicode_at(last.length() - 1) + 1)
		if has(on):
			teller["told"] = on
			return on
	var name_of := RegEx.create_from_string("^%s(?:([a-z]+)_)?\\d+$" % prefix)
	var least := 1 << 30
	var best: Array[String] = []
	for id: String in ids_in(file_of(prefix)):
		var m := name_of.search(id)
		if m == null or id.trim_suffix("b") == last or (m.get_string(1) != "" and not tags.has(m.get_string(1))):
			continue
		var times := int(heard.get(id, 0))
		if times < least:
			least = times
			best = []
		if times == least:
			best.append(id)
	if best.is_empty():
		return ""
	teller["told"] = best[_rng.randi() % best.size()]
	return teller["told"]


## What is so at `x` in this town just now, for `next_short`.
func tags_at(_at: Vector3) -> Array[String]:
	return []


## Talks to `n`: a hello, then whatever `_talk` makes of it.
func talk(n: Dictionary) -> void:
	if talking:
		return
	var short := _short_for(n)
	if not n.get("named", false) and short == "":
		react.hello(n)
		return
	talking = true
	_quiet()
	_speaking = {}
	n["faces"] = _pip
	n["pace_was"] = n["pace"]
	_turn_pip(n["pos"])
	if not quick:
		frame_two(n["pos"], n)
		var hold := react.greet(n)
		if hold > 0.0:
			await get_tree().create_timer(hold).timeout
		if not is_inside_tree():
			return
	if short != "":
		await play(short, Callable(), _named_by_kind.bind(n))
	else:
		await _talk(n)
	n.erase("faces")
	view = []
	talking = false


## Somebody with a job tells him about that first, and whatever else they have to say comes after it. "" for only a hello.
func _short_for(n: Dictionary) -> String:
	if n.get("named", false):
		return ""
	if talks_shop(n):
		var times := int(n.get("worked", 0))
		var told := String(n.get("told", ""))
		if times == 0 or times == 1 and told.begins_with("work_") and has(told + "b"):
			n["worked"] = times + 1
			return next_short("work_%s_" % n["job"], tags_at(n["pos"]), n)
	return "" if street_talk() == "" else next_short(talks_of(n), tags_at(n["pos"]), n)


func talks_shop(n: Dictionary) -> bool:
	return n.has("job")


func _talk(n: Dictionary) -> void:
	await play(next_talk(n["id"]))


## The short talks strangers have when he stops one (`next_short`). "" for a town where they only say hello.
func street_talk() -> String:
	return ""


## Which of them this stranger has.
func talks_of(_n: Dictionary) -> String:
	return street_talk()


## "Neighbour" in the lines is whoever he stopped: a frog, an otter.
func _named_by_kind(box: DialogueBox, n: Dictionary) -> void:
	var kind := (n["body"] as KitCreature).creature.get_slice("_", 0).capitalize()
	for l: Dictionary in box._lines:
		if l["speaker"] == "Neighbour":
			l["speaker"] = kind
	box._show()


## Which file a conversation is in, for somebody with one of their own.
func file_of(id: String) -> String:
	return WORK if id.begins_with("work_") else lines


## Shows a conversation and waits for its end. `on_line` is called with (its number, its text). Returns the last choice taken, -1 for none.
func play(id: String, on_line := Callable(), change := Callable()) -> int:
	heard[id] = int(heard.get(id, 0)) + 1
	said.append(id)
	if quick:
		var all := DialogueBox.load_conversation(id, file_of(id))
		if all.is_empty():
			push_error("TownFolk: nothing called %s" % id)
		for i in all.size():
			if on_line.is_valid():
				on_line.call(i, all[i]["text"])
			for c: Dictionary in all[i]["choices"].slice(0, 1):
				if c["goto"] != "":
					await play(c["goto"])
					return 0
		played.emit(id)
		return -1
	var box := DialogueBox.open(get_tree(), id, false, file_of(id))
	if box == null:
		return -1
	if change.is_valid():
		change.call(box)
	var picked := [-1]
	box.chose.connect(func(i: int, to: String) -> void:
		picked[0] = i
		if to != "":
			heard[to] = int(heard.get(to, 0)) + 1
			said.append(to))
	var show := func(i: int) -> void:
		var text := box.text_at(i)
		if text.begins_with("(Pip farts") or text.contains("Something slips out"):
			if not puffed:
				puff()
			puffed = false
		if on_line.is_valid():
			on_line.call(i, text)
	box.line_shown.connect(show)
	show.call(0)
	await box.finished
	for i in 2:   # the press that shut the box mustn't start the next talk as well
		await get_tree().physics_frame
	played.emit(id)
	return picked[0]


## Plays a talk with a choice on its last line. True for the first of the two.
func ask(id: String, yes: String, no: String, on_line := Callable()) -> bool:
	var asked: Array[bool] = [false]
	var i := await play(id, on_line, func(box: DialogueBox) -> void:
		var last: Dictionary = box._lines[-1]
		if (last["choices"] as Array).is_empty():
			asked[0] = true
			last["choices"] = [{"text": yes, "goto": "", "canon": ""}, {"text": no, "goto": "", "canon": ""}]
			if box._at == box._lines.size() - 1:
				box._show())   # a talk of one line is up already, without them
	return asked[0] and i == 0


## Somebody has given him pebbles.
func paid(pebbles: int) -> void:
	Shop.pay(pebbles)
	if not quick:
		town.call("say", "%d pebbles! You've got %d now." % [pebbles, GameState.pebbles])


func _turn_pip(to: Vector3) -> void:
	var d := to - _pip.global_position
	if Vector2(d.x, d.z).length() > 0.1:
		_pip.rotation.y = atan2(d.x, d.z)


## The camera from the side, with Pip and whoever stands at `other` both in the picture.
func frame_two(other: Vector3, n := {}) -> void:
	var tall := NpcReact._tall(n["body"]) if n.has("body") else 1.2
	look_between(_pip.global_position, other, maxf(tall, 1.3))


func look_between(a: Vector3, b: Vector3, tall: float) -> void:
	var cam: Camera3D = town.get("cam")
	var mid := (a + b) * 0.5 + Vector3.UP * tall * 0.42
	var way := Vector2(b.x - a.x, b.z - a.z)
	var across := (way.normalized() if way.length() > 0.1 else Vector2.DOWN).orthogonal()
	if across.dot(Vector2(cam.position.x - mid.x, cam.position.z - mid.z)) < 0.0:
		across = -across
	var far := 2.6 + way.length() * 0.7 + tall * 1.35
	var faces: Array[Vector3] = [a + Vector3.UP * 0.7, b + Vector3.UP * tall * 0.75]
	_ends = [a, b]
	for go: Array in [[1.0, true, false], [0.72, true, false], [1.0, false, true], [0.72, false, true], [0.5, false, true], [1.0, false, false], [0.72, false, false], [0.5, false, false]]:   # past everybody, closer if need be; else with nobody across a face; else over their heads
		for turn: float in [0.35, -0.35, 0.0, 0.8, -0.8, 1.2, -1.2, PI, PI - 0.6, PI + 0.6]:
			var out := across.rotated(turn)
			var eye := mid + Vector3(out.x, 0.24 if a.y < TownGround.LAND + 1.0 else 0.34, out.y) * far * float(go[0])   # upstairs, over the rail
			if _sees(mid + Vector3.UP * 0.3, eye, go[1]) and faces.all(func(p: Vector3) -> bool: return _sees(p, eye, go[2], 0.5)):
				view = [eye, mid]
				_ends = []
				return
	_ends = []
	view = []


var _ends: Array[Vector3] = []   ## while a talk is framed: where the two in it stand. Anybody else who has turned to look can be in the way

## Nothing solid and nobody else between the camera and what it looks at.
func _sees(from: Vector3, to: Vector3, others := true, room := 0.8) -> bool:
	for n in (folk if others else [] as Array[Dictionary]):
		var p: Vector3 = (n["pos"] as Vector3) + Vector3.UP * 0.6
		if (n.has("faces") and (_ends.is_empty() or _ends.any(func(e: Vector3) -> bool: return e.distance_to(n["pos"]) < 0.45))) or p.distance_to(from) > 12.0:
			continue
		if Geometry3D.get_closest_point_to_segment(p, from, to).distance_to(p) < room or p.distance_to(to) < 1.2:
			return false
	var ray := PhysicsRayQueryParameters3D.create(from, to + (to - from).normalized() * 0.4, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and to.y > ground.height(Vector2(to.x, to.z)) + 0.3


# --- Doors ---------------------------------------------------------------------------------------------------------------------------

func door_near(pip: Vector3) -> Dictionary:
	var best := {}
	var bd := KNOCK
	if away:
		return best
	for d: Dictionary in (town.get("_houses") as PlankHouses).doors:
		var at: Vector3 = d["at"]
		var porch: float = d.get("porch", 0.0)
		if absf(at.y - pip.y) > 1.3 or absf(at.x - pip.x) > KNOCK + porch or absf(at.z - pip.z) > KNOCK + porch:
			continue
		var off := Vector2(pip.x - at.x, pip.z - at.z)
		var ahead := off.dot(d["out"])
		var far: float = (off - (d["out"] as Vector2) * clampf(ahead, 0.0, porch)).length()   # from the door, or the way up to it
		if far < bd and ahead > 0.0:
			bd = far
			best = d
	return best


## What there is to read where he stands: {} for nothing. {at, talk}
func words_near(pip: Vector3) -> Dictionary:
	if not away:
		for w in to_read:
			if (w["at"] as Vector3).distance_to(pip) < 2.2:
				return w
	return {}


func read_out(words: Dictionary) -> void:
	if talking:
		return
	talking = true
	_quiet()
	_speaking = {}
	_turn_pip(words["at"])
	if not quick:
		look_between(_pip.global_position, words["at"], 1.6)
	await play(words["talk"])
	view = []
	talking = false


## The next answer from behind this door.
func next_door(door: Dictionary) -> String:
	return next_short(door_talk(), tags_at(door["at"]), door)


func door_talk() -> String:
	return "door_"


func knock(door: Dictionary) -> void:
	if talking:
		return
	talking = true
	_quiet()
	_speaking = {}
	_turn_pip(door["at"])
	if not quick:
		look_between(_pip.global_position, door["at"], 1.5)
		_knock.position = door["at"]
		_knock.play()
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return
	await play(next_door(door))
	view = []
	talking = false


# --- Farts ---------------------------------------------------------------------------------------------------------------------------

## Only the show of one: the cloud and the noise.
func puff(size := 1.0) -> void:
	_cloud.let_go(_pip.global_position, Vector3(sin(_pip.rotation.y), 0, cos(_pip.rotation.y)), size)
	_pip_sounds.fart(size)
	Feel.rumble(&"fart", 0.55)


func let_fart() -> void:
	if _farting or talking or away:
		return
	_farting = true
	_quiet()
	_speaking = {}
	var anim: AnimationPlayer = town.get("_anim")
	anim.get_animation("pip_fart").loop_mode = Animation.LOOP_NONE
	anim.speed_scale = 1.0
	anim.play("pip_fart")
	town.set("_gait", "pip_fart")
	if not quick:
		await get_tree().create_timer(8.0 / 24.0).timeout
		if not is_inside_tree():
			return
		puff()
	var at := Vector2(_pip.global_position.x, _pip.global_position.z)
	var spared: Array[String] = []
	for n in folk:
		if n.has("story") and not n.has("reacting") and _takes_it_their_own_way(n) and Vector2(n["pos"].x, n["pos"].z).distance_to(at) < NpcReact.SICK_RANGE:
			spared.append(n["story"])
	farted.emit(at, folk.filter(func(n: Dictionary) -> bool: return Vector2(n["pos"].x, n["pos"].z).distance_to(at) < NpcReact.SICK_RANGE).size())
	if town.get("dressing") != null:
		(town.get("dressing") as TownDressing).washing.gust(Vector3(at.x, _pip.position.y + 0.5, at.y))
	if spared.is_empty():   # a scene is starting: nobody else is sick all over it
		react.fart(at)
	if not quick:
		await get_tree().create_timer(0.8).timeout
	_farting = false
	if not spared.is_empty() and is_inside_tree():
		await _farted_on(who(spared[0]))


func _takes_it_their_own_way(_n: Dictionary) -> bool:
	return false


func _farted_on(_n: Dictionary) -> void:
	pass


# --- Race day -------------------------------------------------------------------------------------------------------------------------

func race_day(on: bool) -> void:
	away = on
	visible = not on
	_quiet()
	_speaking = {}
	for n in folk:
		(n["body"] as Node3D).visible = not on


# --- For a district's own folk ----------------------------------------------------------------------------------------------------------

## Everybody's model and clips, read on other threads before anybody is made: read one by one as they were wanted, each held the game up.
func fetch(named: Array[Dictionary]) -> void:
	var files: Array[String] = []
	files.assign(KitCreature.CLIP_FILES)
	for w in named:
		files.append_array(KitCreature.files(w["creature"], w.get("skin", "")))
	for w in looks:
		files.append_array(KitCreature.files(w[0], w[1]))
	for file in files:
		if ResourceLoader.exists(file) and not ResourceLoader.has_cached(file):
			ResourceLoader.load_threaded_request(file)
			while ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await Engine.get_main_loop().process_frame
			_models.append(ResourceLoader.load_threaded_get(file))
			await town.call("_breath")
	while KitCreature.open_more_clips():
		await town.call("_breath")


func _on(at: Vector2) -> Vector3:
	return Vector3(at.x, ground.stand(at, -INF), at.y)


static func _towards(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


## A stop on the ground: where, what they look at, what they do there and for how long.
func _stop(at: Vector2, look: Vector2, clip := STAND, secs := 25.0) -> Dictionary:
	return {"at": _on(at), "turn": _towards(at, look), "clip": clip, "secs": secs}


func _shade(colour: Color) -> ShaderMaterial:
	if not _shades.has(colour):
		var m := ShaderMaterial.new()
		m.shader = KitCreature.TOON
		m.set_shader_parameter("use_texture", false)
		m.set_shader_parameter("base_colour", colour)
		var line := ShaderMaterial.new()
		line.shader = KitCreature.HULL
		line.set_shader_parameter("thickness", 0.014)
		m.next_pass = line
		_shades[colour] = m
	return _shades[colour]


func _thing(mesh: Mesh, colour: Color, at: Vector3, turn := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _shade(colour)
	mi.position = at
	mi.rotation = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 60.0 * Quality.reach()
	parent.add_child(mi)
	return mi


func _box(dims: Vector3, colour: Color, at: Vector3, turn := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = dims
	return _thing(b, colour, at, turn, parent)


func _pole(r: float, r2: float, tall: float, colour: Color, at: Vector3, turn := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r2
	c.height = tall
	c.radial_segments = 10
	c.rings = 1
	return _thing(c, colour, at, turn, parent)


## A board on two legs with words on it, looking `turn`.
func _board(words: String, at: Vector3, turn: float, wide := 1.7) -> Node3D:
	var s := Node3D.new()
	s.position = at
	s.rotation.y = turn
	add_child(s)
	for x: float in [-0.36, 0.36]:
		_box(Vector3(0.09, 1.5, 0.09), WOOD, Vector3(x * wide, 0.75, 0), Vector3.ZERO, s)
	_box(Vector3(wide, 0.78, 0.07), Color("efe2bd"), Vector3(0, 1.45, 0.05), Vector3(0, 0, 0.03), s)
	var l := Label3D.new()
	l.text = words
	l.font_size = 44
	l.pixel_size = 0.0036
	l.width = wide / 0.0036 * 0.9
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.line_spacing = -8.0
	l.outline_size = 0
	l.modulate = Color("4a2c22")
	l.position = Vector3(0, 1.45, 0.095)
	l.rotation.z = 0.03
	UIStyle.paint_sign(l, "notice")
	s.add_child(l)
	return s
