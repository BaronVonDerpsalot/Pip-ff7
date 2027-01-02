class_name DivideQuest
extends TownQuest
## The Jammed Gate, The Divide's main quest (THE-368, docs/plans/divide-story.md): three handles for the winch house's levers, the harbour drained
## and flooded, the murk farted off the hinges, and the gate down for good as the bridge. The talks are in lines/divide.txt; which of them somebody
## says next is divide_folk.gd's, which asks here how far Pip has got. The first two handles come in either order, and before he knows what they are for.
## How far he has got is kept in the player's save (GameState.towns), as the race's memory is (KartMemory).

const STUCK := -0.45                 ## the water while the gate is jammed: the west bank bare mud, the east still under water
const DECK := Vector3(107.1, 0, 197.0)
const MUD_SPOT := Vector2(112.6, 190.6)
const HINGE_REACH := 17.0            ## a fart from the winch house's deck will do
const LEVERS: Array[Array] = [["flood", "FLOOD", 195.8], ["drain", "DRAIN", 197.1], ["hold", "HOLD", 198.4]]
const RUST := Color("6b4a35")
const PROP := Color("8a6a49")
const ROD := Color("b08d4c")
const MUDDY := Color("4d3b2a")

const KEY := "divide"
const GATE := "divide_gate"          ## the main quest, in lines/quests.txt
## The other quests here, and who to see about each.
const ASKERS := {"divide_sign": "cuthbert", "divide_washing": "nettle", "divide_posy": "posy", "divide_dig": "wilf"}
## What each handle is called in Pip's bag (lines/menu.cfg), for as long as he is carrying it.
const IN_BAG := {"flood": "fishing_rod", "drain": "washing_prop", "hold": "muddy_handle"}

# what has happened, as it is kept
var has_drain := false               ## Nettle's prop
var has_flood := false               ## the Mudge children's rod
var has_hold := false                ## out of the mud
var owned_up := false                ## Dilly has said where the third one is
var drained := false
var flooded := false
var held := false                    ## the water is where he wants it: only the murk is left
# and `done`, TownQuest's: the bridge is down
var morning := false                 ## the footprints have been seen
var sign_said := ""                  ## which words Pip gave Cuthbert
var washed := 0                      ## goes at Get the Washing In
var put_drain := false               ## the handle is in its lever at the winch house, pulled or not
var put_flood := false
var put_hold := false
var wobbled := false                 ## a toot at the hinges has only wobbled the murk
var stinks := false                  ## Pip knows Stink cloud, out of Tolliver's soup

var town: Node3D
var folk: DivideFolk
var ground: TownGround
var game: WashingGame
var tad: TadDay                      ## the flypast, the landing, and home to bed (THE-362)
var _old := false                    ## the bridge came down on a day before this one
var _pivots := {}                    ## lever id -> what turns
var _sticks := {}                    ## lever id -> its handle, when it has one
var _in_mud: Node3D
var _prints: Node3D
var _fade: ColorRect
var _sound := AudioStreamPlayer.new()
var _boat: Node3D                    ## Captain Oakes's
var _pennant: Node3D


func _init(for_town: Node3D, with_folk: DivideFolk) -> void:
	town = for_town
	folk = with_folk
	ground = town.get("ground")
	name = "DivideQuest"


func _ready() -> void:
	tad = TadDay.new(self)
	recall()
	_old = done and not tad.evening()
	_sound.bus = GameSettings.bus("Effects")
	add_child(_sound)
	_build_levers()
	_build_mud_handle()
	_find_boat()
	_point_to_the_isles()
	_build_fade()
	_show()
	add_child(tad)


# --- Remembering ------------------------------------------------------------------------------------------------------------------

const KEPT: Array[String] = ["has_drain", "has_flood", "has_hold", "owned_up", "drained", "flooded", "held", "done", "morning", "sign_said", "washed", "put_drain", "put_flood", "put_hold", "wobbled", "stinks"]


func recall() -> void:
	var raw: Dictionary = GameState.towns.get(KEY, {})
	if not raw.is_empty() and not bool(town.get("_auto")):
		for k in KEPT:
			if raw.has(k):
				set(k, type_convert(raw[k], typeof(get(k))))
		for id: String in raw.get("heard", {}):
			folk.heard[id] = int(raw["heard"][id])
		if folk.heard.has("dv_arrive") and not folk.heard.has("dv_tad_flypast"):
			_before_tad()
		folk._arrived = folk.heard.has("dv_arrive")
		tad.recall()
		for id: String in DivideFolk.PAYS:
			folk.murk_eyes(id)


## Kept from before Tad had any scenes (up to Pip Divide 12): back to the empty harbour at the latest, so that he can come.
func _before_tad() -> void:
	for id: String in ["dv_arrive_sight", "dv_arrive", "dv_arrive_quarrel", "dv_arrive_after", "dv_tolliver_gate", "dv_hold_found", "dv_flood", "dv_gate_murk", "dv_gate_down", "dv_gate_cousins", "dv_morning_after"]:
		folk.heard.erase(id)
	for k: String in ["has_hold", "flooded", "held", "done", "morning"]:
		set(k, false)
	put_hold = false
	wobbled = false
	stinks = false
	sign_said = ""
	washed = 0


## The bag holds the handles he has and hasn't put in a lever.
func bag() -> void:
	var carried := unfitted()
	for id: String in IN_BAG:
		var item: String = IN_BAG[id]
		if carried.has(id) and not GameState.has_item(item):
			GameState.add_item(item)
		elif not carried.has(id):
			GameState.remove_item(item, GameState.item_count(item))


func keep() -> void:
	bag()
	if (folk.quick and not folk.remembers) or bool(town.get("_auto")):
		return
	var all := {"heard": folk.heard.duplicate()}
	for k in KEPT:
		all[k] = get(k)
	GameState.towns[KEY] = all
	QuestLog.refresh()


## Everything as it was before he ever came.
func forget() -> void:
	tad.forget()
	GameState.towns.erase(KEY)
	QuestLog.forget_town(KEY)
	for item: String in IN_BAG.values():
		GameState.remove_item(item, GameState.item_count(item))


# --- For TownGuide --------------------------------------------------------------------------------------------------------------------

const PEOPLE := {"tad": "Tad", "archduke": "The Archduke", "duchess": "The Duchess", "tolliver": "Mr Tolliver", "nettle": "Nettle",
		"dilly": "Dilly", "posy": "Posy", "biff": "Biff", "tuck": "Mrs Tuck", "cuthbert": "Cuthbert", "wilf": "Wilf", "enid": "Enid"}

func town_id() -> String:
	return KEY


func main_id() -> String:
	return GATE


func goes_on() -> bool:
	return tad.evening() or TadDay.later_evening()


func place_words(_id: String) -> String:
	return "Tad's garage"


func people() -> Dictionary:
	return PEOPLE


# --- How far he has got -----------------------------------------------------------------------------------------------------------

func handles() -> int:
	return int(has_drain) + int(has_flood) + int(has_hold)


## Dilly has something to say, halfway over.
func dilly_owes() -> bool:
	return has_drain and has_flood and not owned_up


## Where the quest needs the water, or "" when it doesn't mind (a race may leave it high or low).
func tide() -> String:
	if done or not drained:
		return ""
	return "high" if flooded else "low"


## The gate is jammed, so the middle tide isn't the middle.
func stuck() -> bool:
	return not done and not ground.freed


