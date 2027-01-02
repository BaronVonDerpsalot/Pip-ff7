class_name DivideFolk
extends TownFolk
## Who lives in The Divide (docs/plans/divide-story.md) and what they are up to: where each stands, what they say when, the props they need,
## and five little scenes: the two greeters at the gate, the cousins shouting over the harbour, Tolliver's two bribes, and the purple swirl coming out of each cousin and going back in.
## How far Pip has got with the Jammed Gate, its levers and its other scenes are DivideQuest's; here is what each of them says and does about it.

signal swirled(out: bool)                ## a cousin's swirl has come out of them, or gone back in

const LINES := "res://lines/divide.txt"
const STREET := "res://lines/divide_street.txt"
const DOORS := "res://lines/divide_doors.txt"
const PASSING := "res://lines/divide_passing.txt"
const STRANGERS := 30
const WORKERS := 14                      ## of those, how many have a job to be getting on with (TownWork)
const HIS_OWN := 8                       ## more of them, by the Archduke, so that nobody can miss the mimes, and
const HIS_SQUARE := Vector2(70, 196)     ## where that is
const EMPTY := "divide_empty"            ## the flag for "the harbour has been drained", and
const FULL := "divide_full"              ## for "it has filled again", which both go by before the bridge is down
## Talk about the mud on the west bank, or the flood on the east, that stops being so when the water moves.
const OF_THE_MUD: Array[String] = ["dv_archduke", "dv_archduke_again", "dv_archduke_servant_again", "dv_archduke_servant_1", "dv_oakes", "dv_oakes_again", "dv_duchess_5"]
const OF_THE_FLOOD: Array[String] = ["dv_duchess", "dv_duchess_again", "dv_duchess_servant_again", "dv_duchess_servant_1", "dv_duchess_5"]
const BEFORE_BRIDGE: Array[String] = ["dv_anand_1", "dv_sopwells_1", "dv_sopwells_3", "dv_archduke_servant_1", "dv_duchess_servant_1", "dv_plashett_1"]  ## not true once the gate is down
const UNDECIDED: Array[String] = ["dv_tansley_again", "dv_pobble_again"]  ## not true once he has raced for a cousin
const BRIDGE := "divide_bridge"          ## the flag for "the gate is down"
const OVER_TOWN: Array[Vector3] = [Vector3(14, 5, 234), Vector3(80, 4, 185)]    ## what he sees first: the camera, and what it looks at
const ON_LEGS: Array[Vector3] = [Vector3(124, 0.9, 193), Vector3(114.5, 1.7, 199)]   ## the winch house from the water, the one whose legs you can see
const HALF_A_SEA: Array[Vector3] = [Vector3(60, 14, 150), Vector3(100, -1, 152)]   ## boats on the mud this side, water on the other
const LYING_DOWN: Array[Vector3] = [Vector3(72, 6, 168), Vector3(92, -1, 150)]
const MURK_SIZE := 0.55          ## the purple cloud beside a cousin, against one of Pip's farts
const THE_GATE: Array[Vector3] = [Vector3(78, 5, 196), Vector3(105, 8, 204)]    ## looking up, so the murk on it is behind the words: he finds that later
const FIRST_SEEN := 27.0                ## metres from there: a few steps in from the road
const ARRIVE := Vector2(24, 226)         ## on the causeway, a step short of the greeters
const GATE := Vector2(25.5, 224.4)       ## between them
const DOWN_THE_ROAD := Vector2(0.488, -0.873)
const MIDDLE := 104.0                    ## west of this is the Archduke's
const POSY_AT := Vector2(34.5, 221.5)    ## her cart, and what it faces: the causeway
const POSY_FACES := Vector2(26, 223)
## The bonk shop and the outfitter (THE-384), beside the way to Spawnbury Bridge and the Strand: each stall and what it faces.
const STALLS := {"biff": [Vector2(175.5, 160.5), Vector2(177.5, 154)], "tuck": [Vector2(183.2, 162.6), Vector2(185, 156.4)]}
const PAYS := {"archduke": 60, "duchess": 61}   ## for the bridge, each of them, the first time he asks after it
const PURPLE := Color(0.50, 0.12, 0.78)
const CHALK := Color("f6f4ec")
const LOOKS_HERE: Array[Array] = [["frog_gent_bright", "", 1.1, 0.0], ["frog_slim_lady_bright", "", 1.2, 0.0], ["otter", "", 1.2, 0.0], ["toad_gent_bright", "", 1.05, 0.0], ["frog_granny_bright", "", 1.0, 0.0],
		["newt_bright", "", 1.1, 0.0], ["frog_slim_gent_bright", "", 1.25, 0.0], ["frog_lady_bright", "", 1.1, 0.0], ["hedgehog", "", 1.0, 0.0], ["squirrel_lady", "", 1.15, 0.0], ["toad_lady_bright", "", 1.0, 0.0],
		["squirrel_gent", "", 1.2, 0.0], ["frog_granny_bright", "", 0.95, 0.1],
		# the second time round, the bright partners, as many of them women as men. A longer list changes who people are, never how many
		["bat_lady_bright", "", 1.3, 0.0], ["newt_lady_bright", "", 1.05, 0.0], ["badger_gent_bright", "", 1.15, 0.0], ["donkey_lady_bright", "", 1.2, 0.0], ["frog_slim_gent_bright", "", 1.2, 0.0],
		["goat_lady_bright", "", 1.2, 0.0], ["frog_grandpa_bright", "", 1.05, 0.0], ["beetle_lady_bright", "", 1.0, 0.0], ["rabbit_gent_bright", "", 1.1, 0.0], ["owl_lady_bright", "", 1.1, 0.0],
		["bat_gent_bright", "", 1.3, 0.0], ["mole_lady_bright", "", 0.95, 0.0], ["squirrel_gent", "", 1.2, 0.0]]
## Who the ones by the Archduke are: nobody whose own clothes a mime's jersey would hide.
const JERSEYS: Array[Array] = [["frog_slim_gent_bright", "", 1.2, 0.0], ["frog_slim_lady_bright", "", 1.2, 0.0], ["squirrel_gent", "", 1.2, 0.0], ["squirrel_lady", "", 1.15, 0.0],
		["otter", "", 1.2, 0.0], ["frog_slim_lady_bright", "", 1.25, 0.0]]

var quest: DivideQuest                   ## set by the town
var freeing := false                ## the fart in hand is the one that clears the hinges
var posy: PosyCart
var cave: DivideCave          ## Wilf and Enid (THE-437)
var ways: DivideWays         ## the critic, the cafe, the painter, the teacher, the good deeds and the tea (THE-468)
var splashers: NebulaPlay     ## the children in the nebula pool (THE-462)
var stalls := {}             ## keeper's id -> GearStall
var turned := false                      ## the tide has turned since he came
var flooded := false
var _blocks := {}                        ## block model -> {node, trail}
var _arrived := false
var settled := false                      ## everybody is here
var _bribe_ready := INF
var _swirl: MeshInstance3D
var _murk := FluidFartCloud.new()   ## the swirl as Pip's own fart stuff, in purple; the flat one is for when that is off
var _flash := OmniLight3D.new()
var _flare: MeshInstance3D
var _sign: Node3D
var _prop: Node3D
var _washing: Array[Node3D] = []
var _rod: Node3D
var _tin: Node3D                         ## Tolliver's, for the onions
var _coins: Array[Node3D] = []
var _blank: Node3D                       ## Cuthbert's board before it says anything
var _west := 0                           ## strangers on the Archduke's side so far
var _owed := 0                           ## mimes still to be found, because somebody in bright clothes of their own was passed over
var _counter := Vector3.ZERO
var _counter_way := Vector3.ZERO


func _init(for_town: Node3D) -> void:
	super(for_town)
	lines = LINES
	looks = LOOKS_HERE
	_sets = StreetTalk.read(STREET)


func _ready() -> void:
	super()
	for p in (town.get("_houses") as PlankHouses).placed:
		if p.has("node"):
			_blocks[p["model"]] = {"node": p["node"]}
	for c in (town.get("_houses") as PlankHouses).climbs:
		_blocks[c["model"]]["trail"] = c["trail"]
	_make_swirl()
	bridge_moved()
	if bool(town.get("gently")):
		var all: Array[Dictionary] = [DUKE, DUKES_MAN, DUCHESS, DUCHESSS_MAID, TANSLEY, POBBLE, TOLLIVER, DILLY, NETTLE, ORRIN, MAUDIE, PLASHETT, OAKES, PELL, CUTHBERT, TAD, DivideCave.WILF, DivideCave.ENID, PosyCart.WHO,
				DivideWays.ANATOLE, DivideWays.ODILE, DivideWays.BASTIEN, DivideWays.ANAND, DivideWays.PILLAI, DivideWays.KAMALA]
		all.append_array(NebulaPlay.CAST)   # `+` makes an untyped array, and then the town never finishes building when he comes in from another
		await fetch(all)
	for part: Callable in [_greeters, _cousins, _landing, _shop, _fifteen, _far_bank, _moles, _two_ways]:
		await part.call()
	for id: String in PAYS:
		murk_eyes(id)
	await town.call("_breath")
	person("tad", TAD, TadDay.stops(self))["gone"] = true
	await town.call("_breath")
	var long_ones := (town.get("_houses") as PlankHouses).climbs.filter(func(c: Dictionary) -> bool: return c["model"] == "longhouse")
	await town.call("_apart", add_upstairs.bind(long_ones, 2))
	work = TownWork.new(self)
	add_child(work)
	work.look_about()
	await town.call("_breath")
	await town.call("_apart", work.look_further)
	var at_work: int = await town.call("_apart", work.hire.bind(WORKERS))
	await town.call("_apart", add.bind(STRANGERS - at_work))
	looks = JERSEYS
	await town.call("_apart", add.bind(HIS_OWN, HIS_SQUARE, 26.0))
	looks = LOOKS_HERE
	if bool(town.get("gently")):   # all of them now, or he would walk in among a new one every frame
		while waiting():
			(_due.pop_front() as Callable).call()
			await town.call("_breath")
	splashers = NebulaPlay.new(self)   # after the strangers, who would all be somebody else if anything were drawn before them
	add_child(splashers)
	await splashers.come_out()
	_models.clear()
	settled = true


