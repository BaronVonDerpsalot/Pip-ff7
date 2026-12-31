class_name RoadDressing
extends TownDressing
## What stands beside a road between two Tidesend districts (docs/recipes/road-dressing.md). A road has no houses to dress, so it is cut into
## stretches, each with a mood of its own (MOODS), and a few things there is only one of. The clearings, where the fights are, stay bare.
##   RoadDressing.new(ground, kit, {"clear": [{at, radius}], "stretches": [{way, from, to, mood}], "things": [[model, way, along, side, out, turn, words]]})

const KIT := "res://assets/houses/road/"   ## tools/plank_kit/road.py
const ROOM := 3.5                    ## metres round a clearing with nothing solid in them: the fight's camera stands there
## `kinds`: which trees line it, one picked at a time, so a name said twice comes up twice as often.
## `trees`: metres from one to the next along each side; `out`: from the way's edge to the trunk; `big`: their size; `ferns`, `caps` (toadstools): how
## many to a metre of way, and `blooms` (wild flowers); `tall caps`: how many times their size the
## biggest toadstools are; `litter`: what lies about, and `every`: metres between two of them; `fence`: a rope on posts along one side;
## `lamps`: metres between two of them.
const MOODS := {
	"kept": {"kinds": ["blossom_tree", "blossom_tree", "birch", "rowan", "moss_oak"], "trees": 17.0, "out": 3.4, "big": 1.0, "ferns": 0.4, "caps": 0.0, "blooms": 1.2, "litter": ["flower_boat", "bench", "barrels", "flower_boat"], "every": 17.0, "fence": 1.0, "lamps": 15.0},
	"oaks": {"kinds": ["moss_oak", "moss_oak_2", "moss_oak", "birch"], "trees": 7.5, "out": 1.9, "big": 1.28, "ferns": 3.4, "caps": 0.25, "litter": ["fallen_log", "boulder"], "every": 13.0},
	"toll": {"kinds": ["willow", "willow", "cypress", "cypress_2", "birch", "snag"], "trees": 12.0, "out": 3.4, "big": 1.05, "ferns": 1.8, "caps": 0.05, "litter": ["boulder", "crates"], "every": 15.0},
	"shore": {"kinds": ["willow", "snag", "rowan"], "trees": 24.0, "out": 5.0, "big": 0.9, "ferns": 0.1, "caps": 0.0, "blooms": 0.5, "litter": ["driftwood", "net_rack", "driftwood", "crab_pot"], "every": 7.0, "fence": -1.0, "lamps": 15.0},
	"deep": {"kinds": ["moss_oak", "moss_oak_2", "cypress", "cypress_3", "stool_tree", "stool_tree", "snag"], "trees": 6.5, "out": 1.8, "big": 1.32, "ferns": 4.0, "caps": 0.8, "tall caps": 2.6, "litter": ["fallen_log"], "every": 15.0},
	"hill": {"kinds": ["birch", "blossom_tree", "rowan", "birch"], "trees": 21.0, "out": 3.4, "big": 1.0, "ferns": 0.5, "caps": 0.05, "blooms": 3.0, "litter": ["boulder", "boulder", "fallen_log"], "every": 13.0},
}
const FLAT := {"fallen_log": Vector2(5.0, 0.9), "boulder": Vector2(2.1, 1.3), "cart_wreck": Vector2(2.4, 1.3), "scarecrow": Vector2(0.5, 0.5),
		"toll_bar": Vector2(0.5, 0.5), "driftwood": Vector2(2.4, 0.6), "sign_board": Vector2(1.5, 0.3), "hut": Vector2(3.8, 3.4)}   ## how much of the ground each takes
const INK := Color(0.20, 0.14, 0.10)
const WOOD: Array[String] = ["birch", "rowan", "blossom_tree", "snag"]   ## what grows here and there in the wood behind, and willows where it is wet
const ODD := 0.4                     ## the share of that wood that is one of them
const STUMP_ROOM := 2.2              ## metres round a find with nothing solid in them

var _stretches: Array = []
var _things: Array = []
var _ferns: Array[Transform3D] = []
var _caps: Array[Transform3D] = []
var _blooms: Array[Transform3D] = []
var _finds: Array = []
var _lining := false                 ## planting the trees beside the road, which are picked by the stretch and not swapped


func _init(town: TownGround, kit: PlankHouses, more := {}) -> void:
	_stretches = more.get("stretches", [])
	_things = more.get("things", [])
	_finds = more.get("finds", [])
	start_says = ""
	var keep: Array[Vector3] = []
	for c: Dictionary in more.get("clear", []):
		keep.append(Vector3(c["at"].x, c["at"].y, float(c["radius"]) + ROOM))
	for p: Vector2 in more.get("finds", []):
		keep.append(Vector3(p.x, p.y, STUMP_ROOM))
	super(town, kit, {"keep": keep})