## What to do next, for the strip under the map (TownGuide.lines).
func next_step() -> String:
	if goes_on():
		return tad.next_step()
	if done:
		# what else there is to do is in lines/quests.txt
		return "See how the big gate is doing this morning." if _morning_to_see() else ""
	if held:
		return "That needs a stronger fart. Ask Mr Tolliver about the soup." if wants_soup() else "Fart on the purple stuff."
	if not unfitted().is_empty() and folk.heard.has("dv_winch_empty"):
		return "Put %s in at the winch house." % ("the handle" if unfitted().size() == 1 else "the handles")
	if flooded:
		return "Pull the Hold lever."
	if has_hold:
		return "Pull the Flood lever at the winch house."
	if drained:
		return "Get the last handle out of the mud by the winch house."
	if owned_up:
		return "Pull the Drain lever at the winch house."
	# the handles and the levers can be found before anybody has said what they are for
	if folk.heard.has("dv_winch_empty") and not folk.explained():
		return "Ask at the toll hut what's happened here."
	if dilly_owes():
		return "One handle to go. Take the ferry with Dilly."
	if folk.heard.has("dv_winch_empty"):
		return "Find three handles for the winch house. You've got %d." % handles()
	if not folk.heard.has("dv_arrive_after"):   # nobody has told him about a gate yet
		return "Have a look round the town by the sea."
	if not folk.explained():
		return "Ask at the toll hut what's happened here."
	return "Find out what's jammed the big gate. Try the winch house, by the harbour mouth."


## Where each quest under way is sending him, for TownGuide: {at, id, quest, kind ("step" | "talk" | "trouble"), hunt, lift}. `quest` is its id in
## lines/quests.txt, GATE for the main one (which is where `next_step` sends him), or "" for something there if he fancies, never the way to go.
## `hunt`: something he has to find, so the mark only gets him close and Firefly does the rest.
func targets() -> Array[Dictionary]:
	var out := _gate_targets()
	for t in out:
		t["quest"] = GATE
	var race := town.get("race") as KartTown
	if not tad.evening() and race != null and race.garage_open() and KartGarage.lesson_due(race.memory) != "":
		out.append({"at": race._hut.position, "id": "garage", "kind": "step", "quest": "", "lift": 3.6})
	for id: String in ASKERS:
		var n := folk.who(ASKERS[id])
		if QuestLog.is_active(id) and not n.is_empty():
			out.append({"at": (n["body"] as Node3D).position, "id": ASKERS[id], "quest": id, "kind": "trouble" if folk.trouble.needs(ASKERS[id]) else "talk"})
	return out


func _gate_targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var folks := func(ids: Array, kind := "talk") -> void:
		for id: String in ids:
			var n := folk.who(id)
			if not n.is_empty() and not n.has("gone"):
				out.append({"at": (n["body"] as Node3D).position, "id": id, "kind": kind})
	var winch := {"at": Vector3(108.6, TownGround.LAND + TownGround.LIFT, 197.1), "id": "winch", "kind": "step", "lift": 3.2}
	if tad.evening():
		folks.call(["archduke", "duchess"])
		return out
	if TadDay.later_evening():
		folks.call(["tad"])
		return out
	if done:
		if _morning_to_see():
			var gate: Vector2 = town.get("_hinges")[0]["foot"]
			out.append({"at": Vector3(gate.x, TownGround.LAND + TownGround.LIFT, gate.y), "id": "gate", "kind": "step", "lift": 3.2})
		return out
	if held:
		if wants_soup():
			folks.call(["tolliver"])
		else:
			var i := 0
			for h: Dictionary in town.get("_hinges"):
				var foot: Vector2 = h["foot"]
				out.append({"at": Vector3(foot.x, TownGround.LAND, foot.y), "id": "hinge%d" % i, "kind": "step"})
				i += 1
	elif (not unfitted().is_empty() and folk.heard.has("dv_winch_empty")) or flooded or has_hold:
		out.append(winch)
	elif drained:
		out.append({"at": Vector3(MUD_SPOT.x, ground.height(MUD_SPOT), MUD_SPOT.y), "id": "mud", "kind": "item", "hunt": true, "lift": 1.8})
	elif owned_up:
		out.append(winch)
	elif dilly_owes():
		folks.call(["dilly"])
	elif folk.heard.has("dv_winch_empty") and not folk.explained():
		folks.call(["tolliver"])
	elif folk.heard.has("dv_winch_empty"):
		if not has_drain:
			folks.call(["nettle"], "item")
			out[-1]["hunt"] = true
		if not has_flood:
			for n: Dictionary in folk.folk:
				if n.has("mudge"):
					out.append({"at": (n["body"] as Node3D).position, "id": "mudge", "kind": "item", "hunt": true})
					break
	elif not folk.heard.has("dv_arrive_after"):
		if not folk.heard.has("dv_arrive"):
			out.append({"at": Vector3(DivideFolk.GATE.x, ground.stand(DivideFolk.GATE, -INF), DivideFolk.GATE.y), "id": "gate", "kind": "step"})
	elif not folk.explained():
		folks.call(["tolliver"])
	else:
		out.append(winch)
	return out


## Anything to forget?
func begun() -> bool:
	return folk.heard.size() > 0


## The Archduke has seen him come down with a handle, or the Duchess has, and hasn't said so yet.
func owes(id: String) -> bool:
	return not done and folk.explained() and not folk.heard.has("dv_%s_caught" % id) and (has_drain if id == "archduke" else has_flood)


## Neither cousin is waiting for Pip somewhere, or on the way back, or has something to say about a handle.
func cousins_free() -> bool:
	return _errands.is_empty() and not done and not owes("archduke") and not owes("duchess")


## The handles he's carrying and hasn't put in their levers yet. Any goes in at any time; the gate wants all three.
func unfitted() -> Array[String]:
	var carried: Array[String] = []
	if has_drain and not (put_drain or drained):
		carried.append("drain")
	if has_flood and not (put_flood or flooded):
		carried.append("flood")
	if has_hold and not (put_hold or held):
		carried.append("hold")
	return carried


# --- What stands there ------------------------------------------------------------------------------------------------------------

## Three stubs along the winch house's wall, each with its word over it.
func _build_levers() -> void:
	var y := TownGround.LAND + TownGround.LIFT
	folk._box(Vector3(0.5, 0.16, 4.1), RUST, Vector3(109.1, y + 0.08, 197.1), Vector3.ZERO, self)
	for l in LEVERS:
		var pivot := Node3D.new()
		pivot.position = Vector3(109.05, y + 0.16, l[2])
		add_child(pivot)
		folk._pole(0.075, 0.065, 0.34, Color("4a4a50"), Vector3(0, 0.17, 0), Vector3.ZERO, pivot)
		folk._box(Vector3(0.2, 0.09, 0.2), Color("4a4a50"), Vector3(0, 0.36, 0), Vector3.ZERO, pivot)
		pivot.rotation.z = 0.32   # leaning out from the wall
		_pivots[l[0]] = pivot
		var stick := Node3D.new()
		stick.position.y = 0.38
		pivot.add_child(stick)
		_dress_stick(stick, l[0])
		_sticks[l[0]] = stick
		folk._box(Vector3(0.05, 0.34, 1.1), Color("efe2bd"), Vector3(109.42, y + 1.72, l[2]), Vector3.ZERO, self)
		var word := Label3D.new()
		word.text = l[1]
		word.font_size = 60
		word.pixel_size = 0.0042
		word.outline_size = 0
		word.modulate = Color("4a2c22")
		word.position = Vector3(109.385, y + 1.72, l[2])
		word.rotation.y = -PI * 0.5
		UIStyle.paint_sign(word, "shop")
		add_child(word)


## Each handle still looks like what it has been: a washing prop, a fishing rod, something out of the harbour.
func _dress_stick(stick: Node3D, id: String) -> void:
	match id:
		"drain":
			folk._pole(0.04, 0.05, 1.0, PROP, Vector3(0, 0.5, 0), Vector3.ZERO, stick)
			for side: float in [-1.0, 1.0]:   # the fork that held the line
				folk._pole(0.025, 0.02, 0.24, PROP, Vector3(0, 1.08, 0.06 * side), Vector3(0.5 * side, 0, 0), stick)
		"flood":
			folk._pole(0.045, 0.02, 1.35, ROD, Vector3(0, 0.67, 0), Vector3.ZERO, stick)
			folk._pole(0.08, 0.08, 0.08, Color("b8483f"), Vector3(-0.07, 0.3, 0), Vector3(0, 0, PI * 0.5), stick)
		"hold":
			folk._pole(0.05, 0.05, 0.95, MUDDY, Vector3(0, 0.47, 0), Vector3.ZERO, stick)
			folk._pole(0.075, 0.075, 0.1, MUDDY, Vector3(0, 0.95, 0), Vector3.ZERO, stick)