## The gate has come down, or jammed again: the town talks about something else.
func bridge_moved() -> void:
	GameState.set_flag(BRIDGE, ground.freed)
	for n in folk:
		n.erase("saying")
	cuthbert_waits()
	if ways != null:
		ways.bridge_moved()


func tide_moved() -> void:
	turned = true
	flooded = flooded or ground.tide == "high"


## The quest has moved the water: so has what people say about it.
func water_is(empty: bool, full: bool) -> void:
	if GameState.get_flag(EMPTY) == empty and GameState.get_flag(FULL) == full:
		return
	GameState.set_flag(EMPTY, empty)
	GameState.set_flag(FULL, full)
	for n in folk:
		n.erase("saying")


func stale(id: String) -> bool:
	# He has raced for a cousin, so the greeters can't call him undecided.
	if id in UNDECIDED and KartMemory.recall().sided > 0:
		return true
	if ground.freed:
		return id in BEFORE_BRIDGE
	if quest == null:
		return false
	return quest.flooded and id in OF_THE_MUD or quest.drained and id in OF_THE_FLOOD


func side_of(n: Dictionary) -> String:
	return n.get("side", "west" if (n["pos"] as Vector3).x < MIDDLE else "east")


## Tad brings his own, and so does Posy.
func file_of(id: String) -> String:
	if id.begins_with(door_talk()):
		return DOORS
	if id.begins_with(street_talk()) or id.begins_with(MIME):
		return PASSING
	return TadDay.LINES if id.begins_with("dv_tad") else PosyCart.LINES if id.begins_with("posy_") else GearStall.LINES if id.get_slice("_", 0) in STALLS else DivideCave.LINES if id.begins_with("cave_") else super(id)


func door_talk() -> String:
	return "dv_door_"


func street_talk() -> String:
	return "dv_passing_"


# --- The mimes ------------------------------------------------------------------------------------------------------------------------

const MIME := "dv_mime_"
const MIMING: Array[String] = ["pull", "open_door", "bow", "wave", "shrug", "pick_high"]   ## what they do where they stand

func talks_shop(n: Dictionary) -> bool:
	return super(n) and not n.has("mime")   # they never say a word, whatever they're doing


func talks_of(n: Dictionary) -> String:
	return MIME if n.has("mime") else street_talk()


## Three in every five on the Archduke's side who have no job are in stripes and a beret (the user, 2026-12-31: "Not all, but a noticable amount"; they moved over
## from the Duchess's with the makeover, 2027-01-01).
func _dress_stranger(body: KitCreature, at: Vector3) -> Dictionary:
	if at.x >= MIDDLE or hiring:   # a job comes with things to say about it
		return {}
	_west += 1
	var turn := _west % 5 in [1, 2, 4]
	if body.creature.ends_with("_bright") and not body.creature.begins_with("frog_slim"):   # their own clothes are the point of them: the next one along is the mime (the slim frogs look right in a jersey)
		_owed += int(turn)
		return {}
	if not turn:
		if _owed == 0:
			return {}
		_owed -= 1
	KitOutfit.wear(body, "mime")
	if body.action == "walk":
		return {"mime": true}
	return {"mime": true, "clip": MIMING[_west % MIMING.size()], "again": _clock + _rng.randf_range(2.0, 6.0)}


## Most of what they do is over in a moment, so they do it again.
func _mime_on() -> void:
	for n in folk:
		if n.has("again") and _clock > float(n["again"]) and not n.has("faces"):
			n["again"] = _clock + _rng.randf_range(4.0, 7.0)
			n["clip"] = MIMING[_rng.randi() % MIMING.size()]
			n["on"] = ""


func stranger_line(n: Dictionary) -> String:
	return "..." if n.has("mime") else super(n)


func tags_at(at: Vector3) -> Array[String]:
	return ["west" if at.x < MIDDLE else "east", "after" if ground.freed else "before"]


# --- Finding places -----------------------------------------------------------------------------------------------------------------

func _in(block: String, x: float, y: float, z: float) -> Vector3:
	return (_blocks[block]["node"] as Node3D).global_transform * Vector3(x, y, z)


## A stop on a block's walkway, in the block's own metres. `turn` 0 looks out from the wall.
func _up(block: String, x: float, y: float, z: float, turn := 0.0, clip := STAND, secs := 30.0) -> Dictionary:
	return {"at": _in(block, x, y, z), "turn": (_blocks[block]["node"] as Node3D).rotation.y + turn, "clip": clip, "secs": secs}


## Along the block's own stairs from one spot to another.
func _by_stairs(block: String, from: Vector3, to: Vector3) -> PackedVector3Array:
	var trail: PackedVector3Array = _blocks[block]["trail"]
	var ends: Array = []
	for p: Vector3 in [from, to]:
		var on: Array[int] = []
		for i in trail.size() - 1:
			if Geometry3D.get_closest_point_to_segment(p, trail[i], trail[i + 1]).distance_to(p) < 0.9:
				on.append(i)
		ends.append(on)
	var best := Vector2i(-1, -1)
	for a: int in ends[0]:
		for b: int in ends[1]:
			if best.x < 0 or absi(a - b) < absi(best.x - best.y):
				best = Vector2i(a, b)
	var path := PackedVector3Array([from])
	if best.x >= 0:
		path.append(Geometry3D.get_closest_point_to_segment(from, trail[best.x], trail[best.x + 1]))
		var i := best.x
		while i != best.y:
			path.append(trail[i + 1] if best.y > best.x else trail[i])
			i += signi(best.y - best.x)
		path.append(Geometry3D.get_closest_point_to_segment(to, trail[best.y], trail[best.y + 1]))
	path.append(to)
	return path


# --- Things made by script ----------------------------------------------------------------------------------------------------------

# --- The cousins ---------------------------------------------------------------------------------------------------------------------

const DUKE := {"creature": "frog_slim_gent_bright", "height": 1.62, "outfit": "archduke", "eyes": true}
const DUKES_MAN := {"creature": "frog_gent_bright", "height": 1.3, "width": 0.9, "outfit": "archduke_servant"}
const DUCHESS := {"creature": "frog_lady_bright", "height": 1.1, "width": 1.2, "outfit": "duchess", "eyes": true}
const DUCHESSS_MAID := {"creature": "toad_lady_bright", "height": 0.95, "width": 1.1, "outfit": "duchess_servant"}
const TANSLEY := {"creature": "toad_gent_bright", "height": 1.26, "width": 0.9, "outfit": "archduke_servant"}
const POBBLE := {"creature": "frog_lady_bright", "height": 1.0, "width": 1.1, "outfit": "duchess_servant"}
const TOLLIVER := {"creature": "teeterlow", "height": 1.55, "tint": Color(0.82, 0.9, 1.0)}
const DILLY := {"creature": "otter", "height": 1.15, "outfit": "cap"}
const NETTLE := {"creature": "mouse_child", "height": 0.92, "bright": 1.05, "tint": Color(1.0, 0.76, 0.56), "outfit": "vole"}
const ORRIN := {"creature": "toad_gent_bright", "height": 1.0, "outfit": "cap"}
const MAUDIE := {"creature": "toad_lady_bright", "height": 0.94, "outfit": "straw"}
const PLASHETT := {"creature": "newt_bright", "height": 1.0, "outfit": "beret"}
const OAKES := {"creature": "otter", "height": 1.02, "bright": 1.25, "rich": 0.45, "outfit": "captain"}
const PELL := {"creature": "squirrel_gent", "height": 0.95}
const CUTHBERT := {"creature": "frog_slim_gent_bright", "height": 1.12, "outfit": "beret"}
const TAD := {"creature": "tad", "height": Tad.TALL, "scale": 1.0}   ## what he does is TadDay's

func _cousins() -> void:
	var over := Vector2(150, 190)
	await town.call("_breath")
	person("archduke", DUKE, [_stop(Vector2(70, 204), ARRIVE, "talk_hip", 40.0), _stop(Vector2(76, 194), over, "argue", 30.0), _stop(Vector2(62, 188), over, STAND, 30.0)])
	await town.call("_breath")
	person("archduke_servant", DUKES_MAN, [_stop(Vector2(72.6, 203.4), Vector2(66, 206), STAND, 42.0), _stop(Vector2(74, 197), Vector2(76, 194), STAND, 30.0), _stop(Vector2(60.5, 190), Vector2(62, 188), STAND, 30.0)])["side"] = "west"
	var west := Vector2(80, 190)
	await town.call("_breath")
	person("duchess", DUCHESS, [_stop(Vector2(151, 200), Vector2(100, 215), "talk_hip", 40.0), _stop(Vector2(151, 188), west, "argue", 30.0), _stop(Vector2(153, 167), west, STAND, 30.0)])
	await town.call("_breath")
	person("duchess_servant", DUCHESSS_MAID, [_stop(Vector2(153, 201.5), Vector2(151, 200), STAND, 42.0), _stop(Vector2(153, 190), Vector2(151, 188), STAND, 30.0), _stop(Vector2(155, 168.5), Vector2(153, 167), STAND, 30.0)])["side"] = "east"