## Metres along a way at which it comes in over the map's edge.
func _edge_of(w: Dictionary) -> float:
	var line: PackedVector2Array = w["line"]
	var inside := Rect2(Vector2.ZERO, ground.size)
	for i in line.size():
		if inside.has_point(line[i]):
			return float(w["at"][i])
	return 0.0


## A place `out` metres from the edge of a way: {p, into (towards the way), dir}.
func _beside(w: Dictionary, along: float, side: float, out: float) -> Dictionary:
	var here := ways._along(w, along + _edge_of(w))
	var over := (here["side"] as Vector2) * side
	return {"p": (here["p"] as Vector2) + over * (float(w["w"]) * 0.5 + out), "into": -over, "dir": here["dir"]}


## Turned so that a model's front (+z) looks along `way`.
func _facing(way: Vector2) -> float:
	return atan2(way.x, way.y)


# --- What there is one of, then what lies about ----------------------------------------------------------------------------------------

func _left_about() -> void:
	for p: Vector2 in _finds:   # each find sits on a stump of its own
		_stand("stump", "grey", p, ground.height(p), _rng.randf() * TAU, 1.0, 0.45)
	for t: Array in _things:
		var w := ground.way(t[1])
		var here := _beside(w, t[2], t[3], t[4])
		var back := -(here["dir"] as Vector2)   # a sign and a scarecrow look at whoever comes up the road
		var turn := _facing(back if t[0] in ["sign_board", "scarecrow", "toll_bar"] else here["into"] as Vector2) + float(t[5])
		var big := 1.3 if t[0] == "sign_board" else 1.0
		if t[0] == "toll_bar" and float(t[3]) < 0.0:   # its arm goes up away from the road
			turn += PI
		_put_down(t[0], here["p"], turn, big)
		if String(t[6]) != "":
			_paint_words(t[6], here["p"], turn, big)
	for t: Array in _things:   # and nothing in front of them or close behind
		var p: Vector2 = _beside(ground.way(t[1]), t[2], t[3], t[4])["p"]
		_keep.append(Vector3(p.x, p.y, 1.6))
	for s: Dictionary in _stretches:
		var mood: Dictionary = MOODS[s["mood"]]
		var w := ground.way(s["way"])
		if mood.has("fence"):
			_rope_fence(w, s, mood["fence"])
		var bag := 0
		var side := 1.0
		var along: float = float(s["from"]) + float(mood["every"]) * 0.4
		while along < float(s["to"]) - 2.0:
			var what: String = mood["litter"][bag % (mood["litter"] as Array).size()]
			var room: float = (FLAT[what] as Vector2).x * 0.45 if FLAT.has(what) else 1.0
			for by: float in [side, -side]:
				var here := _beside(w, along, by, _rng.randf_range(0.9, 1.7) + (FLAT[what].y * 0.5 if FLAT.has(what) else 0.6))
				if ground.water_at(here["p"]) > -1.2 or not _free(here["p"], room, 0.3 - room + (FLAT[what].y * 0.5 if FLAT.has(what) else 0.5)):
					continue
				if FLAT.has(what):
					_put_down(what, here["p"], _facing(here["into"]) + _rng.randf_range(-0.35, 0.35), _rng.randf_range(0.85, 1.15))
				else:
					_leave(what, here["p"], ground.height(here["p"]), _facing(here["into"]))
				bag += 1
				break
			side = -side
			along += float(mood["every"]) * _rng.randf_range(0.8, 1.2)
		if mood.has("lamps"):
			_lamps_along(w, s, mood["lamps"], -float(mood["fence"]))


## A model on the ground, and the plot that makes it solid.
func _put_down(model: String, p: Vector2, turn: float, big := 1.0) -> Node3D:
	var node := _stand(model, "grey", p, ground.height(p), turn, big)
	if FLAT.has(model):
		var flat: Vector2 = FLAT[model] * big
		ground._add_house(p, flat.x, flat.y, -turn, 2.2, "")
	return node


## Two lines at most, painted on a sign_board.
func _paint_words(text: String, p: Vector2, turn: float, big: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.outline_size = 0
	l.line_spacing = -14.0
	l.modulate = INK
	l.double_sided = false
	l.shaded = false
	l.pixel_size = 0.0040 * big
	UIStyle.paint_sign(l, "scrawl")
	var wide := l.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size).x * l.pixel_size
	l.pixel_size *= minf(1.0, 1.36 * big / wide)
	l.visibility_range_end = 45.0
	var out := Vector2(sin(turn), cos(turn)) * 0.062 * big
	l.position = Vector3(p.x + out.x, ground.height(p) + 1.18 * big, p.y + out.y)
	l.rotation.y = turn
	add_child(l)


