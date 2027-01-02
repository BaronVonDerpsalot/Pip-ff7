class_name StrandFolk
extends TownFolk
## Who is on Spawnbury's Strand (docs/plans/strand-story.md): where each one stands and what they say when. What Pip has dug up, and the scenes that come of it, are
## StrandQuest's. Bix is no creature of the kit's (he's a crab in a teapot), so he is made here by hand.

const LINES := "res://lines/strand.txt"
const STREET := "res://lines/strand_street.txt"
const DOORS := "res://lines/strand_doors.txt"
const PASSING := "res://lines/strand_passing.txt"
const AFLOAT := "strand_afloat"          ## the flag for "the barge has gone"
const STRANGERS := 20
const WORKERS := 6
const PENNICK := {"creature": "snail_bright", "height": 1.05, "outfit": "cap"}
const LARKIN := {"creature": "goat_bright", "height": 1.3, "outfit": "captain"}
const TWILL := {"creature": "mouse_child", "height": 0.78, "bright": 1.35, "outfit": "cap"}
const TUFFET := {"creature": "rabbit_bright", "height": 1.12, "outfit": "straw"}
const MOSSOP := {"creature": "toad_gent_bright", "height": 1.0, "hue": 0.94, "outfit": "straw"}
const BURRIDGE := {"creature": "badger_bright", "height": 1.05}
## Where Bix has got to: what he lives in, where that stands and which way he looks.
const BIX_AT := {"teapot": Vector2(184.5, 104.5), "bucket": Vector2(133.0, 121.0), "lamp": Vector2(80.0, 104.0)}
const BIX_FACES := {"teapot": Vector2(184, 112), "bucket": Vector2(131, 130), "lamp": Vector2(84, 100)}
const DECKED := Vector3(1.0, StrandBarge.DECK, 4.6)   ## Mr Larkin, aboard, in the barge's own metres
const BURIED := 0.34                     ## how much of Grandad Mossop is under the sand

var quest: StrandQuest                   ## set by the town
var settled := false
var hat_stall: GearStall
var bix := Node3D.new()
var bix_home := ""
var _crab: Node3D
var _homes := {}
var _t := 0.0


func _init(for_town: Node3D) -> void:
	super(for_town)
	lines = LINES
	_sets = StreetTalk.read(STREET)


func _ready() -> void:
	super()
	if bool(town.get("gently")):
		await fetch([DivideFolk.DUCHESS, PENNICK, LARKIN, TWILL, TUFFET, MOSSOP, StrandHelping.BUNTING, StrandHelping.WADLEY, StrandHelping.DOT])
	for part: Callable in [_front, _afloat, _under, _in_trouble, _hermit]:
		await part.call()
		await town.call("_breath")
	work = TownWork.new(self)
	add_child(work)
	work.look_about()
	await town.call("_breath")
	await town.call("_apart", work.look_further)
	var at_work: int = await town.call("_apart", work.hire.bind(WORKERS))
	await town.call("_apart", add.bind(STRANGERS - at_work))
	if bool(town.get("gently")):
		while waiting():
			(_due.pop_front() as Callable).call()
			await town.call("_breath")
	_models.clear()
	settled = true


# --- Who stands where --------------------------------------------------------------------------------------------------------------------

## A step out from the door of a house of its own on the map, and what is straight ahead of it.
func _at_door(building: Vector2, out := 2.3, along := 1.3) -> Array[Vector2]:
	var best := {}
	for d: Dictionary in (town.get("_houses") as PlankHouses).doors:
		var at := Vector2(d["at"].x, d["at"].z)
		if (d["at"] as Vector3).y < TownGround.LAND + 1.0 and (best.is_empty() or at.distance_to(building) < Vector2(best["at"].x, best["at"].z).distance_to(building)):
			best = d
	if best.is_empty():
		return [building, building + Vector2.DOWN]
	var door := Vector2(best["at"].x, best["at"].z)
	var way: Vector2 = best["out"]
	var p := door + way * out + way.orthogonal() * along
	return [p, p + way * 5.0]


func _front() -> void:
	var hers := _at_door(ground.pin("house"))
	person("duchess", DivideFolk.DUCHESS, [_stop(hers[0], Vector2(168, 130), "talk_hip", 40.0), _stop(hers[0] + Vector2(-6, 5), Vector2(168, 130), STAND, 30.0)])
	await town.call("_breath")
	var notices := ground.pin("notices")
	person("pennick", PENNICK, [_stop(notices + Vector2(1.6, 2.2), notices + Vector2(0, 0.4), STAND)])
	_board("NEXT TIDE:\n(it was)", _on(notices), 0.1, 1.9)
	await town.call("_breath")
	person("twill", TWILL, [_stop(Vector2(146, 108.5), Vector2(146, 120), STAND, 12.0), _stop(Vector2(112, 101), Vector2(112, 90), STAND, 10.0), _stop(Vector2(187, 100.8), Vector2(190, 90), STAND, 12.0)])
	await town.call("_breath")
	var shop := _at_door(ground.pin("hats"))
	person("tuffet", TUFFET, [_stop(shop[0], shop[1], "talk")])
	_hats(shop[0], shop[1])