## The two who are paid to welcome people and find out whose side they're on, each with half of the way in.
func _greeters() -> void:
	var across := Vector2(-DOWN_THE_ROAD.y, DOWN_THE_ROAD.x)
	var road := GATE - DOWN_THE_ROAD * 12.0
	for g: Array in [["tansley", TANSLEY, -1.0, "west", KitOutfit.MUSTARD, "WELCOME TO TIDESEND (HIS)"], ["pobble", POBBLE, 1.0, "east", KitOutfit.BLUE, "WELCOME TO TIDESEND (HERS)"]]:
		var out := across * float(g[2])
		var at := GATE + out * 1.65
		await town.call("_breath")
		person(g[0], g[1], [_stop(at, road, STAND)])["side"] = g[3]
		var mat := GATE + out * 0.72 - DOWN_THE_ROAD * 0.6
		_box(Vector3(1.36, 0.04, 1.0), g[4], _on(mat) + Vector3.UP * 0.02, Vector3(0, _towards(mat, mat - DOWN_THE_ROAD), 0))
		var post := GATE + out * 3.0 + DOWN_THE_ROAD * 1.3
		_board(g[5], _on(post), _towards(post, road), 1.7)


func _landing() -> void:
	# the toll hut's counter, in front of its door
	var hut := {}
	for d in (town.get("_houses") as PlankHouses).doors:
		if hut.is_empty() or (d["at"] as Vector3).distance_to(Vector3(45.5, 1.4, 206)) < (hut["at"] as Vector3).distance_to(Vector3(45.5, 1.4, 206)):
			hut = d
	var out: Vector2 = hut["out"]
	var door := Vector2(hut["at"].x, hut["at"].z)
	var turn := atan2(out.x, out.y)
	var desk := door + out * 3.3
	_counter = _on(desk)
	_counter_way = Vector3(out.x, 0, out.y)
	var c := Node3D.new()
	c.position = _counter
	c.rotation.y = turn
	add_child(c)
	_box(Vector3(2.0, 0.1, 0.62), Color("9a7650"), Vector3(0, 0.78, 0), Vector3.ZERO, c)
	_box(Vector3(1.8, 0.74, 0.44), WOOD, Vector3(0, 0.37, 0), Vector3.ZERO, c)
	_box(Vector3(0.4, 0.05, 0.3), CHALK, Vector3(-0.45, 0.85, 0.02), Vector3(0, 0.2, 0), c)   # his book, "Weather"
	_pole(0.07, 0.06, 0.12, Color("394a6b"), Vector3(-0.1, 0.89, -0.1), Vector3.ZERO, c)
	_tin = Node3D.new()   # what he does with the bribes
	_tin.position = Vector3(0.78, 0.83, -0.02)
	c.add_child(_tin)
	_pole(0.13, 0.13, 0.24, Color("7f9aa3"), Vector3(0, 0.12, 0), Vector3.ZERO, _tin)
	_pole(0.133, 0.133, 0.13, Color("efe2bd"), Vector3(0, 0.12, 0), Vector3.ZERO, _tin)
	var label := Label3D.new()
	label.text = "ONIONS"
	label.font_size = 40
	label.pixel_size = 0.0013
	label.outline_size = 0
	label.modulate = Color("4a2c22")
	label.position = Vector3(0, 0.12, 0.15)
	UIStyle.paint_sign(label, "notice")
	_tin.add_child(label)
	await town.call("_breath")
	person("tolliver", TOLLIVER, [_stop(door + out * 2.35, desk + out, STAND)])["reach"] = 1.0
	var side := out.orthogonal()
	await town.call("_breath")
	person("bribe_west", DUKES_MAN, [_stop(desk + side * 5.0 + out * 1.0, desk, STAND)])["side"] = "west"
	await town.call("_breath")
	person("bribe_east", DUCHESSS_MAID, [_stop(desk - side * 5.0 + out * 1.4, desk, STAND)])["side"] = "east"
	# the ferry
	var line: PackedVector2Array = ground.way("ferry")["line"]
	await town.call("_breath")
	person("dilly", DILLY, [_ferry_stop(line[0], line[-1])])
	for end: Array in [[line[0], line[-1]], [line[-1], line[0]]]:   # so that anybody can see what she does (the user, 2026-12-31)
		var spot := _sign_by_ferry(end[0], end[1])
		_board("DILLY'S DALLY\nBOAT RIDES ACROSS THE DIVIDE", _on(spot), _towards(end[1], end[0]), 2.3)
		to_read.append({"at": _on(spot), "talk": "dv_dilly_sign"})


## Posy's cart, in the mud by the road in: she is the first to need him (docs/plans/side-quests.md).
func _shop() -> void:
	posy = PosyCart.new(self, POSY_AT, POSY_FACES)
	add_child(posy)
	await town.call("_breath")
	person("posy", PosyCart.WHO, posy.stops())
	posy.stand()
	trouble.add("posy", "posy_shouts", func() -> bool: return heard.has("posy_stuck"), posy.out, "divide_posy")
	for id: String in STALLS:
		var stall := GearStall.new(id, self, STALLS[id][0], STALLS[id][1])
		stalls[id] = stall
		add_child(stall)
		await town.call("_breath")
		person(id, GearStall.KEEPERS[id]["who"], stall.stops())["reach"] = 1.0


## Dilly pulls the rope: she is aboard while it moves, and then on whichever bank it stopped at.
func ferry_moves(off: bool, boat: Node3D, berth: float) -> void:
	ways.ferry_moves(off, boat)
	var n := who("dilly")
	n["aboard"] = boat if off else null
	if off:
		n["clip"] = "pull"
		return
	n["clip"] = STAND
	var line: PackedVector2Array = ground.way("ferry")["line"]
	var s := _ferry_stop(line[0], line[-1]) if berth < 0.5 else _ferry_stop(line[-1], line[0])
	n["stops"] = [s] as Array[Dictionary]
	n["turn"] = s["turn"]
	(n["body"] as Node3D).position = s["at"]
	n["pos"] = s["at"]
	n["until"] = INF


func tick(delta: float, cam: Camera3D, pip: Vector3) -> void:
	super(delta, cam, pip)
	_mime_on()
	if ways != null:
		ways.tick(delta, cam, pip)
	var n := who("dilly")
	if n.get("aboard") != null and not away:
		var boat: Node3D = n["aboard"]
		(n["body"] as Node3D).position = boat.global_transform * Vector3(1.5, 0.27, 0.55)
		n["pos"] = (n["body"] as Node3D).position
		n["turn"] = boat.global_rotation.y + PI * 0.5


## Beside where she stands, out of the way of getting on.
func _sign_by_ferry(end: Vector2, far: Vector2) -> Vector2:
	var hers: Vector3 = _ferry_stop(end, far)["at"]
	var inland := (end - far).normalized()
	for r in range(5, 14):
		for side: float in [1.0, -1.0]:
			for back: float in [0.4, 1.4, 2.6]:
				var p := Vector2(hers.x, hers.z) + inland.orthogonal() * side * r * 0.5 + inland * back
				if ground.can_walk(p) and ground.house_at(p, 1.3) < 0 and ground.water_at(p) < -0.6:
					return p
	return Vector2(hers.x, hers.z) + inland * 2.0


func _ferry_stop(end: Vector2, far: Vector2) -> Dictionary:
	var at := end
	for r in 14:
		for k in 16:
			var p := end + Vector2.from_angle(TAU * k / 16.0) * r * 0.5
			if ground.can_walk(p) and ground.house_at(p, 0.6) < 0 and ground.water_at(p) < -0.3:
				return _stop(p, p * 2.0 - far, STAND)
	return _stop(at, far)


# --- The Leaning Fifteen --------------------------------------------------------------------------------------------------------------