func _rope_fence(w: Dictionary, s: Dictionary, side: float) -> void:
	var before := Vector3.INF
	var along: float = s["from"]
	while along <= float(s["to"]):
		var p: Vector2 = _beside(w, along, side, 0.45)["p"]
		if not _free(p, 0.1, 0.0) or ground.water_at(p) > -0.5:
			before = Vector3.INF
		else:
			var at := Vector3(p.x, ground.height(p), p.y)
			_stand("rail_post", "grey", p, at.y, _rng.randf() * TAU, 1.0, 0.16)
			if before != Vector3.INF:
				_rope(before + Vector3.UP * 0.72, at + Vector3.UP * 0.72, 0.16)
			before = at
		along += 3.1


func _lamps_along(w: Dictionary, s: Dictionary, every: float, side: float) -> void:
	var along: float = float(s["from"]) + 4.0
	while along < float(s["to"]):
		var here := _beside(w, along, side, 0.6)
		if _free(here["p"], 0.2, 0.2):
			_stand("lamp_post", "grey", here["p"], ground.height(here["p"]), -(here["into"] as Vector2).angle(), 1.1, 0.3)
		along += every


# --- What grows ------------------------------------------------------------------------------------------------------------------------

## First the trees that make the road, then the wood behind them, as in any town.
func _trees() -> void:
	_lining = true
	for s: Dictionary in _stretches:
		var mood: Dictionary = MOODS[s["mood"]]
		var w := ground.way(s["way"])
		for side: float in [1.0, -1.0]:
			var along: float = float(s["from"]) + (0.0 if side > 0.0 else float(mood["trees"]) * 0.5)
			while along < float(s["to"]):
				var p: Vector2 = _beside(w, along, side, float(mood["out"]) + _rng.randf_range(-0.3, 1.0))["p"]
				if ground.water_at(p) < -2.0 and _apart(p, 5.0) and _free(p, 0.9, 0.5):
					var kinds: Array = mood["kinds"]
					_tree(kinds[_rng.randi() % kinds.size()], p, float(mood["big"]) * _rng.randf_range(0.92, 1.1), 1.1)
				along += float(mood["trees"]) * _rng.randf_range(0.85, 1.2)
	_lining = false
	super()
	for s: Dictionary in _stretches:
		_undergrowth(s)
	placed["fern"] = _ferns.size()
	placed["toadstools"] = _caps.size()
	placed["wildflowers"] = _blooms.size()
	var shady := _tree_paint.duplicate() as ShaderMaterial   # cooler than the grass they stand in, or they are lost in it
	shady.set_shader_parameter("wash", Vector3(0.55, 0.78, 0.80))
	_many(houses.mesh("fern"), shady, _ferns, 60.0)
	_many(houses.mesh("toadstools"), houses.paint("grey"), _caps, 45.0)
	_many(houses.mesh("wildflowers"), houses.paint("grey"), _blooms, 38.0)


## The wood behind is the town's, which knows only oaks and cypresses: some of it is something else here. Picked from where it stands, so it
## takes none of the numbers that everything else is placed by.
func _tree(model: String, p: Vector2, big: float, solid: float) -> void:
	var pick := hash(Vector2i(p.round()))
	if not _lining and pick % 100 < int(ODD * 100.0):
		model = "willow" if ground.water_before(p) > -4.0 else WOOD[(pick / 100) % WOOD.size()]
	super(model, p, big, solid)


## Ferns in clumps, toadstools close to the road, and flowers in drifts. None of it is solid.
func _undergrowth(s: Dictionary) -> void:
	var mood: Dictionary = MOODS[s["mood"]]
	var w := ground.way(s["way"])
	var long := float(s["to"]) - float(s["from"])
	for kind: Array in [["ferns", _ferns, 1.6, 1.0, 1.9], ["caps", _caps, 2.6, 0.8, 1.5], ["blooms", _blooms, 1.3, 0.8, 1.4]]:
		for i in int(long * float(mood.get(kind[0], 0.0))):
			var p: Vector2 = _beside(w, float(s["from"]) + _rng.randf() * long, 1.0 if _rng.randf() < 0.5 else -1.0, 0.5 + 8.0 * pow(_rng.randf(), kind[2]))["p"]
			var big := _rng.randf_range(kind[3], kind[4])
			if kind[0] == "caps" and mood.has("tall caps") and _rng.randf() < 0.3:
				big *= float(mood["tall caps"]) * 0.7
			if _thick.get_noise_2dv(p * 4.0) < -0.12 or ground.water_at(p) > -0.8 or not _free(p, 0.12 * big, 0.2):
				continue
			(kind[1] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(p.x, ground.height(p) - 0.03, p.y)))
