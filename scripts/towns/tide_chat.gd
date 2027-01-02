class_name TideChat
extends Node3D
## Pip and Firefly's chats as they walk about Tidesend (THE-490, docs/recipes/npc-routines.md, "Chat on the road"). tidesend.gd keeps one of these, and
## it goes with him from district to district. When they talk and which chat comes up is RoadChat's; this tells it where he is, what is beside him
## and when he is free. Words: lines/tide_chat/.

const HOUSE_MORE := 3.0      ## metres past its wall at which a house or a thing is beside him,
const HOUSE_MOST := 15.0     ## and never more than this from its middle
const GROWN := 6.0           ## the same for what grows out in the wild
const FARTED_S := 14.0       ## how long a fart is news
const STILL_S := 4.0         ## standing about this long is `still`
const HIGH := 3.0            ## metres over the street that are `high`
const WADES := 0.08          ## metres of water over his toes
const OWN_COUNTRY := 0.35    ## how much of the land round a district is still its own
const HEATH := 0.5
## The kinds wild_growth.gd grows that have another name in the districts' kits, or come in several colours.
const GROWS := {"gold daisies": "daisies", "pink lupins": "lupins", "blue lupins": "lupins", "flames": "poppies", "red tulips": "tulips",
	"gold tulips": "tulips", "violet tulips": "tulips", "white thrift": "thrift", "pale heather": "heather", "pink pampas": "pampas", "tall bellflower": "bellflower",
	"red roses": "roses", "clipped cone": "clipped", "small seapine": "seapine", "squat stone": "stone", "blue cap": "great cap", "gold cap": "great cap",
	"sea pinwheel": "pinwheel", "oak": "moss oak", "oak 2": "moss oak", "swamp cypress": "cypress", "dark": "cypress", "dark snag": "snag", "giant cypress": "giant",
	"blossom": "blossom tree", "log": "fallen log", "cog": "big cog", "coral": "coral tree", "column": "column up", "broken column": "column stub", "fallen column": "column down"}

var chat := RoadChat.new()
var farts_let := 0           ## read by RoadChat, as `_ran` and `_pip` are
var _pip: Node3D
var _ran := 0.0
var _place: Node3D           ## tidesend.gd
var _stood := 0.0
var _was_at := Vector3.ZERO
var _was_in: Node3D
var _letting := false
var _fart_at := -INF
var _clock := 0.0


func _init(place: Node3D) -> void:
	name = "TideChat"
	_place = place


func _ready() -> void:
	add_child(chat)


## The district he is in, once he is in it; null while it is being built.
func _town() -> Node3D:
	var town: Node3D = _place.get("here")
	return town if town != null and bool(town.get("built")) and town.get("pip") != null else null


## He only moves on these. Counted by the picture's frames he seemed to stop between two steps, so on a quick screen he was never `running`.
func _physics_process(delta: float) -> void:
	var town := _town()
	if town != null:
		_pip = town.get("pip")
		_note(town, delta)


func _process(delta: float) -> void:
	var town := _town()
	if town == null:
		return
	var her := firefly_of(town)
	if her == null:
		return
	_pip = town.get("pip")
	if chat._host == null:
		chat.setup(self, her)
	chat._her = her
	chat.tick(delta, free_to_chat(town, her), someone_speaks(town), place_name(town))


## What he has been doing since the last frame. A new district has its own middle, so a step into it is no step.
func _note(town: Node3D, delta: float) -> void:
	_clock += delta
	var moved := _pip.position.distance_to(_was_at) if town == _was_in else 0.0
	_was_at = _pip.position
	_was_in = town
	_stood = _stood + delta if moved < 0.02 else 0.0
	_ran = _ran + delta if moved > float(town.get("WALK")) * 1.3 * delta else 0.0
	var folk := folk_of(town)
	var letting := folk != null and folk._farting
	if letting and not _letting:
		farts_let += 1
		_fart_at = _clock
	_letting = letting


static func folk_of(town: Node3D) -> TownFolk:
	return town.get("folk") as TownFolk


static func firefly_of(town: Node3D) -> Firefly3D:
	var folk := folk_of(town)
	return folk.firefly if folk != null else town.get("firefly") as Firefly3D