func _fifteen() -> void:
	const T := "tenement"
	var node: Node3D = _blocks[T]["node"]
	# Nettle and the washing, one floor up
	await town.call("_breath")
	person("nettle", NETTLE,
			[_up(T, -1.35, 2.67, 2.25, -1.4, "pick_high", 26.0), _up(T, -3.0, 2.68, 2.35, 2.9, "scratch", 14.0)])
	var rope := Vector3(-3.24, 4.05, 2.02)
	_box(Vector3(1.7, 0.03, 0.03), Color("cbb58c"), rope, Vector3.ZERO, node)
	_prop = _pole(0.03, 0.04, 1.75, WOOD, Vector3(-3.05, 3.52, 2.2), Vector3(-0.12, 0, 0.05), node)
	var cloths: Array[Color] = [Color("b8483f"), Color("f2ead6"), Color("4f7f8c"), Color("d9a02b"), Color("f2ead6")]
	for i in cloths.size():
		var long := 0.5 if i % 2 == 0 else 0.34
		var peg := Node3D.new()
		peg.position = rope + Vector3(-0.68 + i * 0.34, 0, 0)
		node.add_child(peg)
		_box(Vector3(0.26, long, 0.03), cloths[i], Vector3(0, -long * 0.5, 0), Vector3.ZERO, peg)
		_washing.append(peg)
	washing_is(false)
	for peg in _washing:
		(town.get("dressing") as TownDressing).washing.add_peg(peg, town, 0.26, 0.5)
	# the Sopwells, and the chalk line between them: over the boards, up the wall and across the clock
	const LINE := -2.45
	await town.call("_breath")
	person("orrin", ORRIN,
			[_up(T, LINE - 0.75, 4.88, 2.3, 0.35, STAND, 70.0), _up(T, LINE - 0.95, 4.88, 2.35, 0.1, "headache", 30.0)])
	var home := _up(T, LINE + 0.75, 4.88, 2.25, -0.35, "talk", 70.0)
	var out_at := _up(T, -0.4, 2.67, 2.3, -1.5, "talk", 45.0)
	out_at["path"] = _by_stairs(T, home["at"], out_at["at"])
	home["path"] = _by_stairs(T, out_at["at"], home["at"])
	await town.call("_breath")
	person("maudie", MAUDIE, [home, out_at])
	_box(Vector3(0.07, 0.02, 1.25), CHALK, Vector3(LINE, 4.90, 2.46), Vector3(0, 0.05, 0), node)
	_box(Vector3(0.07, 1.9, 0.02), CHALK, Vector3(LINE, 5.83, 1.9), Vector3(0, 0, 0.02), node)
	_pole(0.24, 0.24, 0.07, CHALK, Vector3(LINE, 6.25, 1.94), Vector3(PI * 0.5, 0, 0), node)
	_box(Vector3(0.05, 0.5, 0.02), Color("a9a596"), Vector3(LINE, 6.25, 1.99), Vector3.ZERO, node)
	_box(Vector3(0.03, 0.17, 0.02), Color("2b2622"), Vector3(LINE - 0.05, 6.3, 2.0), Vector3(0, 0, 0.7), node)
	_box(Vector3(0.03, 0.12, 0.02), Color("2b2622"), Vector3(LINE + 0.05, 6.24, 2.0), Vector3(0, 0, -1.4), node)
	# Reader Plashett, in the bath
	var bath := Vector3(-3.55, 7.12, 2.45)
	await town.call("_breath")
	person("plashett", PLASHETT, [_up(T, bath.x, bath.y + 0.32, bath.z - 0.05, 1.2, "sit_floor")])["reach"] = 0.4
	for r: Array in [[0.62, 0.0, 0.5, Color("b9c3c4")], [0.66, 0.5, 0.06, Color("8f9a9c")]]:
		var tub := _pole(float(r[0]) - 0.06, r[0], r[2], r[3], bath + Vector3(0, float(r[1]) + float(r[2]) * 0.5, 0), Vector3.ZERO, node)
		(tub.mesh as CylinderMesh).cap_top = false
		(tub.mesh as CylinderMesh).cap_bottom = float(r[1]) == 0.0
		tub.scale = Vector3(1.0, 1.0, 0.72)
		var inside := (_shade(r[3]) as ShaderMaterial).duplicate() as ShaderMaterial
		tub.material_override = inside
	var suds := _pole(0.58, 0.58, 0.02, Color("cfe6e8"), bath + Vector3(0, 0.40, 0), Vector3.ZERO, node)
	suds.scale = Vector3(1.0, 1.0, 0.72)
	for i in 14:
		var ball := SphereMesh.new()
		ball.radius = 0.05 + 0.03 * (i % 3)
		ball.height = ball.radius * 2.0
		ball.radial_segments = 8
		ball.rings = 4
		var a := i * 2.4
		_thing(ball, Color("f4fbfb"), bath + Vector3(sin(a) * 0.45, 0.43, cos(a) * 0.3), Vector3.ZERO, node)
	# Captain Oakes and her telescope, at the end of the top floor
	await town.call("_breath")
	person("oakes", OAKES, [_up(T, -3.75, 9.32, 2.3, 0.5, STAND)])
	var foot := Vector3(-3.45, 9.32, 2.86)
	for k in 3:
		_pole(0.025, 0.02, 1.0, WOOD, foot + Vector3(sin(TAU * k / 3.0) * 0.14, 0.45, cos(TAU * k / 3.0) * 0.14), Vector3(-cos(TAU * k / 3.0) * 0.28, 0, sin(TAU * k / 3.0) * 0.28), node)
	_pole(0.055, 0.08, 0.75, Color("c79a3f"), foot + Vector3(0, 1.0, 0.0), Vector3(PI * 0.5 + 0.18, 0.4, 0), node)
	# Pell, sitting on the eaves beside the gable with their feet over the edge. The height is their soles': a sitter's seat is well above.
	await town.call("_breath")
	var pell := person("pell", PELL, [_up(T, 1.35, 11.0, 2.4, 0.0, "sit_talk")])
	pell["over"] = 3.0
	pell["reach"] = 0.6
	var name_board := _in(T, -3.6, 0.0, 5.0)
	name_board.y = ground.stand(Vector2(name_board.x, name_board.z), -INF)
	_board("THE LEANING FIFTEEN", name_board, node.rotation.y, 1.9)
	to_read.append({"at": name_board, "talk": "dv_fifteen_sign"})


## The two who missed each other in the cliff.
func _moles() -> void:
	cave = DivideCave.new(town, self)
	add_child(cave)
	await cave.add_them()


## The ones who live it up, the ones who are at peace, and the two who just get on with it.
func _two_ways() -> void:
	ways = DivideWays.new(self)
	add_child(ways)
	await ways.add_them()


# --- The Duchess's bank ---------------------------------------------------------------------------------------------------------------

func _far_bank() -> void:
	var at := Vector2(173, 148.7)
	await town.call("_breath")
	person("cuthbert", CUTHBERT, [_stop(at, at + Vector2(0.3, -1.6), "pick_high", 20.0), _stop(at + Vector2(-2.6, 0.2), at + Vector2(-3, 6), "look_about", 14.0)])
	cuthbert_waits()
	var spot := at + Vector2(0.3, -1.5)
	_board("OLDER THAN THAT ONE", _on(spot), _towards(spot, at + Vector2(0, 3)), 1.9)
	var west := Vector2(35.4, 107.6)
	_board("OLDEST BRIDGE IN TOWN", _on(west), _towards(west, west + Vector2(2, 3)), 1.9)
	var wet := at + Vector2(-6.0, -2.2)
	_board("WET PAINT", _on(wet), _towards(wet, wet + Vector2(0.5, 3)), 1.2)
	_pole(0.15, 0.17, 0.28, Color("7d8a8c"), _on(at + Vector2(0.4, 0.9)) + Vector3.UP * 0.14)
	_pole(0.14, 0.14, 0.02, Color("4a2c22"), _on(at + Vector2(0.4, 0.9)) + Vector3.UP * 0.28)
	# nine small frogs and a bucket on the warren's steps
	const W := "warren"
	var first := true
	for i in 9:
		var z := 5.4 - (i / 2) * 0.42       # two by two up the steps, with room to pass between them, and the last one at the top
		var x := (-0.62 if i % 2 == 0 else 0.62) + 0.06 * sin(i * 3.0)
		var spot3 := _in(W, x, clampf(0.45 * (5.55 - z) / 1.45, 0.05, 0.47), z)
		var small := {"creature": "tadpole" if i == 8 else "frog_child_bright", "height": 0.46 + 0.05 * (i % 4)}
		await town.call("_breath")
		var n := person("mudges" if first else "mudge_%d" % i, small, [{"at": spot3, "turn": (_blocks[W]["node"] as Node3D).rotation.y + 0.25 * sin(i * 2.0), "clip": ["sit", "sit_talk", "sit_clap", "sit"][i % 4]}])
		n["mudge"] = true
		n["small"] = true
		n["reach"] = 0.4
		first = false
	var pail := _in(W, -1.35, 0.0, 5.5)
	pail.y = ground.stand(Vector2(pail.x, pail.z), -INF)
	_pole(0.15, 0.2, 0.34, Color("8f9a9c"), pail + Vector3.UP * 0.17)
	_rod = Node3D.new()   # in the first one's hands, its line hanging in front of them all
	_rod.position = _in(W, -0.62, 0.0, 5.6)
	_rod.position.y = pail.y + 0.3
	_rod.rotation.y = (_blocks[W]["node"] as Node3D).rotation.y
	add_child(_rod)
	_pole(0.03, 0.012, 2.4, WOOD, Vector3(0, 0.62, 1.0), Vector3(1.02, 0, 0), _rod)
	_box(Vector3(0.012, 1.3, 0.012), CHALK, Vector3(0, 0.62, 2.03), Vector3.ZERO, _rod)
	_pole(0.05, 0.05, 0.1, Color("b8483f"), Vector3(0, 0.12, 2.03), Vector3.ZERO, _rod)


## From the morning after the bridge comes down he is at the Duchess's end of it with a blank board, calling for whoever did it (the user, 2026-12-31:
## "No quest giver. How does pip know to do that?").
func at_the_bridge() -> bool:
	return ground.freed and (quest == null or not quest.tad.evening())


func _sign_spot() -> Vector2:
	var line: PackedVector2Array = town.call("_freed_way")["line"]
	return line[-1] + (line[-1] - line[-2]).normalized() * 1.0 + Vector2(-4.5, -6.4)   # clear of where the Duchess stands


func cuthbert_waits() -> void:
	var n := who("cuthbert")
	if n.is_empty():
		return
	var there := at_the_bridge()
	var signed := _sign != null or (quest != null and quest.sign_said != "")
	if there and not signed and _blank == null:
		_blank = _board("", _on(_sign_spot()), _towards(_sign_spot(), _sign_spot() + Vector2(3, 1.5)), 2.2)
	elif _blank != null and (signed or not there):
		_blank.queue_free()
		_blank = null
	if there == n.has("at_bridge"):
		return
	if there:
		n["at_bridge"] = n["stops"]
		var by := _sign_spot() + Vector2(1.5, 1.9)
		n["stops"] = [_stop(by, _sign_spot() + Vector2(8, 5), STAND)] as Array[Dictionary]
		trouble.add("cuthbert", "dv_cuthbert_shouts", func() -> bool: return heard.has("dv_cuthbert_true_sign"),
				func() -> bool: return _sign != null or (quest != null and quest.sign_said != ""), "divide_sign", false)
	else:
		n["stops"] = n["at_bridge"]
		n.erase("at_bridge")
		trouble.drop("cuthbert")
	var s: Dictionary = n["stops"][0]
	n["stop"] = 0
	n["pace"] = 0.0
	n["until"] = INF if there else _clock + 20.0
	n["clip"] = s["clip"]
	n["on"] = ""
	n["turn"] = s["turn"]
	n["pos"] = s["at"]
	(n["body"] as Node3D).position = s["at"]
	(n["body"] as Node3D).rotation.y = s["turn"]


## Dripping, or dried stiff and holding itself up, with no prop.
func washing_is(dry: bool) -> void:
	_prop.visible = not dry
	for i in _washing.size():
		_washing[i].set_meta("stiff", null)   # null takes it off
		if dry:
			_washing[i].set_meta("stiff", true)
		_washing[i].rotation = Vector3(-1.25 if dry else 0.06, 0, 0.0 if dry else 0.04 * (i % 3 - 1))