## Miss Tuffet's wares, on poles (THE-449): a shop like The Divide's stalls (GearStall), on a stand of her own. She is where its keeper would be.
func _hats(her: Vector2, ahead: Vector2) -> void:
	var at := her - (ahead - her).normalized().orthogonal() * GearStall.BESIDE.x   # the stand is to her side, facing as she does
	hat_stall = GearStall.new("tuffet", self, at, at + (ahead - her))
	var stand := hat_stall
	_box(Vector3(1.5, 0.08, 0.5), WOOD, Vector3(0, 0.5, 0), Vector3.ZERO, stand)
	for x: float in [-0.65, 0.65]:
		_box(Vector3(0.08, 0.5, 0.4), WOOD, Vector3(x, 0.25, 0), Vector3.ZERO, stand)
	for x: float in [-0.5, 0.0, 0.5]:
		_pole(0.025, 0.025, 0.5, WOOD, Vector3(x, 0.78, 0), Vector3.ZERO, stand)
	add_child(stand)


func _afloat() -> void:
	var n := person("larkin", LARKIN, [{"at": _on_deck(DECKED), "turn": 0.0, "clip": STAND, "secs": 1.0}])
	n["over"] = 1.0
	aboard_moves()


func barge() -> StrandBarge:
	return town.get("barge") as StrandBarge


func _on_deck(p: Vector3) -> Vector3:
	return barge().transform * p


## Mr Larkin goes where the barge goes.
func aboard_moves() -> void:
	var n := who("larkin")
	if n.is_empty():
		return
	var body: Node3D = n["body"]
	body.position = _on_deck(DECKED)
	n["pos"] = body.position
	n["turn"] = barge().rotation.y - PI * 0.5
	(n["stops"] as Array)[0]["at"] = body.position
	n["path"] = PackedVector3Array([body.position])


func _under() -> void:
	var at := ground.pin("d1")
	var n := person("mossop", MOSSOP, [{"at": Vector3(at.x, ground.height(at) - BURIED, at.y), "turn": 2.4, "clip": STAND, "secs": 1.0}])
	n["gone"] = true
	n["small"] = true     # a head to step round, not a man
	n["reach"] = 0.4


## The three who need help (StrandHelping, which puts each of them where they really are).
func _in_trouble() -> void:
	person("bunting", StrandHelping.BUNTING, [_stop(StrandHelping.CHAIR, StrandHelping.CHAIR + Vector2(0, 5), "sit_floor")])
	await town.call("_breath")
	var goose := person("wadley", StrandHelping.WADLEY, [_stop(StrandHelping.DRY, StrandHelping.DRY + Vector2(0, 5))])
	goose["reach"] = 3.0
	goose["over"] = 2.5
	await town.call("_breath")
	person("dot", StrandHelping.DOT, [_stop(StrandHelping.X, StrandHelping.X + Vector2(-3, 5))])


## Found, so that he is there at any tide that leaves him his hat.
func show_mossop(on: bool) -> void:
	var n := who("mossop")
	if n.is_empty():
		return
	if on and ground.level < float((n["pos"] as Vector3).y) + BURIED + 0.3:
		n.erase("gone")
	else:
		n["gone"] = true


func show_duchess(on: bool) -> void:
	var n := who("duchess")
	if on:
		n.erase("gone")
	else:
		n["gone"] = true


# --- Bix --------------------------------------------------------------------------------------------------------------------------------

func _hermit() -> void:
	add_child(bix)
	_crab = BeachThings.make("bix", 0.42, 0.012, 50.0)
	bix.add_child(_crab)
	_homes["teapot"] = BeachThings.make("teapot", 0.72, 0.014, 50.0)
	_homes["bucket"] = _bucket()
	_homes["lamp"] = _jar_lamp()
	for id: String in _homes:
		bix.add_child(_homes[id])
	settle_bix()


func _bucket() -> Node3D:
	var b := Node3D.new()
	_pole(0.24, 0.33, 0.5, Color("c8553d"), Vector3(0, 0.27, 0), Vector3.ZERO, b)
	_pole(0.35, 0.35, 0.05, Color("f0e2c0"), Vector3(0, 0.5, 0), Vector3.ZERO, b)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.30
	hoop.outer_radius = 0.33
	hoop.rings = 16
	hoop.ring_segments = 6
	_thing(hoop, Color("f0e2c0"), Vector3(0, 0.56, 0.1), Vector3(1.0, 0, 0), b)
	return b


func _jar_lamp() -> Node3D:
	var j := Node3D.new()
	var glass := _pole(0.24, 0.24, 0.5, Color("ffcf7a"), Vector3(0, 0.29, 0), Vector3.ZERO, j)
	glass.material_override = BeachThings.glow(Color("ffd98a"))
	_pole(0.27, 0.27, 0.07, Color("6b4a35"), Vector3(0, 0.05, 0), Vector3.ZERO, j)
	_pole(0.27, 0.16, 0.14, Color("6b4a35"), Vector3(0, 0.6, 0), Vector3.ZERO, j)
	return j