## He is walking about with her beside him, and nothing else has his attention. Not in the Swamp Wood, which has its own words and needs its quiet.
func free_to_chat(town: Node3D, her: Firefly3D) -> bool:
	var folk := folk_of(town)
	return bool(town.call("at_ease")) and her.visible and not Combat.on_top and float(town.get("still_for")) <= 0.0 \
			and not (town.has_method("_in_wood") and bool(town.call("_in_wood"))) \
			and (folk == null or (not folk.talking and not folk._farting and not folk.away and not folk.cinematic and folk.film.is_empty()))


## Somebody he is passing is calling out to him.
func someone_speaks(town: Node3D) -> bool:
	var folk := folk_of(town)
	return folk != null and folk._line.visible


func talking() -> bool:
	return chat.talking()


## Where he is, from the smallest to the largest: "The Causeway|reach|tidesend". Out in the wild: "wild|tidesend".
func place_name(town: Node3D) -> String:
	var ground: TownGround = town.get("ground")
	var at := Vector2(_pip.position.x, _pip.position.z)
	var out: Array[String] = []
	var id: String = _place.get("here_id")
	if id != "wild":
		var s := ground.space_at(at)
		if s >= 0:
			out.append(ground.spaces[s]["name"])
		for w in ground.ways:
			if String(w["name"]) != "" and not out.has(w["name"]) and absf(ground.deck(w, at) - _pip.position.y) < 1.2:
				out.append(w["name"])
	out.append(id)
	out.append(RoadChat.TIDESEND)
	return "|".join(out)


func light_now() -> String:
	var dusk := TownDusk.found(_place.get("here"))
	var look := dusk.look if dusk != null else "day"
	return "day" if look == "morning" else look   # no chat is only for the morning


func wading() -> bool:
	var ground: TownGround = (_place.get("here") as Node3D).get("ground")
	return ground.water_at(Vector2(_pip.position.x, _pip.position.z)) > 0.0 and _pip.position.y < ground.level - WADES


## Everything a chat's `near:` can ask for that is true just now.
func things_near() -> Array[String]:
	var town: Node3D = _place.get("here")
	var ground: TownGround = town.get("ground")
	var at := Vector2(_pip.position.x, _pip.position.z)
	var out: Array[String] = ["tide_" + ground.tide]
	var houses: PlankHouses = town.get("_houses")
	if houses != null:
		for n in houses.get_children():
			if n is Node3D and n.has_meta("model"):
				var kind := kind_of(String(n.get_meta("model")))
				if not out.has(kind) and at.distance_to(Vector2(n.position.x, n.position.z)) < reach_of(houses, n):
					out.append(kind)
	if town.get("growth") != null:
		_growing(town, at, out)
	var street := maxf(TownGround.LAND, ground.height(at))
	if _pip.position.y > street + HIGH or (town.get("country") != null and street > 24.0):
		out.append("high")
	if _stood > STILL_S:
		out.append("still")
	if _clock - _fart_at < FARTED_S:
		out.append(RoadChat.FARTED)
	return out


## "townhouse_4" is a townhouse.
static func kind_of(model: String) -> String:
	var last := model.get_slice("_", model.get_slice_count("_") - 1)
	return model.trim_suffix("_" + last) if last.is_valid_int() else model


## And what the wild calls a "small seapine" is a seapine.
static func grown(kind: String) -> String:
	return String(GROWS.get(kind, kind)).replace(" ", "_")


static func reach_of(houses: PlankHouses, n: Node3D) -> float:
	var box: Array = houses._models[n.get_meta("model")]["box"]
	var half := maxf(maxf(absf(float(box[0])), absf(float(box[2]))), maxf(absf(float(box[1])), absf(float(box[3]))))
	return minf(half * n.scale.x + HOUSE_MORE, HOUSE_MOST)


## Out in the wild: what grows there, and whose country it is.
func _growing(town: Node3D, at: Vector2, out: Array[String]) -> void:
	var growth: WildGrowth = town.get("growth")
	for kind in growth.near(at, GROWN):
		var word := grown(kind)
		if not out.has(word):
			out.append(word)
	var country: WildCountry = town.get("country")
	var share := country.shares(at)
	for i in share.size():
		if share[i] > OWN_COUNTRY:
			out.append("by_" + country.ids[i])
			return
	var y := (town.get("ground") as TownGround).height(at)
	out.append("flats" if y < TownGround.LEVELS["high"] + 0.25 else "moor" if country.heath(y) > HEATH else "meadow")