func rod_is(taken: bool) -> void:
	_rod.visible = not taken


# --- Who says what ---------------------------------------------------------------------------------------------------------------------

func next_for(n: Dictionary) -> String:
	var id: String = n["id"]
	var over := ground.freed
	var after := func(who_: String) -> String: return "dv_%s_after" % who_ if over else ""
	if n.has("splasher"):
		return next_talk(NebulaPlay.TALK)
	if n.has("mudge"):
		if over:
			return next_talk("dv_mudges", "dv_mudges_after")
		if quest != null and quest.has_flood:
			if not heard.has("dv_mudges_again"):
				return "dv_mudges_again"
			return ["dv_mudges_1", "dv_mudges_2", "dv_mudges_3", "dv_mudges_again"][_round("mudges", 4)]
		if not heard.has("dv_mudges"):
			return "dv_mudges"
		if not explained():   # the Duchess comes out over the rod, so not before he knows what she's cross about
			return ["dv_mudges_1", "dv_mudges_2", "dv_mudges_3"][_round("mudges_wait", 3)]
		return ["dv_mudges_rod", "dv_mudges_1", "dv_mudges_rod", "dv_mudges_2", "dv_mudges_rod", "dv_mudges_3"][_round("mudges", 6)]
	if quest != null and not over:
		if id in ["archduke", "duchess"] and quest.owes(id):
			return "dv_%s_caught" % id
		if id == "nettle" and quest.has_drain:
			return "dv_nettle_dry"
		if id == "dilly" and quest.owned_up and not quest.has_hold:
			return "dv_dilly_owned"
		if id == "archduke" and quest.flooded:
			return next_talk("dv_archduke", "dv_archduke_full")
		if id == "duchess" and quest.drained:
			return next_talk("dv_duchess", "dv_duchess_full" if quest.flooded else "dv_duchess_dry")
	if id == "dilly" and heard.has("dv_friends") and not heard.has("dv_dilly_friends") and not ways.riding():
		return "dv_dilly_friends"
	if ways.has(id):
		return ways.next_talk(id)
	if id == "dilly" and over:   # everything she says knows about the bridge
		return next_talk("dv_dilly_bridge", "dv_dilly_after")
	match id:
		"tansley", "pobble":
			if raced_for_fun() and heard.has("dv_" + id) and not heard.has("dv_%s_fun" % id):
				return "dv_%s_fun" % id
		"tolliver":
			if quest != null and quest.wants_soup():
				return "dv_tolliver_soup"
			if not heard.has("dv_tolliver"):
				return "dv_tolliver"
			if over and not heard.has("dv_tolliver_after"):
				return "dv_tolliver_after"
			if heard.has("dv_tolliver_bribe") and not heard.has("dv_tolliver_quiet") and _round("ask", 3) == 0:
				return "dv_tolliver_ask"
			if heard.has("dv_tolliver_quiet") and not heard.has("dv_tolliver_quiet_after"):
				return "dv_tolliver_quiet_after"
		"orrin", "maudie":
			var other := "maudie" if id == "orrin" else "orrin"
			if (who(other)["pos"] as Vector3).distance_to(n["pos"]) < 3.0:
				if over and heard.has("dv_sopwells_after"):
					return next_talk("dv_sopwells", "dv_sopwells_after_again")
				return next_talk("dv_sopwells", after.call("sopwells"))
			if not over:
				return "dv_%s_alone" % id
			return "dv_sopwells_after_again"
		"plashett":
			if heard.has("dv_plashett") and turned and not heard.has("dv_plashett_right"):
				return "dv_plashett_right"
		"oakes":
			var bobs := ground.tide == "high" or (quest != null and quest.bobbing())
			if (heard.has("dv_oakes") or (quest != null and quest.flooded)) and flooded and bobs and not heard.has("dv_oakes_floats"):
				return "dv_oakes_floats"
		"tad":
			return quest.tad.small_talk()
		"posy":
			return posy.next_talk()
		"wilf", "enid":
			return cave.next_talk(n["id"])
		"biff", "tuck":
			return (stalls[n["id"]] as GearStall).next_talk()
		"cuthbert":
			if _sign == null and n.has("at_bridge"):
				return "dv_cuthbert_true_sign_again" if heard.has("dv_cuthbert_true_sign") else "dv_cuthbert_true_sign"
			if _sign == null:
				return next_talk("dv_cuthbert")
	return next_talk("dv_" + id, after.call(id))


func _round(what: String, of: int) -> int:
	_turns[what] = int(_turns.get(what, -1)) + 1
	return int(_turns[what]) % of


func _talk(n: Dictionary) -> void:
	var id := next_for(n)
	if n["id"] == "tolliver" and not explained():
		await toll()
		return
	if id == "dv_tolliver_soup":
		if not heard.has("dv_tolliver_bribe"):   # what he does comes before what he keeps under the counter
			await bribe()
			view = []
			frame_two(n["pos"], n)
		await play(id)
		quest.learn_stink()
		return
	if n["id"] == "tolliver" and heard.has("dv_tolliver") and not heard.has("dv_tolliver_bribe"):
		await bribe()
		return
	var i := -1
	if id == "dv_mudges_rod":
		if await ask(id, "Grab the hook", "Not today") and quest != null:
			await quest.be_a_fish()
		return
	if n.has("splasher"):
		if not quick:
			splashers.look(0.4)
		if await ask(id, "Jump in", "Not now"):
			await splashers.join_in()
		return
	match n["id"]:
		"tansley", "pobble":   # from up the road, or the other one's hat fills the picture
			if not quick:
				var up := GATE - DOWN_THE_ROAD * 4.4
				view = [_on(up) + Vector3.UP * 1.9, (n["pos"] as Vector3).lerp(_pip.global_position, 0.3) + Vector3.UP * 0.75]
		"dilly":
			if await ask(id, "Ride across", "Stay here"):
				(func() -> void: town.call("_ride")).call_deferred()
			return
		"nettle":
			if ground.freed and quest != null:
				if await ask(id, "Get the washing in", "Not now"):
					quest.get_the_washing_in.call_deferred()
				return
		"archduke", "duchess":
			if quest != null and quest.tad.evening():
				await quest.tad.bedtime()
				return
			if quest != null and id.ends_with("_caught"):
				await play(id)
				quest.caught(n)
				return
			if id == "dv_%s_after" % n["id"] and not heard.has("dv_%s_pays" % n["id"]):
				await play(id)
				await play("dv_%s_pays" % n["id"])
				paid(PAYS[n["id"]])
				return
		"tad":
			if quest != null and TadDay.later_evening():
				await quest.tad.supper_time()
				return
		"posy":
			await posy.talk()
			return
		"wilf", "enid":
			await cave.talk(n)
			return
		"anatole", "odile", "bastien", "anand", "pillai", "kamala":
			await ways.talk(n, id)
			return
		"biff", "tuck":
			await (stalls[n["id"]] as GearStall).talk()
			return
		"cuthbert":
			await play(id)
			if id.begins_with("dv_cuthbert_true_sign") and said[-1] != "dv_sign_think":
				_true_sign()
			return
	await play(id)
	if n["id"] == "tolliver" and heard.has("dv_tolliver") and is_inf(_bribe_ready):
		_bribe_ready = _clock + 20.0


## Nettle has something to say about how it went.
func nettle_says(id: String) -> void:
	if talking:
		return
	talking = true
	var n := who("nettle")
	_turn_pip(n["pos"])
	n["faces"] = _pip
	if not quick:
		frame_two(n["pos"], n)
	await play(id)
	if id == "dv_nettle_won":
		if not heard.has("dv_nettle_pays"):
			await play("dv_nettle_pays")
			paid(20)
		else:
			paid(5)
	n.erase("faces")
	view = []
	talking = false


func read_out(words: Dictionary) -> void:
	if talking or quick or words["talk"] != "dv_anatole_toast":
		await super(words)
		return
	talking = true
	_quiet()
	_speaking = {}
	await ways.hear_toast()
	view = []
	talking = false


## Whichever words he picked go up at the Duchess's end of the bridge, where Cuthbert can see them.
func _true_sign(picked := "") -> void:
	if picked == "":
		picked = said[-1]
		if quest != null:
			quest.sign_said = picked
			quest.keep()
		if QuestLog.status("divide_sign") == QuestLog.Status.NOT_STARTED:
			QuestLog.settle("divide_sign")   # asked and answered in one talk: on his list as done, with nothing announced
	var words := "THIS IS A BRIDGE."
	if picked == "dv_sign_oldest":
		words = "OLDEST BRIDGE IN TOWN (SINCE TODAY)."
	elif picked == "dv_sign_smell":
		words = "PIP DID THIS. SORRY ABOUT THE SMELL."
	var end := _sign_spot()
	_sign = _board(words, _on(end), _towards(end, end + Vector2(3, 1.5)), 2.2)
	cuthbert_waits()


# --- The scenes ------------------------------------------------------------------------------------------------------------------------

## What happens by itself as he walks about. False when nothing did.
func watch(pip: Vector3) -> bool:
	if talking or away or quick:
		return false
	var at := Vector2(pip.x, pip.z)
	if not _arrived and not heard.has("dv_arrive_sight") and at.distance_to(ARRIVE) < FIRST_SEEN:
		talking = true
		_finish(first_sight)
		return true
	if not _arrived and at.distance_to(GATE) < 6.5:
		arrive()
		return true
	if _arrived and not explained() and at.distance_to(Vector2(_counter.x, _counter.z)) < 15.0 and _open_to_counter(pip):
		talking = true
		_finish(toll)
		return true
	if _arrived and _would_row() and [who("archduke"), who("duchess")].any(func(n: Dictionary) -> bool: return (n["pos"] as Vector3).distance_to(pip) < 9.0):
		talking = true
		_finish(row)
		return true
	if _arrived and explained() and not heard.has("dv_tolliver_bribe") and _clock > (45.0 if is_inf(_bribe_ready) else _bribe_ready) and at.distance_to(Vector2(_counter.x, _counter.z)) < 9.0:
		talking = true
		_finish(bribe)
		return true
	return false


