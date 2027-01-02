class_name StrandQuest
extends TownQuest
## The Barge Nobody Owns, the Strand's main quest (docs/plans/strand-story.md, docs/recipes/strand.md): the three pieces of its name, the half
## signature, the anchor, and the barge afloat; and the two down there who have nothing to do with it, Grandad Mossop and Mrs Burridge.

const KEY := "strand"
const MAIN := "strand_barge"
const PIECES := {"d2": "the", "d3": "pair", "d4": "us"}
const WORDS := {"the": "THE", "pair": "PAIR", "us": "OF US"}
const PAID := 90
const KEPT: Array[String] = ["has_the", "has_pair", "has_us", "signed", "done", "found_mossop", "found_hatch", "half_dug", "burridge_got", "sea_in",
		"unfolded", "towel", "dried", "treasure"]   ## the second line: StrandHelping's
const HERS: Array[String] = ["st_burridge_stool", "st_burridge_hook", "st_burridge_key"]   ## what Mrs Burridge has got ready for him, one for each tide he comes back after
const HERS_PAY: Array[int] = [12, 20, 0]
const KEY_ITEM := "burridge_key"
const PEOPLE := {"duchess": "The Duchess", "pennick": "Mr Pennick", "larkin": "Mr Larkin", "twill": "Twill", "tuffet": "Miss Tuffet", "mossop": "Grandad Mossop", "bunting": "Mr Bunting", "wadley": "Mr Wadley", "dot": "Dot"}
const WATCH := Vector2(150, 110.5)       ## where Pip stands to see her go
const LOOKING_ON := {"pennick": Vector2(151.8, 109.4), "duchess": Vector2(147.6, 109.6), "twill": Vector2(146.2, 110.9), "tuffet": Vector2(153.6, 110.4)}
const BED := Color("6d4f33")

var has_the := false
var has_pair := false
var has_us := false
var signed := false                      ## the Duchess has, for the front half
var found_mossop := false
var found_hatch := false
var burridge_got := 0                    ## how many of HERS he has been shown
var sea_in := false                      ## the sea has come in since she last had something for him
var unfolded := false                    ## Mr Bunting is out of his deckchair
var towel := false                       ## he has dug up Mr Wadley's towel,
var dried := false                       ## and given it back
var treasure := false                    ## Dot has hers
var helping: StrandHelping
var half_dug := {}                       ## dig id -> how deep he left it
var town: Node3D
var folk: StrandFolk
var ground: TownGround
var dig: BeachDig
var _lamp: Node3D                        ## stands by her hatch while she has something new
var _fade: ColorRect
var _busy := false                       ## a scene of its own is running
var _sound := AudioStreamPlayer.new()


func _init(for_town: Node3D, with_folk: StrandFolk) -> void:
	town = for_town
	folk = with_folk
	ground = town.get("ground")
	name = "StrandQuest"


func _ready() -> void:
	add_child(_sound)
	var over := CanvasLayer.new()
	over.layer = 45
	add_child(over)
	_fade = ColorRect.new()
	_fade.color = Color(0.06, 0.05, 0.10, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_fade)
	dig = BeachDig.new(town, folk)
	add_child(dig)
	dig.ended.connect(_dug)
	recall()
	for id: String in PIECES:
		var what: String = PIECES[id]
		dig.bury(id, ground.pin(id), {"d2": BeachDig.Hole.new(24), "d3": BeachDig.Hole.new(30, [13.0]), "d4": BeachDig.Hole.new(32, [], [17.0])}[id], _name_board(WORDS[what]), 1.3, 0.42)
	dig.bury("d1", ground.pin("d1"), BeachDig.Hole.new(16), _hat(), 0.5, 0.22)
	dig.bury("d5", ground.pin("d5"), BeachDig.Hole.new(28, [12.0]), _hatch(), 0.5, 0.06)
	dig.bury("anchor", stern(), BeachDig.Hole.new(52, [18.0], [30.0, 43.0]), _anchor(), 1.9, 0.4)
	helping = StrandHelping.new(self)
	add_child(helping)
	_lamp = _hatch_lamp()
	add_child(_lamp)
	_show()


## Just behind the barge, as she lies on the sand.
func stern() -> Vector2:
	var at := (town.get("barge") as StrandBarge).stuck * Vector3(0, 0, StrandBarge.LONG * 0.5 + 2.6)
	return Vector2(at.x, at.z)