func _build_mud_handle() -> void:
	_in_mud = Node3D.new()
	_in_mud.position = Vector3(MUD_SPOT.x, ground.height(MUD_SPOT) + 0.12, MUD_SPOT.y)
	_in_mud.rotation = Vector3(0.35, 0.6, 0.45)
	add_child(_in_mud)
	_dress_stick(_in_mud, "hold")
	var glint := DriftLight.glow(1.1, Color("ffd27a"))   # so that a stick in the mud can be found
	glint.position.y = 1.0
	_in_mud.add_child(glint)


## The Reed Hop sits behind trees and nothing said it was there: a board and a lamp at each end, by Tanners' Back.
func _point_to_the_isles() -> void:
	for sign: Array in [[Vector2(21.5, 151.5), Vector2(25.0, 149.0)], [Vector2(32.0, 195.5), Vector2(36.0, 190.0)]]:
		var at: Vector2 = sign[0]
		var to: Vector2 = (sign[1] as Vector2) - at
		var board := folk._board("REED ISLES\nwhen the tide's out", Vector3(at.x, ground.stand(at, -INF), at.y), atan2(to.x, to.y), 2.1)
		var back := (board.get_child(-1) as Label3D).duplicate() as Label3D   # it reads from the path either way
		back.position.z = 0.005
		back.rotation = Vector3(0, PI, -0.03)
		board.add_child(back)
		var lamp := DriftLight.glow(0.4, Color("ffd27a"))
		lamp.position = Vector3(1.25, 1.9, 0)
		board.add_child(lamp)


## The skiff out on the mud that her telescope points at, with a pennant to know it by.
func _find_boat() -> void:
	var houses := town.get("_houses") as PlankHouses
	for b in houses._afloat:
		if b.get_meta("model") == "skiff" and (_boat == null or b.position.distance_to(Vector3(81, 0, 157)) < _boat.position.distance_to(Vector3(81, 0, 157))):
			_boat = b
	houses.wear(_boat, houses._afloat_skins["red"])
	_pennant = Node3D.new()
	_boat.add_child(_pennant)
	folk._pole(0.05, 0.035, 2.6, PROP, Vector3(0, 1.4, 0), Vector3.ZERO, _pennant)
	var flag := PrismMesh.new()
	flag.size = Vector3(0.5, 0.9, 0.03)
	folk._thing(flag, Color("f2ead6"), Vector3(0.48, 2.4, 0), Vector3(0, 0, -PI * 0.5), _pennant)
	for c in _pennant.get_children():
		(c as MeshInstance3D).visibility_range_end = 0.0


func _build_fade() -> void:
	var over := CanvasLayer.new()
	over.layer = 98
	add_child(over)
	_fade = ColorRect.new()
	_fade.color = Color(0.06, 0.05, 0.10, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_fade)


## Is Captain Oakes' boat afloat?
func bobbing() -> bool:
	return _boat != null and ground.level > ground.height(Vector2(_boat.position.x, _boat.position.z)) + 0.3


## Puts every prop as the story has it.
func _show() -> void:
	folk.cuthbert_waits()
	bag()
	for id: String in _sticks:
		var pulled: bool = {"drain": drained, "flood": flooded, "hold": held}[id]
		(_sticks[id] as Node3D).visible = pulled or bool({"drain": put_drain, "flood": put_flood, "hold": put_hold}[id])
		(_pivots[id] as Node3D).rotation.z = 1.05 if pulled else 0.32
	_in_mud.visible = drained and not has_hold
	folk.washing_is(has_drain)
	folk.rod_is(has_flood)
	folk.water_is(drained and not flooded and not done, flooded or done)
	if _old and _prints == null:
		_build_prints()


func _process(_delta: float) -> void:
	if not folk.away and _boat != null and ground.level > ground.height(Vector2(_boat.position.x, _boat.position.z)) + 0.3:   # she bobs
		var t := Time.get_ticks_msec() / 1000.0
		_boat.position.y = ground.level - 0.14 + 0.07 * sin(t * 1.7)
		_boat.rotation.z = 0.05 * sin(t * 1.3)
	else:
		_boat.rotation.z = 0.0


# --- What Talk does here -----------------------------------------------------------------------------------------------------------

## "levers", "handle" or "" for nothing of the quest's.
func near(pip: Vector3) -> String:
	if _in_mud.visible and Vector2(pip.x, pip.z).distance_to(MUD_SPOT) < 2.6:
		return "handle"
	if Vector2(pip.x - 108.3, pip.z - 197.1).length() < 2.7 and pip.y > 1.0:
		return "levers"
	return ""


func offer(what: String) -> String:
	if what == "handle":
		return "pull it out"
	if done:
		return "the levers"
	if not unfitted().is_empty():
		return "fit the handle" if unfitted().size() == 1 else "fit the handles"
	if not folk.heard.has("dv_winch_empty") or not owned_up or (drained and not has_hold) or held:
		return "look at the levers"
	return "pull %s" % ("Drain" if not drained else "Flood" if not flooded else "Hold")


func use(what: String) -> void:
	if folk.talking:
		return
	folk.talking = true
	folk.hush()
	if what == "handle":
		await _pull_it_out()
	else:
		await _levers()
	folk.view = []
	folk.talking = false
	_show()
	keep()


func _levers() -> void:
	folk._turn_pip(Vector3(109.0, 1.5, 197.1))
	if done:
		await _pick_a_tide()
		return
	_look(Vector3(104.4, 3.4, 193.9), Vector3(108.6, 2.0, 197.4))
	if not folk.heard.has("dv_winch_empty"):
		if owned_up:   # Dilly has told him what the sticks are, and where the third one went
			await folk.play("dv_winch_two")
			folk.heard["dv_winch_empty"] = 1
		else:
			await folk.play("dv_winch_empty")
			if handles() > 0:
				await folk.play("dv_winch_early")
		await _fit()
		if owned_up:   # he has come with everything he needs
			await _drain()
		return
	await _fit()
	if not owned_up or (drained and not has_hold):
		await folk.play("dv_winch_waiting")
	elif not drained:
		await _drain()
	elif not flooded:
		await _flood()
	elif not held:
		await _hold()
	else:
		_look_at_murk()
		await folk.play("dv_gate_murk")


func _pick_a_tide() -> void:
	_look(Vector3(104.4, 3.4, 193.9), Vector3(108.6, 2.0, 197.4))
	var to: int = await folk.play("dv_levers")
	if to < 0 or to > 2:
		return
	var id: String = ["flood", "drain", "hold"][to]
	await _throw(id)
	town.call("set_tide", ["high", "low", "mid"][to])
	town.call("say", "")
	_look(Vector3(103.5, 8.5, 203.0), Vector3(88, -1.0, 160))
	await _wait(2.6)


## Whatever he's carrying goes into its lever, and stays there.
func _fit() -> void:
	for id: String in unfitted():
		set("put_" + id, true)
		var stick: Node3D = _sticks[id]
		stick.visible = true
		if folk.quick:
			continue
		stick.position.y = 1.1
		var t := stick.create_tween()
		t.tween_property(stick, "position:y", 0.38, 0.35).set_ease(Tween.EASE_IN)
		await t.finished
		_play("res://assets/audio/rooms/knock.ogg")
		await _wait(0.45)