func _finish(scene: Callable) -> void:
	await scene.call()
	view = []
	talking = false


## The town as Pip first sees it, from the top of the causeway. Then he walks down.
func first_sight() -> void:
	var sight := func(i: int, _t: String) -> void:
		if i == 0 or i == 1:
			_look_out(OVER_TOWN)
		elif i == 2 or i == 3:
			_look_out(ON_LEGS)
		elif i == 4 or i == 5:
			_look_out(HALF_A_SEA)
		else:
			_close_on({}, 1.2)
	await play("dv_arrive_sight", sight)


## Has Mr Tolliver said what's wrong here? Until then nothing sets the cousins on Pip. A game kept from before he did counts once the water has moved.
func explained() -> bool:
	return heard.has("dv_tolliver_gate") or ground.freed or (quest != null and quest.drained)


## Does Pip know enough to take a side? The quarrel, and both cousins in person. The race asks before it offers him their colours.
func knows_sides() -> bool:
	return ground.freed or explained() and _met("archduke") and _met("duchess")


## Any talk with a cousin counts: once the water moves, their first one is never offered again.
func _met(who: String) -> bool:
	return ["", "_caught", "_dry", "_full"].any(func(end: String) -> bool: return heard.has("dv_" + who + end))


## His last race was for nobody.
func raced_for_fun() -> bool:
	var race := KartMemory.recall()
	return race.races > 0 and race.side == ""


## Where Pip stands to hear Mr Tolliver out.
func _at_counter() -> Vector3:
	return _counter + _counter_way * 1.6


## Nothing between him and the counter, so he can walk straight up. Off the end of the causeway, never through its rail.
func _open_to_counter(from: Vector3) -> bool:
	var to := Vector3(_at_counter().x, from.y, _at_counter().z)
	# as wide as he is: a single line slips past the end of a rail that his shoulder would not
	var side := (to - from).cross(Vector3.UP).normalized() * (TownWalker.WIDE + 0.08)
	for off: Vector3 in [Vector3.ZERO, side, -side]:
		var q := PhysicsRayQueryParameters3D.create(from + off + Vector3.UP * 0.6, to + off + Vector3.UP * 0.6, 1 | TownWalker.EDGE | TownWalker.RAILS)
		if not town.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## He walks up to the counter, where you can see him do it.
func _walk_up() -> void:
	var pip := town.get("pip") as TownWalker
	var to := Vector2(_at_counter().x, _at_counter().z)
	walking_him = true
	var t := 0.0
	var mark := pip.position
	var still := 0.0
	while t < 10.0:
		var gap := to - Vector2(pip.position.x, pip.position.z)
		if gap.length() < 0.3:
			break
		if still > 0.6:   # caught on something: never leave him walking on the spot with the controls taken
			town.call("put_pip", to, pip.position.y)
			break
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var delta := get_physics_process_delta_time()
		t += delta
		town.call("step", gap.normalized() * clampf(gap.length(), 0.4, 1.0), delta)
		still += delta
		if pip.position.distance_to(mark) > 0.3:
			mark = pip.position
			still = 0.0
	walking_him = false
	town.call("step", Vector2.ZERO, get_physics_process_delta_time())


## Mr Tolliver, who isn't shouting: hello, and then what happened to the water.
func toll() -> void:
	var him := who("tolliver")
	him["faces"] = _pip
	if not quick:   # on foot up to the counter, and then the two of them from the side
		await _walk_up()
		if not is_inside_tree():
			return
		var side := _counter_way.cross(Vector3.UP)
		for s: float in [1.0, -1.0]:
			var eye := _counter + _counter_way * 3.4 + side * 2.6 * s + Vector3.UP * 1.7
			if _sees(_counter + Vector3.UP * 1.2, eye):
				quest.tad._cut(eye, _counter + Vector3.UP * 0.9 + _counter_way * 0.3)
				break
	_turn_pip(him["pos"])
	var two := view.duplicate()
	if not heard.has("dv_tolliver"):
		await play("dv_tolliver")
	var tell := func(i: int, _t: String) -> void:
		if i >= 3 and i <= 6:
			_look_out(THE_GATE)
		elif i == 8:
			_look_out(HALF_A_SEA)
		elif i == 9:
			_look_out(LYING_DOWN)
		else:
			view = two.duplicate()
	await play("dv_tolliver_gate", tell)
	him.erase("faces")
	_bribe_ready = _clock + 20.0


## The greeters, one for each cousin, and what they want with him. The cousins themselves come later.
func arrive() -> void:
	_arrived = true
	talking = true
	var his := who("tansley")
	var hers := who("pobble")
	for n in [his, hers]:
		n["faces"] = _pip
		_show_clip(n, "wave")
	var both := func() -> void:
		alone = false
		var road := -Vector3(DOWN_THE_ROAD.x, 0, DOWN_THE_ROAD.y)
		var mid := (his["pos"] as Vector3).lerp(hers["pos"], 0.5) + Vector3.UP * 0.9
		view = [mid + road * 5.6 + Vector3.UP * 0.7, mid]
	var hello := func(i: int, _t: String) -> void:
		match i:
			0, 1:
				both.call()
			3:
				_close_on(his)
			4:
				_close_on(hers)
			_:
				_close_on({}, 1.2)
				if i == 2 and not quick:
					(town.get("_anim") as AnimationPlayer).play(PipLoops.WAVE)
	await play("dv_arrive", hello)
	town.set("_gait", "")   # and back to standing
	if quest != null:
		await quest.tad.fly_past()
	var ask_him := func(i: int, text: String) -> void:
		var speaker: String = _speaker("dv_arrive_quarrel", i)
		if speaker == "Tansley":
			_close_on(his)
		elif speaker == "Pobble":
			_close_on(hers)
		elif text.begins_with("("):
			both.call()
		else:
			_close_on({}, 1.2)
		if text.begins_with("It only came out even"):   # and now at each other
			his["faces"] = hers["body"]
			hers["faces"] = his["body"]
			_show_clip(his, "argue")
		elif text == "NO!":
			his["faces"] = _pip
			hers["faces"] = _pip
	await play("dv_arrive_quarrel", ask_him)
	for n in [his, hers]:
		n.erase("faces")
		_show_clip(n, STAND)
	await play("dv_arrive_after", func(_i: int, _t: String) -> void: _close_on({}, 1.2))
	view = []
	talking = false


func _speaker(id: String, i: int) -> String:
	var all := DialogueBox.load_conversation(id, lines)
	return String(all[i].get("speaker", "")) if i < all.size() else ""


## The cousins haven't had it out in front of Pip yet, he knows what it's about, and both are where they usually stand.
func _would_row() -> bool:
	return explained() and not heard.has("dv_row_west") and not heard.has("dv_row_east") and not ground.freed \
			and (quest == null or quest.cousins_free())


## Shouting across the harbour, as they do. Pip comes up to one of them and sees it from that side; the camera stays there.
func row() -> void:
	var duke := who("archduke")
	var lady := who("duchess")
	duke["faces"] = lady["body"]
	lady["faces"] = duke["body"]
	var west := (duke["pos"] as Vector3).distance_to(_pip.global_position) < (lady["pos"] as Vector3).distance_to(_pip.global_position)
	var near_one := duke if west else lady
	_turn_pip(near_one["pos"])
	if west:
		_show_clip(duke, "argue")
	var id := "dv_row_west" if west else "dv_row_east"
	var beat := func(i: int, _t: String) -> void:
		if _speaker(id, i) in ["Pip", "Firefly"]:
			_close_on({}, 1.2)
		else:
			_close_on(near_one, 1.15)
	await play(id, beat)
	for n in [duke, lady]:
		n.erase("faces")
		_show_clip(n, n["clip"])


## The camera out over the town, with nobody in particular in it.
func _look_out(shot: Array[Vector3]) -> void:
	alone = false
	view = shot.duplicate()


## The camera in front of somebody ({}: Pip), `room` times as far as it needs; from behind for somebody leaving.
func _close_on(n: Dictionary, room := 1.0, behind := false, up := 0.42) -> void:
	alone = not n.is_empty()
	var at: Vector3 = n["pos"] if not n.is_empty() else _pip.global_position
	var tall := NpcReact._tall(n["body"]) * 1.35 if not n.is_empty() else 1.2
	var face: float = (n["body"] as Node3D).rotation.y if not n.is_empty() else _pip.rotation.y
	if n.has("faces"):
		face = atan2(_pip.global_position.x - at.x, _pip.global_position.z - at.z)
	if behind:
		face += PI
	var mid := at + Vector3.UP * tall * up
	for others: bool in [true, false]:
		for turn: float in [0.55, -0.55, 0.8, -0.8, 0.35, -0.35, 1.1, -1.1, 0.0]:
			var eye := mid + Vector3(sin(face + turn), 0.12, cos(face + turn)) * (1.6 + tall * 1.5) * room
			if _sees(mid + Vector3.UP * 0.3, eye, others):
				view = [eye, mid]
				return


