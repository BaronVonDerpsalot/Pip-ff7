class_name NewModels
extends RefCounted
## The models made just before Christmas 2026 (THE-293), each with a switch back to what stood there before. Whoever draws a
## thing asks `path(id)`: the new model's file, or "" to draw the old thing. The switches are in the debug menu ("New
## models"), kept on this computer, and show the next time the place is built. To turn one down for good, put its id in
## `REJECTED`. How they were made: docs/recipes/new-models.md.

const DIR := "res://assets/new_models/"
const WHO := "res://assets/creatures/"
const GROUP := &"new_models"
const KEEP := "user://new_models.cfg"
## Turned down by the user: the old thing is drawn whatever the switch says.
const REJECTED: Array[String] = []

## Every new model: id -> what the debug menu calls it.
const ALL := {
	# the villagers and the platformer's enemies
	"squirrel_lady": "Villager: squirrel in a yellow dress", "squirrel_gent": "Villager: squirrel in a green coat",
	"otter": "Villager: otter in an apron", "hedgehog": "Villager: hedgehog with glasses",
	"mouse_child": "Villager: mouse child", "frog_granny": "Villager: old frog in a headscarf",
	"frog_slim": "Villager: thin frog in a hat",
	"foe_burr": "Platformer: cross burr", "foe_crab": "Platformer: moss crab", "foe_puff": "Platformer: puffball",
	# the story's own things
	"piano": "Night piano", "woman": "The woman in the light", "treaty_stone": "Treaty Stone", "nutkeep": "Nutkeep Tree",
	"listening_horn": "Listening Horn", "toad_gate": "Toad's Gate", "festival_stove": "Festival Kitchen stove",
	"glow_reed": "The band's reed", "foot_bath": "Foot bath", "clock_tower": "Clock tower", "festival_drum": "Festival drum",
	"registration_desk": "Registration desk", "stone_frog": "Stone frog",
	# what every square is dressed with
	"stall_a": "Stalls, red awning", "stall_b": "Stalls, green awning", "barrel": "Barrels", "crate": "Crates", "bench": "Benches",
	"rock_mossy": "Rocks", "well": "Well", "festival_arch": "Red arches", "lantern_rack": "Lantern racks",
	"dumpling_cart": "Dumpling carts", "ice_cream_counter": "Ice cream counters", "float_lantern": "Floating lanterns",
	"game_stall": "Festival game stall", "ring_toss": "Ring toss",
	# treats and the sudoku rock
	"ice_cream_cone": "Ice cream cone", "sundae": "Sundae", "sym_mushroom": "Sudoku: mushroom", "sym_frog": "Sudoku: frog",
	"sym_firefly": "Sudoku: firefly", "sym_pompom": "Sudoku: pom-pom", "sym_lily": "Sudoku: lily pad",
	"sym_cattail": "Sudoku: cattail", "sym_acorn": "Sudoku: acorn", "sym_snail": "Sudoku: snail",
	# the zorbing hill (THE-288)
	"zorb_sheep": "Zorbing: sheep", "zorb_sheep_loaf": "Zorbing: sitting sheep", "zorb_mushroom": "Zorbing: mushroom",
	"zorb_bale": "Zorbing: hay bales", "zorb_tree": "Zorbing: round tree", "zorb_tree_tall": "Zorbing: autumn tree",
	"zorb_flag": "Zorbing: pennants", "zorb_bean": "Zorbing: beans", "zorb_arch": "Zorbing: start and finish",
}

## The new villagers: id -> who they talk like (StreetTalk's folk) and how tall they stand, in metres.
const VILLAGERS := {
	"squirrel_lady": {"folk": "squirrel", "tall": 1.15}, "squirrel_gent": {"folk": "squirrel", "tall": 1.3},
	"otter": {"folk": "otter", "tall": 1.45}, "hedgehog": {"folk": "hedgehog", "tall": 1.15}, "mouse_child": {"folk": "child", "tall": 0.85},
	"frog_granny": {"folk": "frog", "tall": 1.15}, "frog_slim": {"folk": "frog", "tall": 1.4},
}
const SQUIRRELS: Array[String] = ["squirrel_lady", "squirrel_gent"]
const OTHERS: Array[String] = ["otter", "frog_granny", "hedgehog", "mouse_child", "frog_slim"]

## Plain shapes from the map board that have a model now: where the shape stands (district metres) -> what is drawn there.
## `parts` stand at `off` from it, in the shape's own turn, and are fitted to a width or a height. Other shapes within `near`
## of it belong to the same thing and aren't drawn. What Pip bumps into is still the board's shapes, and `solid` adds a round
## one where the model is wider at the foot.
const SHAPES: Array[Dictionary] = [
	{"id": "listening_horn", "at": Vector2(-71.08, 85.35), "near": 0.5, "parts": [{"tall": 4.7}]},
	{"id": "toad_gate", "at": Vector2(233.2, 282.5), "near": 0.5, "parts": [{"wide": 4.8}]},
	{"id": "treaty_stone", "at": Vector2(93.82, -185.93), "near": 0.5, "parts": [{"tall": 4.4}]},
	{"id": "nutkeep", "at": Vector2(-22.15, -278.97), "near": 0.5, "solid": 2.2, "parts": [{"tall": 9.0}]},
	{"id": "festival_stove", "at": Vector2(-55.36, -223.8), "near": 0.5, "parts": [{"tall": 4.4}]},
	{"id": "ring_toss", "at": Vector2(229.18, -105.43), "near": 0.5,
			"parts": [{"model": "game_stall", "wide": 2.9, "off": Vector3(-1.0, 0, 0)}, {"tall": 2.0, "off": Vector3(1.45, 0, 0.1)}]},
	{"id": "stall_b", "at": Vector2(205.05, 184.82), "near": 0.5, "parts": [{"wide": 4.6}]},
	{"id": "glow_reed", "at": Vector2(393.4, -19.19), "near": 1.5, "parts": [{"tall": 2.6, "emit": 0.25}]},
]