# --- Remembering ------------------------------------------------------------------------------------------------------------------------

func recall() -> void:
	var raw: Dictionary = GameState.towns.get(KEY, {})
	if raw.is_empty() or bool(town.get("_auto")):
		return
	for k in KEPT:
		if raw.has(k):
			set(k, type_convert(raw[k], typeof(get(k))))
	for id: String in raw.get("heard", {}):
		folk.heard[id] = int(raw["heard"][id])
	sea_in = sea_in or folk.heard.has("st_burridge")   # he has been away, and the sea hasn't


func keep() -> void:
	if (folk.quick and not folk.remembers) or bool(town.get("_auto")):
		return
	for id: String in dig.spots:
		half_dug[id] = (dig.spots[id]["hole"] as BeachDig.Hole).depth
	var all := {"heard": folk.heard.duplicate()}
	for k in KEPT:
		all[k] = get(k)
	GameState.towns[KEY] = all
	QuestLog.refresh()


## Is the Duchess here yet? She comes the day after the gate came down. A Strand on its own has no day before.
func day_two() -> bool:
	if bool(town.get("alone")):
		return true
	var divide: Dictionary = GameState.towns.get("divide", {})
	return done or signed or folk.heard.has("st_duchess") or (bool(divide.get("done", false)) and (divide.get("heard", {}) as Dictionary).has("dv_tad_bed"))


## Is she over here and not in The Divide? From when Pip has met her here until she has said what she stayed to say. Nobody is in two places at once.
static func has_duchess() -> bool:
	var heard: Dictionary = (GameState.towns.get(KEY, {}) as Dictionary).get("heard", {})
	return heard.has("st_duchess") and not heard.has("st_duchess_letters")


## Her place on the beach. She never goes while he is looking: this is asked as he arrives.
func duchess_here() -> bool:
	return day_two() and not folk.heard.has("st_duchess_letters")


## Everything as the story has it.
func _show() -> void:
	for id: String in half_dug:
		if dig.spots.has(id):
			var h: BeachDig.Hole = dig.spots[id]["hole"]
			h.depth = float(half_dug[id])
			h.crusts.assign(h.crusts.filter(func(at: float) -> bool: return at > h.depth))
			h.tugs.assign(h.tugs.filter(func(at: float) -> bool: return at > h.depth))
			dig.show_hole(id)
	for id: String in PIECES:
		if has_piece(id):
			dig.emptied(id)
	if found_mossop:
		dig.emptied("d1")
	if found_hatch:
		dig.emptied("d5", true)
	if done:
		dig.emptied("anchor")
		_moor()
	helping.show_all()
	folk.show_duchess(duchess_here())
	folk.show_mossop(found_mossop)
	folk.barge_moved()
	folk.settle_bix()
	light_lamp()


func has_piece(id: String) -> bool:
	return bool(get("has_" + String(PIECES[id])))


func pieces() -> int:
	return int(has_the) + int(has_pair) + int(has_us)


# --- For TownGuide ------------------------------------------------------------------------------------------------------------------------

func town_id() -> String:
	return KEY


func main_id() -> String:
	return MAIN


func people() -> Dictionary:
	return PEOPLE


func place_words(_id: String) -> String:
	return ""


## Home to tell Tad, until the day is over (TadDay).
func goes_on() -> bool:
	return done and TadDay.later_evening()


func next_step() -> String:
	if done:
		return TadDay.HOMEWARD if goes_on() else ""
	if not day_two():
		return "Have a look round the beach."
	if not folk.heard.has("st_arrive") and not folk.heard.has("st_duchess") and not folk.quick:
		return "Have a look round the beach."   # he hasn't seen the barge yet
	if signed:
		if folk.heard.has("st_larkin_anchor"):
			return "Dig up the anchor, under the back of the barge." + _when_dry()
		return "Ask on board the barge what's holding it."
	if pieces() == 3:
		return "Show the boat's name to the Duchess."
	if not folk.heard.has("st_duchess"):
		return "Somebody must know whose barge that is. Ask the Duchess, up on the front."
	if not folk.heard.has("st_pennick_form"):
		return "See Mr Pennick, the tide clerk, by the tide notices."
	return "Dig the barge's name out of the sand. You've got %d of the 3 bits." % pieces() + _when_dry()


func _when_dry() -> String:
	return "" if ground.tide == "low" else " The sea's in: sit on a bench till it goes out."