## A servant from each side comes to the counter in turn, looks both ways and pays.
func bribe() -> void:
	var one := who("bribe_west")
	var two := who("bribe_east")
	var pay := _counter + _counter_way * 0.95
	var back_one: Vector3 = one["stops"][0]["at"]
	var back_two: Vector3 = two["stops"][0]["at"]
	var facing := atan2(-_counter_way.x, -_counter_way.z)
	for n in [one, two]:
		n["busy"] = true
		n["hurry"] = true
	var coin := func(k: int) -> void:
		_coins.append(_pole(0.07, 0.07, 0.03, Color("e6bd4a"), _counter + Vector3.UP * (0.85 + 0.03 * k) + _counter_way * 0.12 + _counter_way.cross(Vector3.UP) * (0.3 + 0.1 * k)))
	var beat := func(i: int, _t: String) -> void:
		match i:
			0:
				send(one, _line_to(one, pay), facing, "look_about")
				if not quick:
					get_tree().create_timer(2.6).timeout.connect(coin.bind(0))
			2:
				send(one, _line_to(one, back_one), one["stops"][0]["turn"], STAND, 1.6)
				send(two, _line_to(two, pay), facing, "look_about")
				if not quick:
					for k in 2:
						get_tree().create_timer(3.0 + 0.5 * k).timeout.connect(coin.bind(1 + k))
			4:
				send(two, _line_to(two, back_two), two["stops"][0]["turn"], STAND, 1.6)
			5:
				_turn_pip(_counter)
			7:
				_close_on(who("tolliver"), 1.1)
			8:
				alone = true
				var tin := _tin.global_position + Vector3.UP * 0.12
				view = [tin + _counter_way * 1.15 + Vector3.UP * 0.35, tin]
				quest.tad._cut(view[0], view[1])
				for c in _coins:
					c.queue_free()
				_coins.clear()
				if not quick:
					quest._play("res://assets/audio/pokes/ting.ogg", 1.3)
			9:
				_close_on({}, 1.2)
			10:
				_close_on(who("tolliver"), 1.1)
	if not quick:
		var side := _counter_way.cross(Vector3.UP)
		for s: float in [1.0, -1.0]:
			var eye := _counter + _counter_way * 3.6 + side * 3.4 * s + Vector3.UP * 2.0
			if _sees(_counter + Vector3.UP * 1.2, eye):
				view = [eye, _counter + Vector3.UP * 0.75 + _counter_way * 0.4]
				break
	await play("dv_tolliver_bribe", beat)
	for n in [one, two]:
		n.erase("busy")
		n.erase("hurry")


func _line_to(n: Dictionary, to: Vector3) -> PackedVector3Array:
	return PackedVector3Array([(n["body"] as Node3D).position, to])


func _takes_it_their_own_way(n: Dictionary) -> bool:
	if freeing:   # this one is for the gate: nobody stood by it gets a scene of their own instead
		return false
	if n["id"] == "posy":
		return not posy.out()
	if n["id"] == "nettle":
		return quest != null and not quest.has_drain and not ground.freed and absf((n["pos"] as Vector3).y - _pip.global_position.y) < SAME_FLOOR
	return n["id"] in ["archduke", "duchess"]



func _exit_tree() -> void:
	DialogueBox.swirled.clear()

## The murk is in the cousins from the start, and their eyes show it (the user, 2027-01-01), except while a fart has it out of them.
func murk_eyes(id: String) -> void:
	var n := who(id)   # empty while the town is still being peopled
	if not n.is_empty() and id in ["archduke", "duchess"]:
		(n["body"] as KitCreature).show_swirl(true)
		DialogueBox.swirled[id.capitalize()] = true


## A fart at a cousin knocks the murk out of them, and in it goes again.
func _farted_on(n: Dictionary) -> void:
	if talking or n.is_empty():
		return
	var id: String = n["id"]
	if id == "nettle":
		await quest.dry_the_washing(n)
		return
	if id == "posy":
		await posy.blow_out()
		return
	var other := "duchess" if id == "archduke" else "archduke"
	var first := not heard.has("dv_%s_fart" % id)
	var second := first and heard.has("dv_%s_fart" % other)
	talking = true
	n["faces"] = _pip
	_turn_pip(n["pos"])
	_close_on(n, 1.15)
	var act := func(_i: int, text: String) -> void:
		if text.contains("swirl tumbles out") or text.begins_with("(Out comes the swirl"):
			_swirl_out(n)
		elif text.contains("The swirl turns round") or text.begins_with("(Back in it goes"):
			if first:
				_close_on(n, 0.62, false, 0.5)
			_swirl_in(n)
		elif text.begins_with("What was THAT") or text.begins_with("That's BOTH"):
			alone = false
			frame_two(n["pos"], n)
	if second:
		heard["dv_fart_second"] = 1
		said.append("dv_fart_second")
	var swap := func(box: DialogueBox) -> void:
		if second:   # the last four lines are for the first time he sees it
			box._lines.resize(box._lines.size() - 4)
			box.add_lines(DialogueBox.load_conversation("dv_fart_second", LINES))
	await play("dv_%s_fart" % id if first else "dv_%s_fart_again" % id, act, swap)
	_swirl.visible = false
	_murk.drop()
	murk_eyes(id)
	alone = false
	n.erase("faces")
	view = []
	talking = false


func _make_swirl() -> void:
	_swirl = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.15
	_swirl.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 ink : source_color = vec4(0.5, 0.12, 0.78, 1.0);