## Which one he is in now: a new one each time things have moved on, once he isn't being looked at.
func bix_wants() -> String:
	return "lamp" if quest != null and quest.done else "bucket" if quest != null and quest.pieces() > 0 else "teapot"


func settle_bix() -> void:
	bix_home = bix_wants()
	for id: String in _homes:
		(_homes[id] as Node3D).visible = id == bix_home
	var at: Vector2 = BIX_AT[bix_home]
	bix.position = _on(at)
	bix.rotation.y = _towards(at, BIX_FACES[bix_home])
	_crab.position = {"teapot": Vector3(0, 0.0, 0.34), "bucket": Vector3(0, 0.0, 0.34), "lamp": Vector3(0, 0.0, 0.32)}[bix_home]


func near_bix(pip: Vector3) -> bool:
	return not away and bix_home != "" and pip.distance_to(bix.position) < 2.3


func talk_to_bix() -> void:
	if talking:
		return
	talking = true
	hush()
	_turn_pip(bix.position)
	if not quick:
		look_between(_pip.global_position, bix.position, 0.9)
	var id: String = {"teapot": "st_bix", "bucket": "st_bix_bucket", "lamp": "st_bix_lamp"}[bix_home]
	await play(id if not heard.has(id) else id + "_again")
	view = []
	talking = false


# --- What they say ------------------------------------------------------------------------------------------------------------------------

func _talk(n: Dictionary) -> void:
	var id: String = n["id"]
	if await quest.helping.talk(id):
		return
	match id:
		"duchess":
			if quest.done and heard.has("st_duchess_after") and not heard.has("st_duchess_letters"):
				await play("st_duchess_letters")
				return
			if not quest.done and quest.pieces() == 3 and not quest.signed:
				if not heard.has("st_duchess"):
					await play("st_duchess")
				await play("st_duchess_name")
				quest.signed = true
				quest.keep()
				return
		"pennick":
			if not heard.has("st_pennick"):
				await play("st_pennick")
				if not heard.has("st_duchess"):
					return
			if not quest.done and quest.pieces() < 3 and heard.has("st_duchess") and not heard.has("st_pennick_form"):
				await play("st_pennick_form")
				return
		"larkin":
			if not heard.has("st_larkin"):
				await play("st_larkin")
				if not quest.signed or quest.done:
					return
			if quest.signed and not quest.done and not heard.has("st_larkin_anchor"):
				await play("st_larkin_anchor")
				return
		"tuffet":
			if await ask(_next("st_tuffet"), "Look at the hats", "Not now"):
				await hat_stall.browse()
			return
		"mossop":
			await play(_next("st_mossop"))
			return
	await play(_next("st_" + id))


## The everyday order, with whatever has taken the place of the first talk now.
func _next(as_who: String) -> String:
	if quest.done:
		return next_talk(as_who, as_who + "_after")
	if as_who == "st_duchess" and quest.signed:
		return next_talk(as_who, "st_duchess_named")
	if as_who == "st_pennick":
		if quest.signed:
			return next_talk(as_who, "st_pennick_signed")
		if not heard.has("st_pennick_form"):
			return next_talk(as_who, "st_pennick_1")
	if as_who == "st_mossop":
		return next_talk(as_who, "st_mossop_again")
	return next_talk(as_who)


## Small talk about the barge as it was, or a beach with it on.
func stale(id: String) -> bool:
	if id == "st_bunting_ok_1":   # the towel goes on when nobody is looking
		return not quest.helping._cloth.visible
	return quest != null and quest.done and id in ["st_larkin_1", "st_larkin_2"]


func street_talk() -> String:
	return "st_passing_"


func door_talk() -> String:
	return "st_door_"


func tags_at(_at: Vector3) -> Array[String]:
	return ["after" if quest != null and quest.done else "before"]


func file_of(id: String) -> String:
	return DOORS if id.begins_with("st_door_") else PASSING if id.begins_with("st_passing_") else super(id)


## The barge has gone, or come back with an older game: the town talks about something else.
func barge_moved() -> void:
	GameState.set_flag(AFLOAT, quest.done)
	for n in folk:
		n.erase("saying")
	aboard_moves()


func tick(delta: float, cam: Camera3D, pip: Vector3) -> void:
	_t += delta
	if quest != null and quest.done:
		aboard_moves()
	super(delta, cam, pip)
	if bix_home == "":
		return
	if bix_wants() != bix_home and not talking and bix.position.distance_to(pip) > 30.0 and Vector3(BIX_AT[bix_wants()].x, pip.y, BIX_AT[bix_wants()].y).distance_to(pip) > 24.0:
		settle_bix()
	# he can't keep still: up on his legs and down again, and a little to each side
	_crab.position.y = 0.03 * absf(sin(_t * 3.1))
	_crab.rotation.z = 0.07 * sin(_t * 2.3)
	(_homes[bix_home] as Node3D).rotation.z = 0.035 * sin(_t * 2.3 + 0.5)