func targets() -> Array[Dictionary]:
	var out := helping.targets()
	if done or not day_two():
		return out
	var to := func(id: String) -> void:
		out.append({"at": (folk.who(id)["body"] as Node3D).position, "id": id, "quest": MAIN, "kind": "talk"})
	if signed:
		if folk.heard.has("st_larkin_anchor"):
			out.append({"at": dig.spots["anchor"]["node"].position, "id": "anchor", "quest": MAIN, "kind": "step", "lift": 2.6})
		else:
			to.call("larkin")
			var barge: StrandBarge = town.get("barge")
			if not barge.has_him((town.get("pip") as Node3D).position):   # to the foot of her gangplank, not to the side of the hull Mr Larkin is behind
				out[-1]["at"] = barge.climb()[0]
	elif pieces() == 3 or not folk.heard.has("st_duchess"):
		to.call("duchess")
	elif not folk.heard.has("st_pennick_form"):
		to.call("pennick")
	else:
		for id: String in PIECES:
			if not has_piece(id):
				out.append({"at": dig.spots[id]["node"].position, "id": id, "quest": MAIN, "kind": "item", "hunt": true, "lift": 1.8})
	return out


# --- What he can do where he stands ---------------------------------------------------------------------------------------------------------

func near(pip: Vector3) -> String:
	if _busy:
		return ""
	if helping.near(pip) != "":
		return helping.near(pip)
	var id := dig.near(pip)
	if id != "" and not helping.somebody_nearer(id, pip):
		return id
	if found_hatch and dig.dry("d5") and Vector2(pip.x, pip.z).distance_to(ground.pin("d5")) < 2.2:
		return "hatch"
	return ""


func offer(what: String) -> String:
	if what == "chair":
		return helping.offer()
	if what == "hatch" and GameState.has_item(KEY_ITEM):
		return "go in"
	return "knock" if what == "hatch" else "dig" if what != "anchor" or _may_lift() else "look"


func _may_lift() -> bool:
	return folk.heard.has("st_larkin_anchor") and signed


func use(what: String) -> void:
	if what == "chair":
		await helping.pull()
	elif what == "hatch":
		await call_on_her()
	elif what == "anchor" and not _may_lift():
		await _scene("st_anchor_stuck")
	elif what != "":
		dig.begin(what)


func _scene(id: String) -> void:
	if folk.talking:
		return
	folk.talking = true
	folk.hush()
	await folk.play(id)
	folk.view = []
	folk.talking = false
	keep()


## What happens by itself as he walks about.
func watch(pip: Vector3) -> void:
	if _busy or folk.talking or folk.quick:
		return
	var at := Vector2(pip.x, pip.z)
	if not folk.heard.has("st_arrive") and ground.beach(at) > -14.0 and at.x > 30.0 and pip.y < TownGround.LAND + 3.0:
		folk.view = [pip + Vector3(-5.0, 4.2, -5.0), pip + Vector3(5.0, -0.2, 9.0)]
		await _scene("st_arrive")
		return
	if folk.heard.has("st_arrive") and not folk.heard.has("st_signs") and not done and at.distance_to(signs()) < 5.0:
		folk.view = [Vector3(signs().x - 1.4, pip.y + 1.9, signs().y - 5.6), Vector3(signs().x + 0.4, pip.y + 1.3, signs().y + 1.0)]
		await _scene("st_signs")


## Where the two signs about the barge stand: on the sand by her front.
func signs() -> Vector2:
	var at := (town.get("barge") as StrandBarge).stuck * Vector3(-7.6, 0, -StrandBarge.LONG * 0.5 + 1.0)
	return Vector2(at.x, at.z)


# --- What comes up ------------------------------------------------------------------------------------------------------------------------

func _dug(id: String, how: String) -> void:
	if how == "tide":
		if not folk.heard.has("st_tide_beat"):
			await _scene("st_tide_beat")
		else:
			town.call("say", "The sea fills half of it in.")
		keep()
		return
	if how == "left":
		keep()
		return
	if PIECES.has(id):
		await _got_piece(id)
	elif id == "d1":
		found_mossop = true
		dig.emptied(id)
		folk.show_mossop(true)
		_look_at_hole(id)
		await _scene("st_mossop_found")
	elif id == "d5":
		found_hatch = true
		dig.emptied(id, true)
		_look_at_hole(id)
		await _scene("st_hatch_found")
		await call_on_her()
	elif id in ["towel", "x"]:
		await helping.dug(id)
	elif id == "anchor":
		await _up_she_comes()