## The handle goes in, and the lever goes over.
func _throw(id: String) -> void:
	var stick: Node3D = _sticks[id]
	var pivot: Node3D = _pivots[id]
	stick.visible = true
	if folk.quick:
		return
	pivot.rotation.z = 0.32
	_play("res://assets/audio/rooms/knock.ogg")
	await _wait(0.45)
	var t := pivot.create_tween()
	t.tween_property(pivot, "rotation:z", 1.05, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_play("res://assets/audio/rooms/creak.ogg")
	await _wait(0.75)


func _drain() -> void:
	await _throw("drain")
	drained = true
	_look(Vector3(103.5, 8.5, 203.0), Vector3(88, -1.0, 160))
	_water_goes(0.35, "low", 5.0)
	_play("res://assets/audio/rooms/bubbles.ogg", 0.55, 4.0)
	await folk.play("dv_drain")


func _pull_it_out() -> void:
	var at := _in_mud.global_position
	folk._turn_pip(at)
	folk.look_between(folk._pip.global_position, at, 1.4)
	var tug := func(i: int, _t: String) -> void:
		if i == 0 and not folk.quick:
			var t := _in_mud.create_tween()
			for k in 3:
				t.tween_property(_in_mud, "position:y", at.y + 0.10, 0.25)
				t.tween_property(_in_mud, "position:y", at.y - 0.02, 0.25)
			t.tween_callback(_play.bind("res://assets/audio/skim/plop.ogg", 0.6, 4.0))
			t.tween_property(_in_mud, "position:y", at.y + 1.5, 0.35).set_ease(Tween.EASE_OUT)
			t.tween_callback(func() -> void: _in_mud.visible = false)
	await folk.play("dv_hold_found", tug)
	has_hold = true
	bag()
	if not folk.heard.has("dv_tad_measure"):   # nobody can miss him
		await tad.lands()
		folk.talking = true


func _flood() -> void:
	await _throw("flood")
	flooded = true
	_water_goes(-0.6, "high", 7.0)
	_sea_comes_in()
	var boat := _boat.position
	_look(boat + Vector3(7.0, 3.2, 7.5), boat + Vector3(0, 0.8, 0))
	var oakes: Dictionary = folk.who("oakes")
	var up := func(i: int, _t: String) -> void:
		if i == 1 or i == 3:
			oakes["clip"] = "wave"
			folk._show_clip(oakes, "wave")
			folk.alone = true
			folk._close_on(oakes, 1.6)
		elif i == 2:
			folk._turn_pip(oakes["pos"])
			folk._close_on({}, 1.2)
			if not folk.quick:
				(town.get("_anim") as AnimationPlayer).play(PipLoops.WAVE)
		elif i == 4:   # she waves to her boat, and her boat bobs back
			town.set("_gait", "")
			folk.alone = false
			_look(_boat.position + Vector3(5.0, 2.2, 5.5), _boat.position + Vector3(0, 0.6, 0))
	await folk.play("dv_flood", up)
	folk.alone = false
	oakes["clip"] = TownFolk.STAND


func _hold() -> void:
	await _throw("hold")
	held = true
	_look_at_murk()
	await folk.play("dv_gate_murk")


func _look_at_murk(which := 0) -> void:
	var foot: Vector2 = town.get("_hinges")[which]["foot"]
	var out := -1.0 if which == 0 else 1.0   # from the bank, looking out at it
	_look(Vector3(foot.x + out * 6.5, 5.6, foot.y - 6.5), Vector3(foot.x - out * 0.6, 1.6, foot.y))


## Near enough to a hinge to blow the murk off it?
func can_free(pip: Vector3) -> bool:
	return held and not done and (town.get("_hinges") as Array).any(func(h: Dictionary) -> bool: return (h["foot"] as Vector2).distance_to(Vector2(pip.x, pip.z)) < HINGE_REACH)


## A toot has been tried on the murk, and it takes something stronger.
func wants_soup() -> bool:
	return held and not done and wobbled and not stinks


## Halfway through the soup scene's last line, so to speak: the flag is what fights go by (Combat.farts).
func learn_stink() -> void:
	stinks = true
	GameState.set_flag("fart_stink", true)
	town.call("say", "Pip learned Stink cloud." if not folk.quick else "")
	keep()


## All he has is a toot: the murk wobbles, and stays where it is.
func wobble() -> void:
	if folk.talking or done:
		return
	folk.talking = true
	folk.hush()
	var pip: TownWalker = town.get("pip")
	var at := Vector2(pip.position.x, pip.position.z)
	var hinges: Array = town.get("_hinges")
	var near := 0 if at.distance_to(hinges[0]["foot"]) < at.distance_to(hinges[1]["foot"]) else 1
	_look_at_murk(near)
	await folk.play("dv_gate_wobble_again" if wobbled else "dv_gate_wobble")
	wobbled = true
	folk.view = []
	folk.talking = false
	keep()


# --- Down it comes -----------------------------------------------------------------------------------------------------------------

func free_it() -> void:
	if folk.talking or done:
		return
	folk.talking = true
	folk.hush()
	_look(Vector3(82.5, 5.6, 213.0), Vector3(95.0, 3.4, 206.5))
	var act := func(i: int, _t: String) -> void:
		match i:
			0: town.call("murk_blows_off", 2.2)
			1:
				_look(Vector3(97.0, 9.0, 228.0), Vector3(115.0, 5.0, 205.0))
				_come_down()
			2:
				_come_down()
				town.call("light_up", 2.4)
				_look(Vector3(103.0, 4.6, 222.0), Vector3(116.0, 2.4, 205.0))
	await folk.play("dv_gate_down", act)
	_come_down()
	if town.get("_dark"):   # he was quicker than the gate
		town.call("light_up", 1.0)
	done = true
	await _wait(0.2)
	await _cousins_meet()
	folk.view = []
	folk.talking = false
	_show()
	keep()
	tad.evening_falls()


func _come_down() -> void:
	if ground.freed:
		return
	town.set("_dark", not folk.quick)
	town.call("free_gate", true)
	town.call("say", "")
	_play("res://assets/audio/rooms/creak.ogg", 0.7, 6.0)
	if not folk.quick:
		get_tree().create_timer(1.0).timeout.connect(_play.bind("res://assets/audio/town/whumph.ogg", 0.7, 6.0))


## Each of them runs to the middle to say whose it is, and backs away again.
func _cousins_meet() -> void:
	var duke: Dictionary = folk.who("archduke")
	var lady: Dictionary = folk.who("duchess")
	if folk.quick:
		await folk.play("dv_gate_cousins")
		return
	var ends := {"archduke": [111.0, 116.2], "duchess": [123.5, 118.0]}
	for n: Dictionary in [duke, lady]:
		var x: Array = ends[n["id"]]
		var along := PackedVector3Array()
		for i in 9:
			var p := Vector2(lerpf(x[0], x[1], i / 8.0), 206.6)
			along.append(Vector3(p.x, ground.stand(p, -INF), p.y))
		n["busy"] = true
		n["hurry"] = true
		n.erase("faces")
		(n["body"] as Node3D).position = along[0]
		folk.send(n, along, PI * 0.5 if n == duke else -PI * 0.5, "argue", 3.6)
	var mid := Vector3(117.1, ground.stand(Vector2(117.1, 206.6), -INF) + 0.9, 206.6)
	_look(mid + Vector3(0.6, 1.0, 5.6), mid)
	folk.alone = true
	var back := func(i: int, _t: String) -> void:
		if i == 2:
			folk.alone = false
			folk._close_on({}, 1.2)
		elif i == 3:
			folk.alone = true
			_look(mid + Vector3(0.6, 1.4, 7.2), mid)
			for n: Dictionary in [duke, lady]:   # facing each other all the way
				n["pace"] = 0.0
				n["turn"] = PI * 0.5 if n == duke else -PI * 0.5
				n["clip"] = "walk"
				folk._show_clip(n, "walk")
				var body: Node3D = n["body"]
				var step := body.create_tween()
				for k in 5:
					step.tween_property(body, "position:x", body.position.x - (0.55 if n == duke else -0.55) * (k + 1), 0.32)
					step.tween_interval(0.22)
	await folk.play("dv_gate_cousins", back)
	folk.alone = false
	await fade(1.0, 0.4)
	for n: Dictionary in [duke, lady]:
		_send_home(n)
	folk.view = []
	town.call("_follow", 1.0, true)
	await fade(0.0, 0.5)


# --- The morning after ---------------------------------------------------------------------------------------------------------------

## What starts by itself as he walks about. True when something did.
func watch(pip: Vector3) -> bool:
	if tad.watch(pip):
		return true
	var guide := town.get("guide") as TownGuide
	if guide != null and guide.heat >= 0.0 and not folk.talking and not folk.heard.has("dv_firefly_warm"):
		_explain_the_glow(pip)
		return true
	for n: Dictionary in _errands.duplicate():
		if (n["body"] as Node3D).position.distance_to(pip) > 24.0:
			if folk.heard.has("dv_%s_caught" % String(n["id"]).trim_suffix("_servant")) or done:
				_errands.erase(n)
				_send_home(n)
	if not _waiting and owes("archduke") and Vector2(pip.x - _stair_foot().x, pip.z - _stair_foot().z).length() < 24.0 and pip.y > 3.0:
		_lie_in_wait()   # never while he could see them appear
	if _waiting and owes("archduke") and folk.who("archduke")["pos"].distance_to(pip) < 4.2:
		folk.talk(folk.who("archduke"))
		return true
	if _old and done and not morning and Vector2(pip.x, pip.z).distance_to(town.get("_hinges")[0]["foot"]) < 11.0:
		_morning_after()
		return true
	return false


## The first time there is something hidden near, she says what her light is doing.
func _explain_the_glow(pip: Vector3) -> void:
	folk.talking = true
	folk.hush()
	var her := folk.firefly.global_position
	var on := (town.get("pip") as Node3D).global_position
	var side := (town.get("cam") as Camera3D).global_basis.x
	var back := (town.get("cam") as Camera3D).global_basis.z
	back = Vector3(back.x, 0.0, back.z).normalized()
	folk.view = [on.lerp(her, 0.5) + back * 3.6 + side * 0.8 + Vector3.UP * 1.5, on.lerp(her, 0.5) + Vector3.UP * 0.8]
	await folk.play("dv_firefly_warm")
	folk.view = []
	folk.talking = false
	keep()


func _morning_after() -> void:
	folk.talking = true
	folk.hush()
	morning = true
	var foot: Vector2 = town.get("_hinges")[0]["foot"]
	_look_at_murk()
	var act := func(i: int, _t: String) -> void:
		if i == 2:
			_look(Vector3(foot.x - 9.0, 4.4, foot.y - 1.5), Vector3(foot.x - 4.0, 1.5, foot.y - 5.5))
		elif i == 3:
			folk._close_on({}, 1.2)
	await folk.play("dv_morning_after", act)
	folk.view = []
	folk.talking = false
	keep()
	if Release.first_play():
		_first_play_over()


## The first play of Tidesend has no second morning to walk to (THE-487), so the strip says where this one's last scene is.
func _morning_to_see() -> bool:
	return Release.first_play() and _old and done and not morning


## Day 1 was all there is: saved, then "to be continued" over the last thing on the screen. Continue brings him back here.
func _first_play_over() -> void:
	var tree := get_tree()
	town.set("still_for", 60.0)   # or a talk, or the washing, could start and be cut off half way
	await tree.create_timer(1.5).timeout
	await SaveGame.autosave_now(tree)
	if DisplayServer.get_name() != "headless":
		EndCard.next_painting = ImageTexture.create_from_image(tree.root.get_texture().get_image())
	EndCard.next_conversation = "first_play_end"
	ScreenChanger.go(Release.END_CARD, &"")


## Wet feet with webs between the toes, and a flat tail dragging behind: from the winch house's walk away over the Landing.
func _build_prints() -> void:
	_prints = Node3D.new()
	add_child(_prints)
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var q := Vector2(x - 32, y - 44) / 32.0
			var r := q.length()
			var a := atan2(q.x, -q.y)
			var toes := 0.72 + 0.34 * absf(cos(a * 2.5))   # three toes, and the web between them
			img.set_pixel(x, y, Color(0.10, 0.08, 0.06, 0.78 if (absf(a) < 1.15 and r < toes) or r < 0.26 else 0.0))
	var foot_paint := _wet(ImageTexture.create_from_image(img))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.42, 0.42)
	quad.orientation = PlaneMesh.FACE_Y
	var trail := QuadMesh.new()
	trail.size = Vector2(0.24, 0.8)
	trail.orientation = PlaneMesh.FACE_Y
	var spots := PackedVector2Array([Vector2(95.5, 203.5), Vector2(91.0, 201.8), Vector2(87.0, 198.6), Vector2(82.0, 194.8), Vector2(76.0, 190.0), Vector2(70.5, 183.0), Vector2(65.0, 176.0)])
	var curve := Curve2D.new()
	for p in spots:
		curve.add_point(p)
	var s := 0.0
	var left := true
	while s < curve.get_baked_length() - 0.6:
		var p := curve.sample_baked(s)
		var dir := (curve.sample_baked(s + 0.5) - p).normalized()
		var side := dir.orthogonal() * (0.24 if left else -0.24)
		_print(quad, foot_paint, p + side, dir)
		if left:
			_print(trail, _wet(null), p - dir * 0.3, dir)
		left = not left
		s += 0.55