## New things that stand where nothing stood: square -> [model, which way from the middle (degrees), how far out (share of the
## square), its size, how much room it needs]. The nearest free spot to that is found when the square is built.
const EXTRAS := {
	"A": [["clock_tower", 200.0, 0.62, {"tall": 6.0}, 1.4], ["ice_cream_counter", 330.0, 0.6, {"tall": 2.1}, 1.1]],
	"B": [["lantern_rack", 40.0, 0.6, {"tall": 2.9}, 1.1], ["lantern_rack", 220.0, 0.6, {"tall": 2.9}, 1.1]],
	"C": [["dumpling_cart", 30.0, 0.5, {"tall": 2.3}, 1.2], ["dumpling_cart", 240.0, 0.5, {"tall": 2.3}, 1.2],
			["well", 130.0, 0.5, {"tall": 2.9}, 1.3]],
	"OC.e1": [["nest", 160.0, 0.55, {}, 0.8]],
	"OC.c": [["stone_frog", 300.0, 0.6, {"tall": 2.4}, 1.5]],
	"RR.c": [["well", 30.0, 0.5, {"tall": 2.9}, 1.3]],
	"BG.c": [["festival_drum", 100.0, 0.6, {"tall": 2.1}, 1.3], ["ice_cream_counter", 0.0, 0.62, {"tall": 2.1}, 1.1],
			["well", 210.0, 0.55, {"tall": 2.9}, 1.3]],
	"BG.c1": [["game_stall", 60.0, 0.6, {"wide": 2.9}, 1.7]],
	"BG.f2": [["float_lantern", 60.0, 0.6, {"tall": 0.55}, 0.6], ["float_lantern", 90.0, 0.6, {"tall": 0.55}, 0.6],
			["float_lantern", 120.0, 0.6, {"tall": 0.55}, 0.6]],
	"CH.c": [["registration_desk", 70.0, 0.5, {"wide": 1.8}, 1.2], ["well", 250.0, 0.5, {"tall": 2.9}, 1.3],
			["statue", 160.0, 0.45, {}, 1.1]],
}
## Where the foot bath takes the pond's place.
const FOOT_BATH := Vector2(36.78, 404.97)

static var _off := {}
static var _read := false


static func on(id: String) -> bool:
	_load()
	return ALL.has(id) and not _off.has(id) and not REJECTED.has(id)


static func set_on(id: String, yes: bool) -> void:
	_load()
	if yes:
		_off.erase(id)
	else:
		_off[id] = true
	_save()


static func set_all(yes: bool) -> void:
	_load()
	_off.clear()
	if not yes:
		for id: String in ALL:
			_off[id] = true
	_save()


static func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("new_models", "off", _off.keys())
	file.save(KEEP)


static func path(id: String) -> String:
	if not on(id):
		return ""
	var file := (WHO + "%s/%s_live.glb" % [id, id]) if VILLAGERS.has(id) or id.begins_with("foe_") else DIR + id + ".glb"
	return file if ResourceLoader.exists(file) else ""


## The files of everything that is switched on and stands in the town, for loading ahead.
static func paths(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in ids:
		var file := path(id)
		if file != "":
			out.append(file)
	return out


## Everything that can stand in the town and is switched on: the files, for loading ahead.
static func town_paths() -> Array[String]:
	var ids: Array = SQUIRRELS + OTHERS + ["stall_a", "stall_b", "barrel", "crate", "bench", "rock_mossy", "festival_arch", "foot_bath", "game_stall",
			"zorb_mushroom", "zorb_bale", "zorb_sheep_loaf"]   # the last three are Pokes'
	for s in SHAPES:
		ids.append(s["id"])
	for some: Array in EXTRAS.values():
		for e: Array in some:
			ids.append(e[0])
	var once := {}
	for id: String in ids:
		once[id] = true
	return paths(once.keys())


## The new villager for a passer-by, or "" for one of the old ones: every squirrel, and every other frog. `pick` is any
## number that stays the same for that passer-by.
static func villager(squirrel: bool, pick: int) -> String:
	if not squirrel and pick % 2 == 0:
		return ""
	var from := SQUIRRELS if squirrel else OTHERS
	var some: Array[String] = []
	for id in from:
		if path(id) != "":
			some.append(id)
	return "" if some.is_empty() else some[(pick / 2) % some.size()]


## What stands in place of the board shape at `p` (an entry of SHAPES), or {}.
static func shape_at(p: Vector2) -> Dictionary:
	for s in SHAPES:
		if p.distance_to(s["at"]) <= float(s["near"]) and path(s["id"]) != "":
			return s
	return {}


static func _load() -> void:
	if _read:
		return
	_read = true
	var file := ConfigFile.new()
	if file.load(KEEP) == OK:
		for id: String in file.get_value("new_models", "off", []):
			_off[id] = true