func _look_at_hole(id: String) -> void:
	var hole: Vector3 = dig.spots[id]["node"].position
	folk.view = [hole + Vector3(1.6, 1.7, -3.4 if id != "anchor" else 4.6), hole + Vector3(-0.4, 0.45 if id != "anchor" else 1.2, 0)]


func _got_piece(id: String) -> void:
	set("has_" + String(PIECES[id]), true)
	var node: Node3D = dig.spots[id]["thing"]
	_look_at_hole(id)
	folk.talking = true
	if not folk.heard.has("st_piece_first"):
		await folk.play("st_piece_first")
	await folk.play("st_piece_" + String(PIECES[id]))
	if pieces() == 3:
		await folk.play("st_pieces_done")
	folk.view = []
	folk.talking = false
	node.visible = false
	dig.emptied(id)
	_play("res://assets/audio/pokes/ting.ogg")
	town.call("say", "%d of the 3 bits of the barge's name." % pieces())
	keep()


## The sea has come in (strand.gd). She has something new for him once it is out again.
func sea_came_in() -> void:
	if folk.heard.has("st_burridge"):
		sea_in = true


func _something_new() -> bool:
	return sea_in and ground.tide == "low" and folk.heard.has("st_burridge") and burridge_got < HERS.size()


## Lit while she has something new for him, so that he can see it from along the beach.
func light_lamp() -> void:
	_lamp.visible = found_hatch and _something_new()


## What she says when he calls: her next thing for him if the sea has been, or the usual.
func _her_talk() -> String:
	if not folk.heard.has("st_burridge"):
		return "st_burridge"
	return HERS[burridge_got] if _something_new() else folk._next("st_burridge")


## The key to her front door, on its string, round his neck. Asked for twice, it is given once.
func give_key() -> void:
	if not GameState.has_item(KEY_ITEM):
		GameState.add_item(KEY_ITEM)
		PipWear.put_on(KEY_ITEM)