func _wet(picture: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = picture
	m.albedo_color = Color.WHITE if picture != null else Color(0.10, 0.08, 0.06, 0.35)
	return m


func _print(mesh: Mesh, paint: Material, at: Vector2, dir: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = paint
	mi.position = Vector3(at.x, ground.stand(at, -INF) + 0.035, at.y)
	mi.rotation.y = atan2(-dir.x, -dir.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0 * Quality.reach()
	_prints.add_child(mi)


# --- The first two handles -----------------------------------------------------------------------------------------------------------

var _waiting := false                ## the Archduke is at the foot of the stairs
var _reel: Tween                     ## Pip on the end of the line
var _errands: Array[Dictionary] = [] ## cousins away from their stops, who go home once he isn't looking


func _stair_foot() -> Vector3:
	return folk._in("tenement", -2.05, 0.0, 6.2)


## One fart on Nettle's floor, and it's the driest washing in town.
func dry_the_washing(n: Dictionary) -> void:
	folk.talking = true
	n["faces"] = folk._pip
	folk._turn_pip(n["pos"])
	if not folk.quick:
		folk.frame_two(n["pos"], n)
	folk.washing_is(true)
	folk._prop.visible = true
	folk.puffed = true
	_play("res://assets/audio/pokes/slam.ogg", 1.5)
	await folk.play("dv_nettle_fart", func(i: int, _t: String) -> void:
		if i == 3:
			folk._prop.visible = false)
	folk.puffed = false
	has_drain = true
	_got_one()
	await _wonder()
	n.erase("faces")
	folk.view = []
	folk.talking = false
	_show()
	keep()


func _got_one() -> void:
	_play("res://assets/audio/pokes/ting.ogg")
	town.call("say", "You've got a handle." if not folk.quick else "")


## He doesn't know what it's for yet.
func _wonder() -> void:
	if not folk.heard.has("dv_winch_empty") and not folk.heard.has("dv_handle_unknown"):
		folk._close_on({}, 1.2)
		await folk.play("dv_handle_unknown")


func _lie_in_wait() -> void:
	_waiting = true
	var foot := _stair_foot()
	for k: Array in [["archduke", 0.0], ["archduke_servant", 1.6]]:
		var n: Dictionary = folk.who(k[0])
		var p := Vector2(foot.x, foot.z) + Vector2(folk._in("tenement", 1, 0, 0).x - folk._in("tenement", 0, 0, 0).x, folk._in("tenement", 1, 0, 0).z - folk._in("tenement", 0, 0, 0).z) * float(k[1])
		_stand_at(n, p, Vector2(folk._in("tenement", 0, 0, 2).x, folk._in("tenement", 0, 0, 2).z), "talk_hip" if k[0] == "archduke" else TownFolk.STAND)


func _stand_at(n: Dictionary, p: Vector2, look: Vector2, clip: String) -> void:
	n["busy"] = true
	n["pace"] = 0.0
	n.erase("then")
	n["clip"] = clip
	n["on"] = ""
	n["turn"] = atan2(look.x - p.x, look.y - p.y)
	(n["body"] as Node3D).position = Vector3(p.x, ground.stand(p, -INF), p.y)
	(n["body"] as Node3D).rotation.y = n["turn"]
	n["pos"] = (n["body"] as Node3D).position
	if not _errands.has(n):
		_errands.append(n)


func _send_home(n: Dictionary) -> void:
	var s: Dictionary = n["stops"][n["stop"]]
	(n["body"] as Node3D).position = s["at"]
	n["pos"] = s["at"]
	n["turn"] = s["turn"]
	n["clip"] = s["clip"]
	n["on"] = ""
	n["pace"] = 0.0
	n["until"] = folk._clock + 20.0
	for k: String in ["then", "busy", "hurry"]:
		n.erase(k)


## One of them has had their say about the handle, and stands there trying to look as if it was nothing.
func caught(n: Dictionary) -> void:
	n["clip"] = "look_about"
	n["on"] = ""
	keep()


## The nine of them land something BIG. Then the Duchess wants to know who's paying for it.
func be_a_fish() -> void:
	var pip: TownWalker = town.get("pip")
	var rod: Node3D = folk._rod
	var tip := rod.global_transform * Vector3(0, 1.25, 2.0)
	var floor_y := ground.stand(Vector2(tip.x, tip.z), -INF)
	var was := pip.position
	var hang := Vector3(tip.x, floor_y, tip.z)
	var anim: AnimationPlayer = town.get("_anim")
	if not folk.quick:
		pip.position = hang
		pip.look.rotation.y = rod.rotation.y + PI * 0.5
		var out := rod.global_basis.z
		var side := rod.global_basis.x
		_look(hang + side * 4.4 + out * 1.8 + Vector3.UP * 1.9, hang - out * 0.9 + Vector3.UP * 1.3)
		anim.play(PipLoops.HANG)
		town.set("_gait", "pip_idle")   # or he would be put back to standing
		for i in [1, 2]:   # the line is taut now, with him on the end of it
			(rod.get_child(i) as Node3D).visible = false
		var taut: MeshInstance3D = folk._box(Vector3(0.012, 1.0, 0.012), DivideFolk.CHALK, Vector3.ZERO)
		var bones := pip.look.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var paw := bones.find_bone("hand.L")
		var lift := func(up: float) -> void:   # his paw is on the line, and the rest of him hangs from it
			rod.rotation.x = -0.62 * up
			var end := rod.global_transform * Vector3(0, 1.25, 2.0)
			pip.under = null   # or he is eased up and down as if this were a step
			pip.look.position.y = 0.0
			var holds := bones.global_transform * bones.get_bone_global_pose(paw).origin - pip.position
			pip.position = Vector3(end.x - holds.x, maxf(floor_y, end.y - 0.4 - holds.y), end.z - holds.z)
			var grip := pip.position + holds
			taut.position = (end + grip) * 0.5
			taut.scale.y = maxf(0.05, end.y - grip.y)
		_reel = pip.create_tween()
		_reel.tween_interval(0.4)
		_reel.tween_method(lift, 0.0, 0.55, 0.7).set_trans(Tween.TRANS_BACK)
		_reel.tween_method(lift, 0.55, 0.35, 0.4)
		_reel.tween_method(lift, 0.35, 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for i in 40:
			_reel.tween_method(lift, 1.0, 0.9, 0.35)
			_reel.tween_method(lift, 0.9, 1.0, 0.35)
		pip.set_meta("taut", taut)
		_play("res://assets/audio/pokes/slide_up.ogg", 0.8)
	await folk.play("dv_mudges_reel")
	if not folk.quick:
		_reel.kill()
		(pip.get_meta("taut") as Node).queue_free()
		rod.create_tween().tween_property(rod, "rotation:x", 0.0, 0.35)
		var down := pip.create_tween()
		down.tween_property(pip, "position:y", floor_y, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await down.finished
		anim.play("pip_idle")
		pip.put(hang if ground.can_walk(Vector2(hang.x, hang.z)) else was)
		folk._turn_pip(rod.global_position)
	await folk.play("dv_mudges_swap", func(i: int, _t: String) -> void:
		if i == 2:
			folk.rod_is(true))
	has_flood = true
	_got_one()
	await _wonder()
	keep()
	if owes("duchess"):
		await _duchess_comes()


func _duchess_comes() -> void:
	var lady: Dictionary = folk.who("duchess")
	if not folk.quick:
		var here := Vector2(folk._pip.global_position.x, folk._pip.global_position.z)
		var out: Vector3 = (folk._rod as Node3D).global_basis.z
		var from := here
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var way := Vector2(out.x, out.z).rotated(turn)
			if [2.0, 4.0, 6.0].all(func(d: float) -> bool: return ground.can_walk(here + way * d) and ground.house_at(here + way * d, 0.5) < 0):
				from = here + way * 6.0
				break
		if from != here:
			_stand_at(lady, from, here, "talk_hip")
			lady["hurry"] = true
			var to := here + (from - here).normalized() * 1.7
			var along := PackedVector3Array()
			for i in 6:
				var p := from.lerp(to, i / 5.0)
				along.append(Vector3(p.x, ground.stand(p, -INF), p.y))
			folk.send(lady, along, lady["turn"], "argue", 2.4)
			folk._turn_pip(along[-1])
			folk.look_between(folk._pip.global_position, along[-1], 1.4)
			await _wait(1.6)
	await folk.play("dv_duchess_caught")
	caught(lady)


var _aboard_talk := false      ## somebody is talking on the way over now

## Under way for the first time, and she introduces the boat (the user, 2026-12-31: "Dilly should start the ride talking about susan and how prud he is of her").
func about_susan(boat: Node3D) -> void:
	if folk.heard.has("dv_dilly_susan") or ground.freed:
		return
	if folk.quick:
		await folk.play("dv_dilly_susan")
		return
	var held: bool = folk.talking
	folk.talking = true
	folk.hush()
	_aboard_talk = true
	var dilly: Dictionary = folk.who("dilly")
	var gate := Node3D.new()
	add_child(gate)
	gate.position = Vector3(117.0, 3.0, 206.0)
	dilly["faces"] = folk._pip
	folk._turn_pip(dilly["pos"])
	var shot := [0]
	_ride_along(boat, shot, gate.position)
	await folk.play("dv_dilly_susan", func(i: int, _t: String) -> void:
		shot[0] = 1 if i in [1, 2] else 2 if i == 6 else 0
		if i == 2:
			_play("res://assets/audio/rooms/creak.ogg", 1.2, 2.0)
		elif i == 6:
			dilly["faces"] = gate)
	_aboard_talk = false
	dilly.erase("faces")
	gate.queue_free()
	folk.film = []
	folk.talking = held


## Under way with the two friends aboard, and what they have to say about it.
func with_friends(boat: Node3D) -> void:
	var id := folk.ways.ride_talk()
	if id == "":
		return
	folk.talking = true
	folk.hush()
	_aboard_talk = true
	folk.who("bastien")["faces"] = folk._pip
	folk._turn_pip(boat.to_global(Vector3(-1.0, 0, -0.8)))
	var shot := [3]
	_ride_along(boat, shot, Vector3.ZERO)
	await folk.play(id, func(i: int, _t: String) -> void:
		shot[0] = 1 if folk._speaker(id, i) == "Pip" else 3 if i == 0 else 4)
	_aboard_talk = false
	folk.who("bastien").erase("faces")
	folk.film = []
	folk.talking = false


## The camera goes over with them: 0 both of them, 1 Pip, and 2 Dilly from behind, with the gate past her; 3 everybody, and 4 the two on the bench.
func _ride_along(boat: Node3D, shot: Array, gate: Vector3) -> void:
	while _aboard_talk and is_inside_tree():
		var on := Transform3D(Basis(Vector3.UP, boat.rotation.y), boat.position)
		var eye := on * Vector3(0.9, 1.9, 5.4)
		var at := on * Vector3(0.7, 0.65, 0.2)
		if shot[0] == 1:
			var turn := folk._pip.rotation.y + 0.45
			at = folk._pip.global_position + Vector3.UP * 0.55
			eye = at + Vector3(sin(turn), 0.25, cos(turn)) * 2.3
		elif shot[0] == 2:
			var her: Vector3 = folk.who("dilly")["pos"]
			var out := (gate - her).normalized()
			at = her + Vector3.UP * 0.7 + out * 2.0
			eye = her - out * 2.4 + out.cross(Vector3.UP) * 0.9 + Vector3.UP * 1.5
		elif shot[0] == 3:
			eye = on * Vector3(-2.3, 1.9, 3.9)
			at = on * Vector3(-0.5, 0.75, -0.4)
		elif shot[0] == 4:
			eye = on * Vector3(-1.5, 1.5, 2.2)
			at = on * Vector3(-1.05, 0.95, -0.8)
		folk.film = [Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP), 48.0]
		await get_tree().process_frame


## She doesn't hurry while she is talking, and they never get to `most` of the way before she has finished.
func ride_pace(t: float, most := 0.8) -> float:
	return clampf((most - t) * 6.0, 0.0, 0.55) if _aboard_talk else 1.0


## Halfway over, the rope goes slack.
func dilly_owns_up() -> void:
	folk.talking = true
	folk.hush()
	var line: PackedVector2Array = ground.way("ferry")["line"]
	var pip: TownWalker = town.get("pip")
	var back := Vector2(pip.position.x, pip.position.z).distance_to(line[-1]) < Vector2(pip.position.x, pip.position.z).distance_to(line[0])
	folk.view = []
	await town.call("_board_ferry", back)
	var boat: Node3D = town.get("_boat")
	about_susan(boat)
	var t := 0.0
	while (t < 0.45 or _aboard_talk) and is_inside_tree():
		t = 0.45 if folk.quick else minf(0.45, t + get_physics_process_delta_time() * 7.0 * ride_pace(t, 0.45) / line[0].distance_to(line[-1]))
		town.call("_moor", 1.0 - t if back else t)
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
		await get_tree().physics_frame
	var dilly: Dictionary = folk.who("dilly")
	dilly["faces"] = folk._pip
	folk._turn_pip(dilly["pos"])
	folk.tick(0.0, town.get("cam"), pip.position)
	_look(boat.global_transform * Vector3(0.9, 2.0, 5.2), boat.global_transform * Vector3(0.7, 1.0, 0.2))
	await folk.play("dv_dilly_own_up", func(i: int, _t: String) -> void:
		dilly["clip"] = TownFolk.STAND if i in [6, 7, 8] or i < 6 else "pull")
	owned_up = true
	await fade(1.0, 0.5)
	dilly.erase("faces")
	town.set("_berth", 0.0)
	town.call("_moor", 0.0)
	town.call("_ferry_moves", false)
	town.set("_riding", false)
	town.call("put_pip", Vector2(DECK.x, DECK.z))
	folk._turn_pip(Vector3(109.0, 0, 197.1))
	folk.view = []
	town.call("_follow", 1.0, true)
	folk.talking = false
	keep()
	await fade(0.0, 0.5)


## Only while The Divide is a place to test: everything as it was before he came.
func start_again() -> void:
	folk.talking = true
	var i: int = await folk.play("dv_start_again")
	folk.talking = false
	if i == 0:
		forget()
		if get_tree().current_scene.has_method("again"):
			get_tree().current_scene.call("again")
		else:
			get_tree().reload_current_scene()


# --- Get the Washing In --------------------------------------------------------------------------------------------------------------

func get_the_washing_in() -> void:
	if game != null:
		return
	await folk.nettle_says("dv_nettle_wind")
	GameState.flags.erase("skipped_divide_washing")
	game = WashingGame.new(town, folk)
	add_child(game)
	game.over.connect(func(got: int, of: int) -> void:
		game.queue_free()
		game = null
		var skipped: bool = got < 0 and GameState.get_flag("skipped_divide_washing") == true
		if got >= 0 or skipped:   # "Skip this game" finishes the job too
			washed += 1
			keep()
		if got >= 0:
			folk.nettle_says("dv_nettle_won" if got == of else "dv_nettle_some" if got * 2 >= of else "dv_nettle_lost"))


# --- Small things ----------------------------------------------------------------------------------------------------------------------

func _look(eye: Vector3, at: Vector3) -> void:
	folk.view = [eye, at] as Array[Vector3]


func _wait(secs: float) -> void:
	if not folk.quick:
		await get_tree().create_timer(secs).timeout


func _play(file: String, pitch := 1.0, db := 0.0) -> void:
	if folk.quick:
		return
	_sound.stream = load(file)
	_sound.pitch_scale = pitch
	_sound.volume_db = db
	_sound.play()


## The sea's own player, so that nothing said or knocked while it comes in can cut it off. It fades up and away by itself.
func _sea_comes_in() -> void:
	if folk.quick:
		return
	var sea := AudioStreamPlayer.new()
	sea.stream = preload("res://assets/audio/town/tide_rush.ogg")
	sea.bus = GameSettings.bus("Effects")
	sea.finished.connect(sea.queue_free)
	add_child(sea)
	sea.play()


## The water sets off from `from` or beyond, whatever a race has left it at, so that there is always something to see.
func _water_goes(from: float, to: String, secs: float) -> void:
	ground.level = maxf(ground.level, from) if to == "low" else minf(ground.level, from)
	town.set("tide_time", secs * 0.9 / absf(TownGround.LEVELS[to] - ground.level))
	town.call("_after_tide")
	town.call("set_tide", to, folk.quick)
	town.call("say", "")


func fade(to: float, secs: float) -> void:
	if folk.quick:
		return
	var t := create_tween()
	t.tween_property(_fade, "color:a", to, secs)
	await t.finished


## On race day the barriers are up and nobody is about.
func race_day(on: bool) -> void:
	tad.race_day(on)
	_in_mud.visible = not on and drained and not has_hold
	if _prints != null:
		_prints.visible = not on


# --- Checking it --------------------------------------------------------------------------------------------------------------------------

## The whole quest in several orders, with races and tides in between, then the washing. `ok`: (good, what).
func check(ok: Callable) -> void:
	var orders: Array[Array] = [
			["arrive", "toll", "tad", "look", "drain", "flood", "ferry", "lever", "down", "mud", "lever", "lever", "murk", "tad", "bed", "morning"],   # as the story tells it
			["flood", "drain", "ferry", "lever", "lever", "mud", "lever", "lever", "murk", "arrive", "bed", "bed", "tad", "morning"],            # never looks inside until the end
			["bed", "down", "murk", "mud", "lever", "ferry", "flood", "lever", "look", "drain", "murk", "lever", "ferry", "lever", "tad", "down", "bed", "down", "mud", "murk", "lever", "lever", "murk", "arrive", "morning", "bed", "morning"],
			["drain", "look", "race", "flood", "ferry", "race", "lever", "race", "mud", "race", "lever", "race", "lever", "race", "murk", "race", "arrive", "race", "bed", "race", "morning"]]
	for k in orders.size():
		_wipe()
		var lost := PackedStringArray()
		for what: String in orders[k]:
			await _do(what)
			if folk.talking or (next_step() == "" and not done):
				lost.append(what)
			if tide() != "" and ground.tide != tide():
				lost.append("%s left it %s" % [what, ground.tide])
		ok.call(done and ground.freed and lost.is_empty(), "order %d: the bridge comes down. %s" % [k + 1, ", ".join(lost)])
		var once: Array[String] = ["dv_nettle_fart", "dv_mudges_reel", "dv_dilly_own_up", "dv_drain", "dv_hold_found", "dv_flood", "dv_gate_murk", "dv_gate_down", "dv_gate_cousins",
				"dv_dilly_susan", "dv_tad", "dv_tad_flypast", "dv_tad_runway", "dv_tad_measure", "dv_tad_goodbye", "dv_tad_whose_side", "dv_tad_fetches", "dv_tad_bed", "dv_tad_night_1", "dv_morning_after"]
		ok.call(once.all(func(id: String) -> bool: return folk.said.count(id) == 1 or (id == "dv_gate_murk" and folk.said.has(id))), "order %d: each scene plays once" % [k + 1])
		var day: Array[String] = ["dv_tad_runway", "dv_tad_measure", "dv_tad_goodbye", "dv_gate_cousins", "dv_tad_whose_side", "dv_tad_fetches", "dv_tad_bed", "dv_tad_night_1", "dv_morning_after"]
		ok.call(range(1, day.size()).all(func(i: int) -> bool: return folk.said.find(day[i - 1]) < folk.said.find(day[i])) and not tad.evening() and morning, "order %d: Tad's day goes from the mud to the bed, and then it's morning" % [k + 1])
		if k == 0:
			ok.call(folk.said.find("dv_tolliver_gate") < folk.said.find("dv_duchess_caught") and folk.said.has("dv_tolliver_gate"), "the quarrel is explained before the Duchess comes out over the rod")
		ok.call(folk.said.has("dv_handle_unknown") == (k in [1, 3]), "order %d: a handle he can't place yet is only puzzled over before he has seen the levers" % [k + 1])
	# what is kept says the same when it is read again
	var was := {}
	for k in KEPT:
		was[k] = get(k)
	town.set("_auto", false)
	folk.quick = false
	keep()
	_wipe()
	recall()
	ok.call(KEPT.all(func(k: String) -> bool: return get(k) == was[k]) and folk.heard.has("dv_gate_down"), "it is all remembered next time")
	forget()
	town.set("_auto", true)
	folk.quick = true
	await tad.check(ok)
	# the middle tide, jammed and not
	_wipe()
	town.call("set_tide", "mid", true)
	ok.call(is_equal_approx(ground.level, STUCK), "jammed, the middle tide leaves the west bank mud")
	var pip: TownWalker = town.get("pip")
	ok.call(ground.can_walk(Vector2(DECK.x, DECK.z)) and near(Vector3(108.0, 1.45, 197.1)) == "levers", "Pip can stand at the levers")
	town.call("set_tide", "low", true)
	ok.call(ground.can_walk(MUD_SPOT), "at low tide he can stand by the handle in the mud")
	pip.position = Vector3(100, 1.4, 200)
	# the washing: somebody quick gets it all, somebody idle gets nothing, and both get out
	for how: String in ["quick", "slow", "idle"]:
		var g := WashingGame.new(town, folk)
		add_child(g)
		var secs := 0.0
		while not g._done and secs < 200.0:
			g.play(_bot(g, how), how == "quick", 1.0 / 60.0)
			secs += 1.0 / 60.0
		ok.call(g._done and (g.got == 25 if how == "quick" else g.got >= 13 if how == "slow" else g.got <= 3), "the washing, %s: %d in and %d lost after %.0f s" % [how, g.got, g.lost, secs])
		g.going = false
		g.put_back()
		g.queue_free()
	ok.call(not bool(town.get("held")) and not folk.away and pip.position.distance_to(Vector3(100, 1.4, 200)) < 0.2, "and the town is as it was")
	# nowhere on the stairs is out of the wind (the user stopped the old tide from there)
	var stopped := 0
	for stair in WashingGame.FLOORS - 1:
		for part in 8:
			var g := WashingGame.new(town, folk)
			add_child(g)
			g.floor_at = stair
			g._stair = stair
			for i in 60 * 56:
				g._climb = WashingGame._long(g.stairs[stair]) * (part + 0.5) / 8.0
				g.play(Vector2.ZERO, false, 1.0 / 60.0)
			if not g._done or g.got > 0:
				stopped += 1
			g.going = false
			g.put_back()
			g.free()
	ok.call(stopped == 0, "standing anywhere on the stairs, the wind still has the lot (%d places where it doesn't)" % stopped)
	# one handle goes in by itself
	_wipe()
	has_flood = true
	_show()
	ok.call(Inventory.held_items().has("fishing_rod") and not GameState.has_item("washing_prop"), "the rod is in his bag")
	ok.call(offer("levers") == "fit the handle", "with only the rod, the levers will take it")
	await use("levers")
	ok.call(put_flood and (_sticks["flood"] as Node3D).visible and not drained and not flooded and unfitted().is_empty(), "it goes in and stays, and nothing moves yet")
	ok.call(not GameState.has_item("fishing_rod"), "and it is out of his bag once it is in the lever")
	# a toot only wobbles the murk, and Tolliver's soup is what it takes
	await folk.talk(folk.who("tolliver"))
	has_drain = true
	has_hold = true
	drained = true
	flooded = true
	held = true
	await wobble()
	ok.call(wants_soup() and not done and folk.next_for(folk.who("tolliver")) == "dv_tolliver_soup", "a toot wobbles the murk, and Tolliver has the soup")
	await folk.talk(folk.who("tolliver"))
	ok.call(stinks and GameState.get_flag("fart_stink") == true and folk.said.has("dv_tolliver_soup"), "the soup teaches him Stink cloud")


## Everything on a floor, then down.
func _bot(g: WashingGame, how: String) -> Vector2:
	if how == "idle":
		return Vector2.ZERO
	var here := g.washing.filter(func(w: Dictionary) -> bool: return w["floor"] == g.floor_at)
	if g._climb >= 0.0 or here.is_empty():
		return Vector2(0, 1)
	if how == "slow" and fmod(g.clock, 3.0) < 1.1:   # looks round a lot
		return Vector2.ZERO
	here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["x"] - g.x) < absf(b["x"] - g.x))
	return Vector2(signf(float(here[0]["x"]) - g.x), 0)


func _wipe() -> void:
	for k in KEPT:
		set(k, type_convert(null, typeof(get(k))))
	sign_said = ""
	folk.heard.clear()
	folk.said.clear()
	folk._turns.clear()
	folk._arrived = false
	_old = false
	tad.wipe()
	_waiting = false
	ground.freed = false
	folk.bridge_moved()
	folk.cave.stand()
	town.call("set_tide", "mid", true)
	_show()


func acts() -> Array[String]:
	return ["arrive", "toll", "tad", "down", "bed", "morning", "look", "drain", "flood", "ferry", "lever", "mud", "murk", "race"]


func act(what: String) -> void:
	await _do(what)


## As a player would try it, whether or not it is time.
func _do(what: String) -> void:
	var pip: TownWalker = town.get("pip")
	match what:
		"arrive":
			if not folk._arrived:
				await folk.first_sight()
				await folk.arrive()
		"toll":
			await folk.talk(folk.who("tolliver"))
		"tad":
			if tad.out:   # nobody can talk to him before he is home
				await folk.talk(folk.who("tad"))
		"down":
			pip.position = Vector3(MUD_SPOT.x - 6.0, -0.3, MUD_SPOT.y - 6.0)
			if tad.due(pip.position):
				await tad.lands()
		"bed":
			await folk.talk(folk.who("duchess"))
		"morning":
			pip.position = Vector3(92.8, 1.4, 205.2)
			watch(pip.position)
		"look", "lever":
			if near(Vector3(108.0, 1.45, 197.1)) == "levers":
				await use("levers")
		"drain":
			var n: Dictionary = folk.who("nettle")
			pip.position = n["pos"] + Vector3(0.5, 0, 0)
			if folk._takes_it_their_own_way(n):
				await folk._farted_on(n)
		"flood":
			for i in 2:   # hello, then the rod
				await folk.talk(folk.who("mudges"))
			if not has_flood:
				await be_a_fish()
		"ferry":
			pip.position = Vector3(80, 1.4, 188)
			if dilly_owes():
				await dilly_owns_up()
		"mud":
			if near(Vector3(MUD_SPOT.x, 0, MUD_SPOT.y)) == "handle":
				await use("handle")
		"murk":
			if can_free(Vector3(92.8, 1.4, 205.2)):
				await free_it()
		"race":
			town.call("race_day", true)
			ground.freed = true
			town.call("set_tide", "low", true)
			town.call("set_tide", "high", true)
			ground.freed = done
			town.call("race_day", false)
			town.call("set_tide", "high" if randf() < 0.5 else "low", true)