void vertex() {   // it always looks at the camera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float edge = 0.86 + 0.09 * sin(a * 5.0 + TIME * 3.0);
	float arm = 0.5 + 0.5 * cos(a * 2.0 + r * 11.0 - TIME * 7.0);
	ALBEDO = mix(ink.rgb * 0.45, ink.rgb * 1.5 + 0.12, smoothstep(0.35, 0.65, arm));
	ALPHA = (1.0 - smoothstep(edge - 0.12, edge, r)) * mix(0.72, 1.0, arm);
}
"""
	m.set_shader_parameter("ink", PURPLE)
	_swirl.material_override = m
	_swirl.visible = false
	add_child(_swirl)
	add_child(_murk)   # made now, so that its shaders are ready before the first one
	_flash.light_color = PURPLE.lightened(0.2)
	_flash.omni_range = 3.5
	_flash.light_energy = 0.0
	_flash.visible = false
	add_child(_flash)
	_flare = DriftLight.glow(1.5, PURPLE)
	_flare.visible = false
	add_child(_flare)


func _head(n: Dictionary) -> Vector3:
	return (n["body"] as Node3D).position + Vector3.UP * NpcReact._tall(n["body"]) * 0.82


func _swirl_out(n: Dictionary) -> void:
	if quick:
		return
	(n["body"] as KitCreature).show_swirl(false)   # it has been knocked out of them, so for the moment their eyes are their own
	DialogueBox.swirled.erase(String(n["id"]).capitalize())
	swirled.emit(true)
	var beside := _head(n) + ((view[0] - view[1]).cross(Vector3.UP).normalized() * -0.85 if view.size() == 2 else Vector3.RIGHT)
	if FluidFartCloud.enabled:
		_murk.hang(_head(n), MURK_SIZE)
		_murk.scale = Vector3.ONE * 0.15
		var out := _murk.create_tween().set_parallel()
		out.tween_property(_murk, "position", beside, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		out.tween_property(_murk, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_swirl.position = _head(n)
		_swirl.scale = Vector3.ONE * 0.15
		_swirl.visible = true
		var t := _swirl.create_tween().set_parallel()
		t.tween_property(_swirl, "position", beside, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_swirl, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	n["clip"] = STAND
	(n["body"] as KitCreature).play_clip("hit")
	get_tree().create_timer(1.0).timeout.connect(func() -> void: (n["body"] as KitCreature).play_clip("talk"))


## Back in at the eyes, which flash purple.
func _swirl_in(n: Dictionary) -> void:
	if quick:
		return
	var body := n["body"] as KitCreature
	var t := _swirl.create_tween()
	t.tween_interval(0.25)
	if _murk.hanging():
		t.tween_callback(func() -> void: _murk.draw_in(_head(n), 0.7))
		t.tween_interval(0.7)
	else:
		t.tween_property(_swirl, "position", _head(n), 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_swirl, "scale", Vector3.ONE * 0.12, 0.7).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_swirl.visible = false
		body.show_swirl(true)
		DialogueBox.swirled[String(n["id"]).capitalize()] = true
		swirled.emit(false)
		_flash.position = _head(n) + (view[0] - view[1]).normalized() * 0.8 if view.size() == 2 else _head(n)
		_flash.visible = true
		_flare.position = _head(n) + ((view[0] - view[1]).normalized() * 0.5 if view.size() == 2 else Vector3.ZERO)
		_flare.scale = Vector3.ONE
		_flare.visible = true
		_flash.light_energy = 5.0
		body.play_clip("argue"))
	t.tween_property(_flash, "light_energy", 0.0, 1.5)
	t.parallel().tween_property(_flare, "scale", Vector3.ONE * 0.02, 0.6).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		_flash.visible = false
		_flare.visible = false)


# --- Checking it --------------------------------------------------------------------------------------------------------------------

## Talks that belong to the quest and its minigame (DivideQuest): just talking to people never plays them.
const LATER: Array[String] = ["dv_anatole_toast", "dv_friends", "dv_friends_again", "dv_friends_after", "dv_dilly_friends", "dv_dilly_susan", "dv_cuthbert_shouts", "dv_cuthbert_true_sign_again", "dv_sign_think", "dv_archduke_caught", "dv_duchess_caught", "dv_dilly_own_up", "dv_dilly_owned", "dv_nettle_fart", "dv_nettle_dry", "dv_nettle_wind", "dv_nettle_won",
		"dv_nettle_some", "dv_nettle_lost", "dv_nettle_pays", "dv_levers", "dv_start_again", "dv_mudges_reel", "dv_mudges_swap", "dv_mudges_again", "dv_winch_empty", "dv_winch_early", "dv_winch_two", "dv_handle_unknown", "dv_archduke_full", "dv_duchess_dry", "dv_duchess_full",
		"dv_winch_waiting", "dv_row_west", "dv_row_east", "dv_tansley_fun", "dv_pobble_fun", "dv_drain", "dv_hold_found", "dv_flood", "dv_gate_murk", "dv_gate_wobble", "dv_gate_wobble_again", "dv_tolliver_soup", "dv_bench", "dv_bench_again", "dv_gate_down", "dv_gate_cousins", "dv_morning_after", "dv_firefly_warm", "dv_splashers_out"]

## `ok`: (good, what). `reached`: every spot Pip can walk to, on a 1 m grid.
func check(ok: Callable, reached: Dictionary) -> void:
	hurry()
	quick = true
	var named := folk.filter(func(n: Dictionary) -> bool: return n.get("named", false))
	var out := PackedStringArray()
	for n: Dictionary in named:
		for s: Dictionary in n["stops"]:
			var at: Vector3 = s["at"]
			var near_enough := false
			for b: String in _blocks:
				for p in _blocks[b]["trail"].size() - 1:
					var q := Geometry3D.get_closest_point_to_segment(at, _blocks[b]["trail"][p], _blocks[b]["trail"][p + 1])
					near_enough = near_enough or (Vector2(q.x - at.x, q.z - at.z).length() < TALK - 0.6 + float(n.get("reach", 0.0)) and absf(q.y - at.y) < float(n.get("over", SAME_FLOOR)))
			for x in range(-2, 3):
				for z in range(-2, 3):
					var c := Vector3i(roundi(at.x) + x, roundi(at.z) + z, 0)
					near_enough = near_enough or (reached.has(c) and Vector2(c.x - at.x, c.y - at.z).length() < TALK - 0.3 and absf(ground.stand(Vector2(c.x, c.y), -INF) - at.y) < SAME_FLOOR)
			if not near_enough:
				out.append("%s at %s" % [n["id"], at.round()])
			if at.y < TownGround.LAND + 0.4 and (ground.house_at(Vector2(at.x, at.z)) >= 0 and not n.has("mudge") and not n["id"] in ["tolliver"] or ground.water_at(Vector2(at.x, at.z)) > 0.3 and at.y - ground.height(Vector2(at.x, at.z)) < 0.5):   # on the boards over it is dry
				out.append("%s stands in a wall or in water at %s" % [n["id"], at.round()])
	ok.call(out.is_empty(), "Pip can walk up to all %d with a name, at every stop. %s" % [named.size(), ", ".join(out)])
	# the talk camera, with Pip coming up from any side
	await get_tree().physics_frame
	var stood := _pip.position
	var tries := 0
	var blind := {}
	for n: Dictionary in named:
		for s: Dictionary in n["stops"]:
			var at: Vector3 = s["at"]
			if at.y > TownGround.LAND + 1.0 or n["id"] == "tolliver":
				continue   # upstairs and at the counter there is one way to stand
			for i in 8:
				var by := Vector2(at.x, at.z) + Vector2.from_angle(i * TAU / 8.0) * 1.6
				if ground.house_at(by) >= 0 or ground.water_at(by) > 0.2 or absf(ground.stand(by, -INF) - at.y) > 0.5:
					continue
				_pip.position = Vector3(by.x, ground.stand(by, -INF), by.y)
				tries += 1
				frame_two(at, n)
				if view.is_empty():
					blind[n["id"]] = int(blind.get(n["id"], 0)) + 1
	_pip.position = stood
	view = []
	ok.call(tries > 100 and blind.is_empty(), "the camera finds a clear view of every talk, from every side: %d tried. Blocked: %s" % [tries, blind])
	work.check(ok)
	# a morning of coming and going
	var cam: Camera3D = town.get("cam")
	var t0 := Time.get_ticks_usec()
	var been := {}
	for i in 60 * 30:
		tick(0.1, cam, Vector3(-50, 0, -50))
		for n: Dictionary in named:
			if float(n["pace"]) == 0.0 and (n["body"] as Node3D).position.distance_to(n["stops"][n["stop"]]["at"]) < 0.05:
				been[[n["id"], n["stop"]]] = true
			if (n["stops"] as Array).all(func(s: Dictionary) -> bool: return s["at"].y > TownGround.LAND + 1.0) and (n["body"] as Node3D).position.y < TownGround.LAND + 1.0:
				out.append(n["id"])
	print("INFO %d people cost %.2f ms a frame here" % [folk.size(), (Time.get_ticks_usec() - t0) / 1800000.0])
	var stops := 0
	for n: Dictionary in named:
		stops += (n["stops"] as Array).size()
	ok.call(out.is_empty(), "nobody who lives upstairs falls off. %s" % ", ".join(out.slice(0, 4)))
	ok.call(been.size() == stops, "in three minutes everybody gets to all their stops: %d of %d" % [been.size(), stops])
	var lost := PackedStringArray()
	for n in folk:
		var p: Vector3 = (n["body"] as Node3D).position
		var up := p.y > TownGround.LAND + 1.0 or _blocks.values().any(func(b: Dictionary) -> bool: return (b["node"] as Node3D).position.distance_to(p) < 12.0)
		if not up and (absf(p.y - ground.stand(Vector2(p.x, p.z), -INF)) > 0.35 or (ground.house_at(Vector2(p.x, p.z)) >= 0 and n.get("id", "") != "tolliver")):
			lost.append(str(p.round()))
	ok.call(lost.is_empty(), "and nobody is in a wall or off the ground. %s" % ", ".join(lost))
	# talk to everybody, in any order, with the tide and the gate going up and down meanwhile
	var rng := RandomNumberGenerator.new()
	var wrong := PackedStringArray()
	var speakers := named.filter(func(n: Dictionary) -> bool: return not n.has("splasher") or n["id"] == "splashers")   # the children all say the same: one of them will do
	for round_ in 6:
		rng.seed = 356 + round_
		heard.clear()
		said.clear()
		_turns.clear()
		turned = false
		flooded = false
		_bribe_ready = INF
		if _sign != null:
			_sign.free()
			_sign = null
		ground.freed = round_ == 5
		bridge_moved()
		for k in 400:
			if k == 200:
				ground.freed = not ground.freed
				bridge_moved()
			if k % 40 == 39:   # the Sopwells come and go
				for i in 700:
					tick(0.1, cam, Vector3(-50, 0, -50))
			if k % 60 == 59:
				ground.tide = ["low", "mid", "high"][rng.randi() % 3]
				tide_moved()
			var n: Dictionary = speakers[rng.randi() % speakers.size()]
			var count := said.size()
			await talk(n)
			if said.size() == count or talking:
				wrong.append("%s says nothing" % n["id"])
			if rng.randf() < 0.05:
				await _farted_on(who(["archduke", "duchess"][rng.randi() % 2]))
			for id in said.slice(count):
				if not has(id) or LATER.has(id) or (id.contains("_after") and not id.contains("quiet") and not ground.freed):
					wrong.append(id)
				_ever[id] = true
	ok.call(wrong.is_empty(), "2,400 talks in any order, and each time somebody has something fitting to say. %s" % ", ".join(wrong.slice(0, 8)))
	await ways.check(ok)
	for w in to_read:
		await read_out(words_near(w["at"]))
		_ever[said[-1]] = true
	var never := PackedStringArray()
	for id: String in ids_in(lines):
		if not _ever.has(id) and not LATER.has(id) and not id in ["dv_arrive_sight", "dv_arrive", "dv_arrive_quarrel", "dv_arrive_after", "dv_tolliver_not_today", "dv_sign_oldest", "dv_sign_smell"]:
			never.append(id)
	ok.call(never.is_empty(), "every line that can play here does. Never heard: %s" % ", ".join(never))
	# the short talks: every one comes round, behind the doors and in the street, on its own bank and at its own time
	var doors := (town.get("_houses") as PlankHouses).doors
	var street := folk.filter(func(n: Dictionary) -> bool: return not n.get("named", false))
	for set_: Array in [[door_talk(), DOORS, doors], [street_talk(), PASSING, street]]:
		heard.clear()
		for freed in [false, true]:
			ground.freed = freed
			for i in 8:
				for t: Dictionary in set_[2]:
					said.clear()
					if set_[1] == DOORS:
						await knock(t)
					else:
						await talk(t)
					var side := "east" if tags_at(t["at"] if set_[1] == DOORS else t["pos"])[0] == "west" else "west"
					if said.size() != 1 or said[0].contains("_%s_" % side) or said[0].contains("_before_" if freed else "_after_"):
						wrong.append("%s" % [said])
		var missed := ids_in(set_[1]).keys().filter(func(id: String) -> bool: return not heard.has(id))
		ok.call(missed.is_empty() and wrong.is_empty(), "all %d short talks in %s come round. Missed: %s. Wrong: %s" % [ids_in(set_[1]).size(), set_[1], missed, ", ".join(wrong.slice(0, 5))])
	# whoever has a job says so before anything else, and then has something else to say
	heard.clear()
	var busy := street.filter(talks_shop)
	for i in 6:
		for n: Dictionary in busy:
			n.erase("worked")
			n.erase("told")
			said.clear()
			for k in 3:
				await talk(n)
			if not said[0].begins_with("work_%s_" % n["job"]) or said[2].begins_with("work_"):
				wrong.append("%s: %s" % [n["job"], said])
	var unheard := ids_in(WORK).keys().filter(func(id: String) -> bool: return not heard.has(id))
	ok.call(busy.size() >= 8 and unheard.is_empty() and wrong.is_empty(), "%d with a job talk about it first. Never heard: %s. Wrong: %s" % [busy.size(), unheard, ", ".join(wrong.slice(0, 5))])
	ground.freed = false
	bridge_moved()
	# strangers
	var mine := {}
	for n in folk:
		if not n.get("named", false):
			n["saying"] = stranger_line(n)
			mine[n["saying"]] = true
			if n["saying"] == "":
				wrong.append("stranger")
	ok.call(mine.size() > 20 and not mine.has(""), "the strangers have %d different things to say" % mine.size())
	ok.call(doors.size() > 60, "%d front doors to knock on" % doors.size())
	quick = false


var _ever := {}