## Mrs Burridge answers her door, and has him in.
func call_on_her() -> void:
	if folk.talking or _busy:
		return
	_busy = true
	folk.talking = true
	folk.hush()
	var hole: Vector3 = dig.spots["d5"]["node"].position
	var first := not folk.heard.has("st_burridge_hatch")
	if not folk.quick and not GameState.has_item(KEY_ITEM):
		folk._knock.position = hole
		folk._knock.play()
		await _wait(0.6)
	if first:
		var her := TownFolk.body_for(StrandFolk.BURRIDGE)
		her.action = "idle"
		her.scale = Vector3.ONE * TownCrowd.SCALE
		her.position = hole + Vector3(0, -0.38, -0.1)
		var at: Vector3 = (town.get("pip") as TownWalker).position - hole
		her.rotation.y = atan2(at.x, at.z)
		add_child(her)
		var lid: Node3D = dig.spots["d5"]["thing"]
		var shut := lid.position
		var up := her.position.y
		var slow := 0.0 if folk.quick else 1.0
		her.position.y = up - 1.5 * slow
		folk.look_between((town.get("pip") as TownWalker).position, hole, 1.0)
		# the door slides off sideways, and she comes up out of the hole
		if slow > 0.0:
			var open := create_tween()
			open.tween_property(lid, "position", shut + Vector3(1.5, 0.1, 0.0), 0.6).set_trans(Tween.TRANS_SINE)
			open.tween_property(her, "position:y", up, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			await open.finished
		await folk.play("st_burridge_hatch")
		if slow > 0.0:
			var shuts := create_tween()
			shuts.tween_property(her, "position:y", up - 1.5, 0.5).set_trans(Tween.TRANS_SINE)
			shuts.tween_property(lid, "position", shut, 0.5).set_trans(Tween.TRANS_SINE)
			await shuts.finished
		her.queue_free()
	await fade(1.0, 0.35)
	var talk := _her_talk()
	var gift := HERS.find(talk)
	if gift >= 0:
		burridge_got = gift + 1
		sea_in = false
	if not folk.quick:
		var home := BeachHome.new(folk)
		home.ready_for_him = burridge_got
		add_child(home)
		await get_tree().process_frame
		fade(0.0, 0.5)
		await home.visit(talk)
		await fade(1.0, 0.35)
		home.queue_free()
	else:
		await folk.play(talk)
	if talk == HERS[2]:
		give_key()
	light_lamp()
	await fade(0.0, 0.5)
	if talk == "st_burridge":
		folk.look_between((town.get("pip") as TownWalker).position, folk.firefly.position, 0.8)
		await folk.play("st_burridge_left")
	folk.view = []
	folk.talking = false
	_busy = false
	if gift >= 0 and HERS_PAY[gift] > 0:
		folk.paid(HERS_PAY[gift])
	elif talk == HERS[2] and not folk.quick:
		town.call("say", "You've got Mrs Burridge's front door key.")
	keep()


# --- Up she comes -------------------------------------------------------------------------------------------------------------------------

func _up_she_comes() -> void:
	_busy = true
	folk.talking = true
	folk.cinematic = true
	_look_at_hole("anchor")
	await folk.play("st_anchor_up")
	dig.emptied("anchor")
	await fade(1.0, 0.5)
	var barge: StrandBarge = town.get("barge")
	var pip: TownWalker = town.get("pip")
	var homes := {}
	for id: String in LOOKING_ON:
		var n := folk.who(id)
		var at: Vector2 = LOOKING_ON[id]
		homes[id] = [n["pos"], n["turn"], n["until"], n["pace"]]
		n["pace"] = 0.0
		n["until"] = INF
		_stand(n, folk._on(at), TownFolk._towards(at, Vector2(168, 130)))
	pip.put(folk._on(WATCH))
	pip.look.rotation.y = TownFolk._towards(WATCH, Vector2(170, 132))
	town.call("rush", "high", 5.0)
	folk.view = []
	folk.film = _angle(Vector3(139, 8.5, 97), Vector3(163, 3.0, 128))
	await fade(0.0, 0.6)
	var her := [null]
	var moves := func(to: float, secs: float) -> void:
		if her[0] != null:
			(her[0] as Tween).kill()
		if folk.quick:
			return
		her[0] = create_tween()
		(her[0] as Tween).tween_method(func(t: float) -> void:
			barge.lie(t)
			folk.aboard_moves(), float(barge.get_meta("lies", 0.0)), to, secs).set_trans(Tween.TRANS_SINE)
		barge.set_meta("lies", to)
	_play("res://assets/audio/pokes/drum_low.ogg")
	await folk.play("st_float", func(i: int, text: String) -> void:
		if i == 0:
			barge.let_go()
			moves.call(0.34, 4.5)
		elif text.begins_with("(The lanterns"):
			folk.film = _angle(Vector3(146, 6.5, 118), Vector3(166, 5.0, 132))
			_light_up(barge)
			if not folk.quick and day_two():   # it is evening, and that is why they look so well
				TownDusk.of(town).turn("dusk", 9.0)
		elif text.begins_with("Welcome"):
			folk.film = _angle(Vector3(150, 5.5, 126), Vector3(167, 4.6, 138))
		elif text.begins_with("Look at the beach"):
			folk.film = _angle(Vector3(136, 15, 92), Vector3(176, 0, 134))
			moves.call(1.0, 6.5), func(box: DialogueBox) -> void:
				# what is said has to be there to see, however fast he presses
				box.beats[box.line_with("She's UP")] = _settled.bind(her)
				box.beats[box.line_with("nothing in the middle")] = _settled.bind(her))
	await fade(1.0, 0.6)
	if her[0] != null:
		(her[0] as Tween).kill()   # or it would go on carrying her, mooring or no
	done = true
	_moor()
	folk.film = []
	folk.frame_two(folk.who("pennick")["pos"], folk.who("pennick"))
	await fade(0.0, 0.5)
	await folk.play("st_bargehand")
	await fade(1.0, 0.3)
	for id: String in homes:
		var n := folk.who(id)
		_stand(n, homes[id][0], homes[id][1])
		n["until"] = 0.0
		n["pace"] = homes[id][3]
	folk.view = []
	folk.cinematic = false
	folk.barge_moved()
	folk.show_duchess(true)
	await fade(0.0, 0.5)
	folk.paid(PAID)
	folk.look_between(pip.position, folk.firefly.position, 0.8)
	await folk.play("st_home")
	folk.view = []
	folk.talking = false
	_busy = false
	keep()


## The sea is as far up as it is coming, and she has stopped moving.
func _settled(her: Array) -> void:
	var end := Time.get_ticks_msec() + 12000
	while is_inside_tree() and Time.get_ticks_msec() < end and (ground.level < float(TownGround.LEVELS["high"]) - 0.03 or (her[0] != null and (her[0] as Tween).is_running())):
		await get_tree().process_frame


func _stand(n: Dictionary, at: Vector3, turn: float) -> void:
	(n["body"] as Node3D).position = at
	(n["body"] as Node3D).rotation.y = turn
	n["pos"] = at
	n["turn"] = turn


func _light_up(barge: StrandBarge) -> void:
	if folk.quick:
		return
	create_tween().tween_method(func(n: int) -> void: barge.light(n), 0, barge.lamps.size(), 3.2)


func _angle(eye: Vector3, at: Vector3) -> Array:
	return [Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP), 46.0]


## Afloat by the pier, and the sand where she lay is anybody's.
func _moor() -> void:
	(town.get("barge") as StrandBarge).set_afloat(true)
	town.call("clear_barge_plot")


func fade(to: float, secs: float) -> void:
	if folk.quick:
		_fade.color.a = 0.0
		return
	var t := create_tween()
	t.tween_property(_fade, "color:a", to, secs)
	await t.finished


func _wait(secs: float) -> void:
	if not folk.quick:
		await get_tree().create_timer(secs).timeout


func _play(file: String) -> void:
	if not folk.quick:
		_sound.stream = load(file)
		_sound.play()


# --- Things made by script -----------------------------------------------------------------------------------------------------------------

func _bit(mesh: Mesh, colour: Color, at: Vector3, turn: Vector3, on: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = BeachThings.shade(colour)
	mi.position = at
	mi.rotation = turn
	on.add_child(mi)
	return mi


## A piece of the barge's name board, standing up out of the sand on its broken end.
func _name_board(words: String) -> Node3D:
	var n := Node3D.new()
	var lean := Node3D.new()
	lean.rotation = Vector3(-0.25, PI, 0.16)
	n.add_child(lean)
	var board := BoxMesh.new()
	board.size = Vector3(1.25, 0.62, 0.08)
	_bit(board, Color("2f5f7a"), Vector3(0, 0.5, 0), Vector3.ZERO, lean)
	var edge := BoxMesh.new()
	edge.size = Vector3(1.25, 0.07, 0.11)
	for y: float in [0.22, 0.78]:
		_bit(edge, Color("e0b64a"), Vector3(0, y, 0), Vector3.ZERO, lean)
	var l := Label3D.new()
	l.text = words
	l.font_size = 64
	l.pixel_size = 0.005
	l.outline_size = 0
	l.modulate = Color("f6ead0")
	l.position = Vector3(0, 0.5, 0.05)
	UIStyle.paint_sign(l, "notice")
	lean.add_child(l)
	return n


func _hat() -> Node3D:
	var n := Node3D.new()
	var brim := CylinderMesh.new()
	brim.top_radius = 0.34
	brim.bottom_radius = 0.34
	brim.height = 0.04
	_bit(brim, Color("d9b25f"), Vector3(0, 0.3, 0), Vector3(0.1, 0, 0), n)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.16
	crown.bottom_radius = 0.2
	crown.height = 0.2
	_bit(crown, Color("d9b25f"), Vector3(0, 0.41, 0), Vector3(0.1, 0, 0), n)
	return n


## A front door, having a lie down.
func _hatch() -> Node3D:
	var n := Node3D.new()
	var door := BeachThings.make("door", 1.7, 0.016, 60.0)
	door.rotation = Vector3(-PI * 0.5, 0, 0)
	door.position = Vector3(0, 0.12, 0.85)
	n.add_child(door)
	return n


## A little lamp on a stick, stood by her hatch.
func _hatch_lamp() -> Node3D:
	var n := Node3D.new()
	n.position = (dig.spots["d5"]["node"] as Node3D).position + Vector3(1.15, 0, 0.9)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.035
	stick.bottom_radius = 0.045
	stick.height = 1.5
	_bit(stick, Color("7d5a3c"), Vector3(0, 0.6, 0), Vector3(0, 0, 0.06), n)
	var glass := CylinderMesh.new()
	glass.top_radius = 0.17
	glass.bottom_radius = 0.21
	glass.height = 0.36
	_bit(glass, Color.WHITE, Vector3(-0.05, 1.46, 0), Vector3.ZERO, n).material_override = BeachThings.glow(Color("ff8a2b"))
	var lid := CylinderMesh.new()
	lid.top_radius = 0.03
	lid.bottom_radius = 0.28
	lid.height = 0.14
	_bit(lid, Color("56708a"), Vector3(-0.05, 1.71, 0), Vector3.ZERO, n)
	return n


func _anchor() -> Node3D:
	var n := Node3D.new()
	var a := BeachThings.make("anchor", 2.0, 0.02, 90.0)
	a.rotation = Vector3(0.1, 0.5, 0.25)
	n.add_child(a)
	return n


# --- Checking it ------------------------------------------------------------------------------------------------------------------------------

## The whole quest, with nothing shown: the digging as somebody with two paws and no great hurry would do it, and the talks in the wrong order too.
func check(ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	# the digging's own rules
	var h := BeachDig.Hole.new(10)
	ok.call(h.paw(-1) == "dug" and h.paw(-1) == "same" and h.depth == 1.0, "the same paw twice digs nothing")
	h.wait(2.0, 0.0)
	var slow := h.depth
	h.depth = 8.0
	h.wait(1.0, 0.0)
	var far := 8.0 - h.depth
	h.depth = 8.0
	h.wait(1.0, 1.0)
	ok.call(slow == 0.0 and 8.0 - h.depth > far * 2.0, "sand slides back when he rests, and faster by the sea: %.1f and %.1f a second" % [far, 8.0 - h.depth])
	h = BeachDig.Hole.new(10, [3.0])
	for i in 12:
		h.paw(-1 if i % 2 == 0 else 1)
	ok.call(h.depth == 3.0 and h.baked() and h.fart() and not h.baked(), "baked sand stops him, and a fart goes through it")
	h = BeachDig.Hole.new(20, [], [5.0])
	for i in 7:
		h.paw(-1 if i % 2 == 0 else 1)
	ok.call(h.depth < 5.0 and h.tug > 0.0, "digging while it pulls loses ground: %.1f" % h.depth)
	# every talk there is can be found
	var missing: Array[String] = []
	for id: String in ["st_arrive", "st_signs", "st_duchess_name", "st_piece_first", "st_piece_the", "st_piece_pair", "st_piece_us", "st_pieces_done", "st_bell_first", "st_crust_first", "st_tide_beat", "st_anchor_up", "st_float", "st_bargehand", "st_home", "st_bench", "st_bench_again",
			"st_door_1", "st_passing_1"]:
		if not folk.has(id):
			missing.append(id)
	ok.call(missing.is_empty(), "every scene has its lines %s" % [missing])
	# in order
	ok.call(next_step().contains("Duchess") and targets().size() == 1, "it starts by sending him to the Duchess")
	await folk.talk(folk.who("duchess"))
	ok.call(folk.said[-1] == "st_duchess" and targets()[0]["id"] == "pennick", "the Duchess sends him to Mr Pennick")
	await folk.talk(folk.who("pennick"))
	ok.call(folk.said[-1] == "st_pennick_form" and targets().size() == 3, "who sends him to dig: %s" % folk.said[-1])
	town.call("set_tide", "high", true)
	ok.call(dig.near(dig.spots["d2"]["node"].position) == "" and next_step().contains("bench"), "nothing can be dug with the sea over it, and the strip says to wait")
	town.call("set_tide", "low", true)
	for id: String in ["d3", "d2", "d1", "d4", "d5"]:
		await _bot(id, ok)
	ok.call(pieces() == 3 and found_mossop and found_hatch and folk.heard.has("st_burridge"), "three pieces, a grandad and a front door")
	ok.call(near(pip.position) != "anchor" and not _may_lift(), "the anchor waits until somebody asks")
	await folk.talk(folk.who("duchess"))
	ok.call(signed and targets()[0]["id"] == "larkin", "the Duchess signs for the front half")
	await folk.talk(folk.who("larkin"))
	ok.call(folk.heard.has("st_larkin_anchor") and folk.heard.has("st_larkin"), "Mr Larkin says hello first, then where the anchor is")
	await _bot("anchor", ok)
	for i in 30:
		await get_tree().physics_frame
	ok.call(done and next_step() == "" and targets().is_empty(), "the barge is off")
	ok.call(folk.who("larkin")["pos"].distance_to((town.get("barge") as StrandBarge).transform * StrandFolk.DECKED) < 0.5, "and Mr Larkin went with it")
	town.call("set_tide", "low", true)
	ok.call(ground.can_walk(Vector2(168, 136)), "the sand where it lay can be walked on")
	for id: String in ["duchess", "pennick", "larkin", "twill", "tuffet", "mossop"]:
		folk.show_mossop(true)
		for i in 4:
			await folk.talk(folk.who(id))
		ok.call(folk.heard.has("st_%s_after" % id), "%s has something to say about it" % id)
	await _check_burridge(ok)
	ok.call(folk.heard.has("st_duchess_letters"), "and she lets slip about the letters")
	folk.settle_bix()
	folk.talk_to_bix()
	ok.call(folk.said[-1] == "st_bix_lamp", "Bix has moved: %s" % folk.said[-1])


## Calling on Mrs Burridge again and again: nothing new until the sea has been, then one thing for each tide, and no more after the key.
func _check_burridge(ok: Callable) -> void:
	sea_in = false
	burridge_got = 0
	await call_on_her()
	ok.call(burridge_got == 0 and not folk.said[-1] in HERS and not _lamp.visible, "straight back at Mrs Burridge's: nothing new (%s)" % folk.said[-1])
	for i in HERS.size():
		town.call("set_tide", "high", true)
		ok.call(sea_in and not _lamp.visible, "the sea is in, and her lamp waits for it to go out")
		town.call("set_tide", "low", true)
		ok.call(_lamp.visible and GameState.has_item(KEY_ITEM) == false, "the lamp is lit for her next thing")
		var had := GameState.pebbles
		await call_on_her()
		ok.call(folk.said[-1] == HERS[i] and GameState.pebbles - had == HERS_PAY[i] and not _lamp.visible, "after tide %d: %s, %d pebbles" % [i + 1, folk.said[-1], GameState.pebbles - had])
	ok.call(GameState.has_item(KEY_ITEM) and PipWear.on("neck") == KEY_ITEM and offer("hatch") == "go in", "he has her key round his neck, and needn't knock")
	town.call("set_tide", "high", true)
	town.call("set_tide", "low", true)
	await call_on_her()
	ok.call(not folk.said[-1] in HERS and GameState.item_count(KEY_ITEM) == 1, "one key, and the usual talk after: %s" % folk.said[-1])


## Digs one up, about as fast as a person does.
func _bot(id: String, ok: Callable) -> void:
	var pip: TownWalker = town.get("pip")
	var at: Vector2 = dig.spots[id]["at"]
	town.call("put_pip", at + Vector2(-1.6, 0))
	ok.call(near(pip.position) == id, "he can stand at %s and dig: near '%s' from %s" % [id, near(pip.position), pip.position])
	dig.begin(id)
	var h: BeachDig.Hole = dig.spots[id]["hole"]
	var secs := 0.0
	var side := 1
	while dig.active == id and secs < 90.0:
		if h.baked():
			dig.fart()
		elif h.tug <= 0.0:
			dig.paw(side)
			side = -side
		secs += 0.2
		if dig.active == id:
			h.wait(0.2, 0.0)
	ok.call(dig.active == "" and secs < 60.0, "%s is up in %.0f s" % [id, secs])
	for i in 20:
		await get_tree().process_frame


func acts() -> Array[String]:
	var out: Array[String] = ["duchess", "pennick", "larkin", "twill", "tuffet", "mossop", "d1", "d2", "d3", "d4", "d5", "anchor", "half", "tide", "hatch"]
	out.append_array(helping.acts())
	return out


func act(what: String) -> void:
	match what:
		"tide":
			town.call("set_tide", "low" if ground.tide == "high" else "high", true)
		"bunting", "chair", "wadley", "towel", "dot", "x":
			await helping.act(what)
		"hatch":
			town.call("put_pip", ground.pin("d5") + Vector2(-1.2, 0))
			if near((town.get("pip") as Node3D).position) == "hatch":
				await use("hatch")
		"d1", "d2", "d3", "d4", "d5", "anchor", "half":   # half: he starts on one, and the sea has it back
			var id := "d2" if what == "half" else what
			town.call("put_pip", dig.spots[id]["at"] + Vector2(-1.6, 0))
			if near((town.get("pip") as Node3D).position) != id:
				return
			if id == "anchor" and not _may_lift():
				await use(id)
			elif what == "half":
				dig.begin(id)
				for i in 6:
					dig.paw(-1 if i % 2 == 0 else 1)
				dig._finish("left")
			else:
				await _bot(id, func(_yes: bool, _what: String) -> void: pass)
		_:
			if not folk.who(what).is_empty() and not folk.who(what).has("gone"):
				await folk.talk(folk.who(what))
