class_name WildGrowth
extends Node3D
## What grows and lies about in the country between the districts (THE-439, THE-486, docs/recipes/wild-country.md): each district's own flowers, trees and odds
## and ends, thinning out into plain meadow and moor, with the flowers in drifts of one colour. Kept off the roads, the water, the districts and the giant.
## Where it all stands is worked out on another thread. It is drawn a square at a time and only near him, and each thing sinks into the ground at the end of its range.
## Trunks and stones are solid; what is soft bends away from him.

const STEP := 5.6            ## metres between the places something might grow
const SQUARE := 60.0         ## metres a side of one drawn square
const HALF := 42.0           ## metres from its middle to its corner
const FRINGE := 30.0         ## how far the wood straggles past its own ground
const GATE := Vector2(634, 660)
const GIANT_CLEAR := 90.0
const NEAR := 64.0           ## metres from a square's middle at which it is drawn whole, and
const INKED := 54.0          ## with its ink line
const KITS: Array[String] = ["wilds", "tidesend", "reach", "cypress", "sluice", "sunken", "market"]
## Everything there is: [kit, model, skin, smallest, biggest, radius he can't walk through (0: soft), metres it is seen from, wash]. Soft things sway and have no ink.
const KINDS := {
	"daisies": ["wilds", "daisies", "white", 0.9, 1.5, 0.0, 74.0], "gold daisies": ["wilds", "daisies", "gold", 0.9, 1.4, 0.0, 74.0],
	"cornflowers": ["wilds", "daisies", "blue", 0.9, 1.3, 0.0, 74.0], "poppies": ["wilds", "poppies", "red", 0.9, 1.5, 0.0, 74.0], "flames": ["wilds", "poppies", "orange", 0.9, 1.5, 0.0, 74.0],
	"lupins": ["wilds", "lupins", "violet", 0.8, 1.4, 0.0, 78.0], "pink lupins": ["wilds", "lupins", "pink", 0.8, 1.4, 0.0, 78.0], "blue lupins": ["wilds", "lupins", "blue", 0.8, 1.3, 0.0, 78.0],
	"red tulips": ["wilds", "tulips", "red", 1.1, 1.4, 0.0, 74.0], "gold tulips": ["wilds", "tulips", "gold", 1.1, 1.4, 0.0, 74.0], "violet tulips": ["wilds", "tulips", "violet", 1.1, 1.4, 0.0, 74.0],
	"thrift": ["wilds", "thrift", "pink", 0.8, 1.5, 0.0, 66.0], "white thrift": ["wilds", "thrift", "white", 0.8, 1.3, 0.0, 66.0], "sea lavender": ["wilds", "lupins", "mallow", 0.4, 0.7, 0.0, 66.0],
	"heather": ["wilds", "heather", "mallow", 0.9, 1.8, 0.0, 84.0], "pale heather": ["wilds", "heather", "violet", 0.9, 1.6, 0.0, 84.0],
	"samphire": ["wilds", "samphire", "red", 0.9, 1.7, 0.0, 66.0], "pampas": ["wilds", "pampas", "grey", 0.8, 1.3, 0.0, 95.0], "pink pampas": ["wilds", "pampas", "pink", 0.8, 1.2, 0.0, 95.0],
	"sunflower": ["wilds", "sunflower", "gold", 0.8, 1.2, 0.0, 105.0], "bellflower": ["wilds", "bellflower", "blue", 0.7, 1.1, 0.0, 105.0], "tall bellflower": ["wilds", "bellflower_2", "violet", 0.8, 1.1, 0.0, 120.0],
	"dandelion": ["wilds", "dandelion", "grey", 0.7, 1.15, 0.0, 90.0],
	"roses": ["wilds", "rose_bush", "pink", 0.8, 1.3, 0.0, 95.0], "red roses": ["wilds", "rose_bush", "red", 0.8, 1.2, 0.0, 95.0], "clipped": ["wilds", "clipped", "grey", 0.9, 1.4, 0.5, 130.0],
	"clipped cone": ["wilds", "clipped_2", "grey", 0.9, 1.5, 0.6, 130.0], "seapine": ["wilds", "seapine", "grey", 0.9, 1.4, 0.35, 200.0], "small seapine": ["wilds", "seapine_2", "grey", 0.8, 1.2, 0.3, 180.0],
	"stone": ["wilds", "stone", "blue", 0.7, 1.1, 0.6, 130.0], "squat stone": ["wilds", "stone_2", "violet", 0.7, 1.1, 0.7, 110.0], "wall": ["wilds", "wall", "grey", 0.9, 1.1, 0.0, 95.0],
	"oak": ["tidesend", "moss_oak", "grey", 1.0, 1.6, 0.5, 200.0], "oak 2": ["tidesend", "moss_oak_2", "grey", 1.0, 1.5, 0.5, 200.0], "birch": ["tidesend", "birch", "grey", 0.8, 1.3, 0.25, 180.0],
	"rowan": ["tidesend", "rowan", "grey", 0.8, 1.3, 0.25, 170.0], "blossom": ["tidesend", "blossom_tree", "grey", 0.9, 1.5, 0.35, 180.0], "willow": ["tidesend", "willow", "grey", 0.9, 1.4, 0.4, 180.0],
	"snag": ["tidesend", "snag", "grey", 0.8, 1.3, 0.3, 150.0], "stool tree": ["tidesend", "stool_tree", "grey", 0.9, 1.5, 0.35, 160.0], "swamp cypress": ["tidesend", "cypress", "grey", 0.8, 1.2, 0.6, 220.0],
	"log": ["tidesend", "fallen_log", "grey", 0.8, 1.2, 0.0, 90.0], "boulder": ["tidesend", "boulder", "grey", 0.8, 2.2, 0.75, 110.0], "driftwood": ["tidesend", "driftwood", "grey", 0.8, 1.5, 0.0, 90.0],
	"fern": ["tidesend", "fern", "grey", 0.9, 1.8, 0.0, 66.0, Vector3(0.55, 0.78, 0.80)], "toadstools": ["tidesend", "toadstools", "grey", 1.5, 3.6, 0.0, 80.0], "bush": ["tidesend", "bush", "grey", 0.8, 1.6, 0.0, 95.0, Vector3(0.74, 0.80, 0.72)],
	"dry bush": ["tidesend", "bush_2", "grey", 0.7, 1.4, 0.0, 95.0, Vector3(0.88, 0.80, 0.62)], "gorse": ["tidesend", "gorse", "grey", 0.9, 1.5, 0.0, 95.0, Vector3(0.80, 0.84, 0.70)], "crab pot": ["tidesend", "crab_pot", "grey", 1.0, 1.2, 0.0, 70.0],
	"net rack": ["tidesend", "net_rack", "grey", 1.0, 1.1, 0.0, 90.0], "stake": ["tidesend", "stake", "grey", 0.9, 1.4, 0.0, 80.0], "skiff": ["tidesend", "skiff", "teal", 1.0, 1.2, 0.9, 110.0], "flower boat": ["tidesend", "flower_boat", "coral", 1.0, 1.3, 0.8, 95.0],
	"topiary swan": ["reach", "topiary_swan", "swan", 1.0, 1.4, 0.7, 130.0], "topiary frog": ["reach", "topiary_frog", "swan", 1.0, 1.5, 0.8, 130.0], "topiary twist": ["reach", "topiary_twist", "swan", 0.9, 1.4, 0.6, 130.0],
	"great cap": ["wilds", "great_cap", "red", 0.7, 1.5, 0.4, 150.0], "blue cap": ["wilds", "great_cap_2", "violet", 0.7, 1.4, 0.4, 140.0], "gold cap": ["wilds", "great_cap_2", "orange", 0.6, 1.2, 0.4, 130.0], "giant cypress": ["cypress", "giant", "fox", 0.8, 1.05, 2.2, 260.0],
	"cog": ["sluice", "big_cog", "brick", 0.8, 1.6, 0.8, 120.0], "pipes": ["wilds", "pipes", "grey", 0.9, 1.1, 0.0, 120.0],
	"coral": ["sunken", "coral_tree", "rose", 0.6, 1.1, 0.35, 110.0], "coral fan": ["sunken", "coral_fan", "rose", 0.7, 1.2, 0.0, 95.0], "sponges": ["sunken", "sponges", "foam", 0.6, 1.1, 0.4, 90.0],
	"column": ["sunken", "column_up", "chalk", 0.7, 0.9, 0.55, 150.0], "broken column": ["sunken", "column_stub", "chalk", 0.8, 1.0, 0.6, 130.0], "fallen column": ["sunken", "column_down", "chalk", 0.8, 1.0, 0.0, 120.0],
	"crates": ["market", "crates", "jam", 0.9, 1.1, 0.9, 95.0], "buoy": ["market", "buoy", "jam", 0.9, 1.3, 0.45, 95.0], "flag mast": ["market", "flag_mast", "parrot", 0.8, 1.0, 0.25, 170.0],
	"pinwheel": ["wilds", "pinwheel_post", "candy", 0.8, 1.2, 0.12, 110.0], "sea pinwheel": ["wilds", "pinwheel_post", "sea", 0.7, 1.3, 0.12, 110.0], "sails": ["wilds", "pinwheel_sails", "candy", 1.0, 1.0, 0.0, 110.0], "sea sails": ["wilds", "pinwheel_sails", "sea", 1.0, 1.0, 0.0, 110.0],
	"jar post": ["wilds", "jar_post", "grey", 0.9, 1.1, 0.15, 110.0], "gas lamp": ["sluice", "gas_lamp", "brick", 1.0, 1.1, 0.2, 130.0], "swan lamp": ["reach", "swan_lamp", "swan", 1.0, 1.15, 0.2, 130.0], "seed lamp": ["cypress", "seed_lamp", "fox", 1.0, 1.2, 0.2, 130.0],
	"shell lamp": ["sunken", "shell_lamp", "rose", 1.0, 1.15, 0.2, 130.0], "lantern pole": ["market", "lantern_pole", "jam", 1.0, 1.2, 0.2, 130.0], "signpost": ["wilds", "signpost", "red", 1.0, 1.0, 0.15, 90.0],
	"rose arch": ["wilds", "rose_arch", "pink", 1.0, 1.0, 0.0, 170.0], "dolmen": ["wilds", "dolmen", "grey", 1.0, 1.0, 0.0, 170.0], "root arch": ["cypress", "root_arch", "fox", 1.0, 1.0, 0.0, 200.0],
	"dark": ["tidesend", "cypress_2", "grey", 0.7, 1.0, 0.5, 220.0, Vector3(0.45, 0.58, 0.55)], "dark snag": ["tidesend", "snag", "grey", 0.9, 1.4, 0.3, 150.0, Vector3(0.5, 0.55, 0.55)],
}
## What each country is made of. `drift`: what its flowers are. `tall`: its trees and how many of a hundred places have one; `low`: the same for what lies about and
## what grows alone; each a list of [kind, how often against the others].
const COUNTRY := {
	"divide": {"drift": ["sunflower", "gold daisies", "poppies"], "tall": 5, "trees": [["oak", 3], ["oak 2", 2], ["rowan", 2]], "low": 26, "things": [["gold daisies", 5], ["bush", 4], ["flower boat", 1], ["skiff", 0.6], ["fern", 3], ["sunflower", 3], ["boulder", 1]]},
	"strand_road": {"drift": ["daisies", "lupins", "fern"], "tall": 15, "trees": [["oak", 4], ["oak 2", 3], ["birch", 3], ["blossom", 2]], "low": 30, "things": [["fern", 8], ["log", 1], ["bush", 3], ["daisies", 3], ["boulder", 1]]},
	"strand": {"drift": ["thrift", "pampas", "white thrift", "pink pampas"], "tall": 5, "trees": [["seapine", 3], ["small seapine", 3]], "low": 34, "things": [["pampas", 6], ["pink pampas", 2], ["thrift", 5], ["gorse", 2], ["driftwood", 0.8], ["boulder", 0.8]]},
	"reach": {"drift": ["pink lupins", "lupins", "roses", "daisies"], "tall": 7, "trees": [["blossom", 6], ["topiary swan", 0.8], ["topiary frog", 0.8], ["topiary twist", 1], ["clipped cone", 2], ["clipped", 2]], "low": 26, "things": [["roses", 5], ["red roses", 2], ["pink lupins", 3], ["clipped", 1], ["daisies", 3]]},
	"cypress": {"drift": ["blue lupins", "fern", "toadstools", "lupins"], "tall": 17, "trees": [["swamp cypress", 6], ["great cap", 3], ["blue cap", 3], ["gold cap", 2], ["stool tree", 3], ["giant cypress", 0.35]], "low": 40, "things": [["fern", 9], ["toadstools", 5], ["log", 1], ["bush", 2]]},
	"sluice": {"drift": ["poppies", "flames", "poppies"], "tall": 7, "trees": [["rowan", 5], ["birch", 3], ["snag", 2]], "low": 24, "things": [["poppies", 5], ["dry bush", 4], ["cog", 0.9], ["pipes", 0.5], ["gorse", 2], ["boulder", 1]]},
	"quay": {"drift": ["bellflower", "cornflowers", "blue lupins", "tall bellflower"], "tall": 7, "trees": [["birch", 6], ["tall bellflower", 3], ["rowan", 1]], "low": 28, "things": [["bellflower", 4], ["cornflowers", 5], ["fern", 2], ["bush", 2], ["boulder", 1]]},
	"sunken": {"drift": ["sea lavender", "thrift", "white thrift"], "tall": 8, "trees": [["coral", 5], ["column", 1.2], ["broken column", 1.4], ["small seapine", 1]], "low": 34, "things": [["sea lavender", 5], ["coral fan", 2.5], ["sponges", 2], ["fallen column", 0.5], ["thrift", 4]]},
	"market": {"drift": ["red tulips", "gold tulips", "violet tulips"], "tall": 4, "trees": [["willow", 4], ["flag mast", 1.3], ["blossom", 1]], "low": 22, "things": [["red tulips", 3], ["gold tulips", 3], ["violet tulips", 3], ["crates", 0.6], ["buoy", 0.8], ["flower boat", 1], ["bush", 2]]},
	"plain": {"drift": ["daisies", "gold daisies", "cornflowers", "dandelion"], "tall": 3, "trees": [["oak", 3], ["birch", 4], ["blossom", 1]], "low": 24, "things": [["daisies", 5], ["dandelion", 3], ["gorse", 2], ["bush", 2], ["boulder", 1.5], ["squat stone", 0.3], ["wall", 0.8]]},
	"moor": {"drift": ["heather", "pale heather", "heather"], "tall": 3, "trees": [["birch", 3], ["rowan", 2], ["snag", 1], ["stone", 2]], "low": 40, "things": [["heather", 7], ["pale heather", 4], ["gorse", 3], ["boulder", 2.5], ["dandelion", 1.5], ["wall", 0.8], ["squat stone", 0.5]]},
	"flats": {"drift": ["samphire"], "tall": 1, "trees": [["stake", 3], ["skiff", 1]], "low": 9, "things": [["samphire", 5], ["driftwood", 3], ["stake", 2], ["crab pot", 1], ["buoy", 1]]},
}
## What stands along a road, by whose country it goes through: [kind, metres from one to the next on a side, metres out from the edge, both sides at once].
const AVENUE := {
	"divide": [["jar post", 17.0, 0.8, false], ["sunflower", 3.2, 2.4, true], ["oak", 26.0, 4.5, false]],
	"strand": [["sea pinwheel", 11.0, 1.1, true], ["pampas", 7.0, 2.6, true], ["jar post", 22.0, 0.8, false]],
	"strand_road": [["jar post", 17.0, 0.8, false], ["oak", 15.0, 3.0, true]],
	"reach": [["clipped cone", 10.5, 1.5, true], ["roses", 5.2, 2.4, true], ["swan lamp", 21.0, 0.8, false], ["blossom", 21.0, 5.0, true]],
	"cypress": [["seed lamp", 16.0, 0.8, false], ["great cap", 19.0, 2.8, false], ["blue cap", 23.0, 2.4, true], ["swamp cypress", 15.0, 4.5, true]],
	"sluice": [["gas lamp", 15.0, 0.8, false], ["pipes", 33.0, 3.0, false], ["rowan", 20.0, 3.6, true]],
	"quay": [["tall bellflower", 7.5, 1.3, true], ["jar post", 21.0, 0.8, false], ["birch", 18.0, 4.5, false]],
	"sunken": [["column", 11.0, 1.6, true], ["shell lamp", 17.0, 0.8, false], ["coral", 13.0, 3.4, false]],
	"market": [["lantern pole", 12.0, 0.8, false], ["flag mast", 27.0, 2.6, true], ["willow", 31.0, 5.0, false]],
	"plain": [["wall", 5.2, 2.2, false], ["birch", 23.0, 4.0, true], ["jar post", 34.0, 0.8, false]],
	"moor": [["stone", 29.0, 2.0, true], ["jar post", 34.0, 0.8, false]],
	"flats": [["jar post", 11.0, 0.7, true]],
}
## Over a road, by hand, in the world's metres: [kind, where]. They are turned square to it.
const OVER := [["rose arch", Vector2(-60, 138)], ["rose arch", Vector2(-95, 118)], ["rose arch", Vector2(-205, 117)], ["rose arch", Vector2(-218, 116)], ["rose arch", Vector2(-231, 114)], ["rose arch", Vector2(-522, -62)], ["rose arch", Vector2(-529, -72)],
		["root arch", Vector2(-447, -222)], ["root arch", Vector2(-151, -452)], ["dolmen", Vector2(330, -80)], ["dolmen", Vector2(560, -610)]]
const FEET := {"rose arch": [3.2, 0.45], "dolmen": [2.5, 0.8], "root arch": [6.2, 1.1]}   ## how far from the middle such a thing comes down, and how thick
const CLUSTERS := [["sea pinwheel", Vector2(735, 20), 24.0, 46], ["pinwheel", Vector2(560, -75), 17.0, 26], ["dandelion", Vector2(210, -150), 22.0, 60], ["dandelion", Vector2(470, -640), 20.0, 50], ["great cap", Vector2(-395, -215), 20.0, 14]]   ## a lot of one thing in one place: [kind, where, metres, how many]
const ALSO := {"pinwheel": ["sails", Vector3(0, 3.4, 0.25)], "sea pinwheel": ["sea sails", Vector3(0, 3.4, 0.25)]}   ## what goes on top of a thing
const LAMPS := {"gas lamp": [Vector3(0, 3.3, 0), Color(1.0, 0.78, 0.36), 3.2], "swan lamp": [Vector3(0.5, 3.3, 0), Color(1.0, 0.74, 0.36), 3.0], "seed lamp": [Vector3(0, 2.45, 0.75), Color(1.0, 0.80, 0.42), 2.8],
		"shell lamp": [Vector3(0, 2.7, 0.35), Color(0.55, 0.95, 0.90), 3.4], "lantern pole": [Vector3(0, 2.85, 0.55), Color(1.0, 0.70, 0.30), 3.2], "jar post": [Vector3(0.07, 1.85, 0.42), Color(1.0, 0.72, 0.32), 2.6]}
const GLOW := {"dandelion": Color(0.85, 0.95, 1.0), "bellflower": Color(0.45, 0.65, 1.0), "tall bellflower": Color(0.70, 0.55, 1.0), "great cap": Color(1.0, 0.45, 0.40), "blue cap": Color(0.55, 0.50, 1.0), "gold cap": Color(1.0, 0.65, 0.30)}
const STRIPE := 8.0          ## metres to a colour, in the market's tulip fields
const CROWD := {"sunflower": 5, "bellflower": 4, "tall bellflower": 2, "dandelion": 5, "roses": 2, "red roses": 2, "pampas": 3, "pink pampas": 3, "toadstools": 4, "fern": 5}   ## how many come together in a drift, where it isn't
const MANY := 9
const ALONE := ["rose arch", "dolmen", "root arch", "wall", "cog", "pipes", "skiff", "flower boat", "crates", "log", "net rack"]   ## what wants room round it
const DEPTH := {"flat": -0.35, "red": 1.15}    ## how low things lie on the flats, and how high the samphire goes

var planted := 0
var lamps: Array[Dictionary] = []    ## what lights up at night: {at, colour, big}
var smoke: Array[Vector3] = []
var _stands := {}                    ## square -> what was planted in it, for near()
var _him := Vector3(0, -99, 0)
var _soft: Array[ShaderMaterial] = []
var _tall: Array[ShaderMaterial] = []
var _dress := {}                     ## kit -> its PlankHouses, which stands nothing
static var _kit_json := {}


## Where everything goes: {"squares": {square: {kind: [buffer as MultiMesh wants it, how many]}}, "solid": {square: [Vector3 and radius]}, "glow"}. Touches nothing in the
## scene, so it can be worked out on another thread. `keep`: circles (x, z, radius) where something else stands.
static func work_out(ground: WildGround, country: WildCountry, wood: Rect2, giant: Vector2, keep: Array[Vector3]) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 439
	var clumps := FastNoiseLite.new()
	clumps.seed = 439
	clumps.frequency = 0.02
	var taken: Array[Rect2] = []
	for r: Rect2 in ground.spots.values():
		taken.append(r.grow(TownGround.MARGIN + 2.0))
	var out := {"squares": {}, "solid": {}, "glow": []}
	var room := {}   # 7 m cells where something wide stands
	for o: Array in OVER:
		_over(out, ground, o[0], (o[1] as Vector2) - ground.origin, rng, room)
	_line_the_roads(out, ground, country, rng, room, func(p: Vector2) -> bool: return taken.any(func(r: Rect2) -> bool: return r.has_point(p)) or wood.grow(4.0).has_point(p) \
			or p.distance_to(giant) < GIANT_CLEAR or SwampWood.off_the_way_out(p) < SwampWood.OUT_WIDE + 1.5)
	for c: Array in CLUSTERS:
		for i in int(c[3]):
			var p := (c[1] as Vector2) - ground.origin + Vector2.from_angle(i * 2.4) * float(c[2]) * sqrt((i + 0.5) / float(c[3]))
			if ground.height(p) > TownGround.LEVELS["high"] + 0.25:
				_put(out, ground, c[0], p, rng, room, rng.randf_range(-0.7, 0.7))
	var z := STEP
	while z < ground.size.y - STEP:
		var x := STEP
		while x < ground.size.x - STEP:
			var p := Vector2(x, z) + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-3.0, 3.0))
			x += STEP
			var y := ground.height(p)
			if y < DEPTH["flat"] or taken.any(func(r: Rect2) -> bool: return r.has_point(p)):
				continue
			var off := p.distance_to(p.clamp(wood.position, wood.end))   # metres outside the wood's own square
			if off <= 0.0 or p.distance_to(giant) < GIANT_CLEAR or p.distance_to(GATE) < 12.0 or SwampWood.off_the_way_out(p) < SwampWood.OUT_WIDE + 1.5:
				continue
			if keep.any(func(k: Vector3) -> bool: return Vector2(k.x, k.y).distance_squared_to(p) < k.z * k.z):
				continue
			var thickness := clumps.get_noise_2dv(p)
			var dice := rng.randf()
			if off < FRINGE and dice < 0.65 * (1.0 - off / FRINGE) + thickness * 0.5:
				_put(out, ground, "dark" if rng.randf() < 0.75 else "dark snag", p, rng, room)
				continue
			if y < TownGround.LEVELS["high"] + 0.25:
				if country.drift(p) > 0.25 and dice < 0.7 and y > 0.25:
					_crowd(out, ground, "samphire", MANY, p, rng, room)
				elif dice > 0.93:
					_put(out, ground, _pick(COUNTRY["flats"]["things"], rng), p, rng, room)
				continue
			var who := country.whose(p, rng.randf())
			if who == WildCountry.PLAIN and rng.randf() < country.heath(y):
				who = "moor"
			var of: Dictionary = COUNTRY[who]
			var steep := (Vector2(ground.height(p + Vector2(2, 0)) - y, ground.height(p + Vector2(0, 2)) - y) * 0.5).length()
			if steep > 0.7:
				continue
			if dice < float(of["tall"]) * 0.01 * (1.0 + thickness * 2.2):
				_put(out, ground, _pick(of["trees"], rng), p, rng, room)
			elif rng.randf() < country.drift(p) * 0.9:
				var mine: Array = of["drift"]
				var kind: String = mine[int(clampf(country.kind(p) + rng.randf_range(-0.05, 0.05), 0.0, 0.999) * mine.size())] if who != "market" else mine[posmod(floori(p.dot(Vector2(0.5, 0.866)) / STRIPE), mine.size())]
				_crowd(out, ground, kind, CROWD.get(kind, MANY), p, rng, room)
			elif rng.randf() < float(of["low"]) * 0.01 * (1.0 + thickness):
				var kind := _pick(of["things"], rng)
				if float(KINDS[kind][5]) > 0.0 or kind in ALONE:
					_put(out, ground, kind, p, rng, room)
				else:
					_crowd(out, ground, kind, rng.randi_range(1, 3), p, rng, room)
		z += STEP
	for square: Dictionary in out["squares"].values():   # as a MultiMesh takes them
		for kind: String in square:
			square[kind] = [square[kind][0], (square[kind][0] as PackedFloat32Array).size() / 12]
	return out


static func _pick(from: Array, rng: RandomNumberGenerator) -> String:
	var all := 0.0
	for row: Array in from:
		all += float(row[1])
	var dice := rng.randf() * all
	for row: Array in from:
		dice -= float(row[1])
		if dice <= 0.0:
			return row[0]
	return from[0][0]


static func _crowd(out: Dictionary, ground: WildGround, kind: String, n: int, p: Vector2, rng: RandomNumberGenerator, room: Dictionary) -> void:
	_put(out, ground, kind, p, rng, room)
	for i in n - 1:
		_put(out, ground, kind, p + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 4.2, rng, room)


## Both sides of every road, as the country it goes through would have it.
static func _line_the_roads(out: Dictionary, ground: WildGround, country: WildCountry, rng: RandomNumberGenerator, room: Dictionary, no: Callable) -> void:
	var due := {}   # kind and side -> metres along at which the next one stands
	var gone := 0.0
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		for i in line.size() - 1:
			var long := line[i].distance_to(line[i + 1])
			var way := (line[i + 1] - line[i]) / maxf(long, 0.01)
			gone += long
			if w["kind"] == "bridge":
				continue
			var y := ground.height(line[i])
			var s := country.shares(line[i])
			var who := "moor" if country.heath(y) > 0.5 else "plain"
			for k in s.size():
				if s[k] > 0.34:
					who = country.ids[k]
			if y < TownGround.LEVELS["high"] + 0.3:
				who = "flats"
			for row: Array in AVENUE[who]:
				for side: float in [1.0, -1.0]:
					var key := "%s %s" % [row[0], side]
					if gone < float(due.get(key, -1.0)):
						continue
					if not due.has(key) and not row[3] and side < 0.0:   # one on this side, then one on that
						due[key] = gone + float(row[1]) * 0.5
						continue
					due[key] = gone + float(row[1]) * rng.randf_range(0.94, 1.06)
					var p := line[i] + way.orthogonal() * side * (float(w["w"]) * 0.5 + float(row[2]) + maxf(float(KINDS[row[0]][5]), 0.3))
					var at := ground.height(p)
					if no.call(p) or at < DEPTH["flat"] or (who != "flats" and at < TownGround.LEVELS["high"] + 0.2):
						continue
					var to := way.orthogonal() * -side      # it faces the road
					_put(out, ground, row[0], p, rng, room, atan2(to.x, to.y))


## Something that stands astride a road.
static func _over(out: Dictionary, ground: WildGround, kind: String, p: Vector2, rng: RandomNumberGenerator, room: Dictionary) -> void:
	var best := INF
	var at := p
	var way := Vector2.RIGHT
	for w in ground.ways:
		var line: PackedVector2Array = w["line"]
		for i in line.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
			if q.distance_squared_to(p) < best:
				best = q.distance_squared_to(p)
				at = q
				way = (line[i + 1] - line[i]).normalized()
	_put(out, ground, kind, at, rng, room, atan2(way.x, way.y), true)
	var feet: Array = FEET[kind]
	for side: float in [1.0, -1.0]:
		var f := at + way.orthogonal() * side * float(feet[0])
		((out["solid"] as Dictionary).get_or_add(Vector2i((f / SQUARE).floor()), []) as Array).append([Vector3(f.x, ground.height(f), f.y), feet[1]])
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				room[Vector2i((f / 4.0).floor()) + Vector2i(dx, dz)] = 2


## `turn`: which way it faces, or INF for any. `anyway`: on a road or not.
static func _put(out: Dictionary, ground: WildGround, kind: String, p: Vector2, rng: RandomNumberGenerator, room: Dictionary, faces := INF, anyway := false) -> void:
	var about: Array = KINDS[kind]
	var solid: float = about[5]
	var big := rng.randf_range(about[3], about[4])
	var turn := rng.randf() * TAU if faces == INF else faces
	var wide := kind in ALONE
	var clear := 0.4 if faces != INF else maxf(solid * big + 1.2, 0.5) + (2.6 if wide else 0.0)
	if ground.lane_at(p) > -clear and not anyway:
		return
	var cell := Vector2i((p / 4.0).floor())
	if room.has(cell) and not anyway and (faces == INF or room[cell] == 2):
		return
	if solid > 0.0 or wide:   # nothing else grows through it, and two of them never stand so close that he sticks between
		for cx in range(-1, 2):
			for cz in range(-1, 2):
				if room.get(cell + Vector2i(cx, cz), 0) == 2:
					return
				if cx == 0 and cz == 0 or wide:
					room[cell + Vector2i(cx, cz)] = 1
		room[cell] = 2
	var y := ground.height(p)
	var key := Vector2i((p / SQUARE).floor())
	var mid := (Vector2(key) + Vector2(0.5, 0.5)) * SQUARE
	var b := Basis(Vector3.UP, turn).scaled(Vector3(big, big * rng.randf_range(0.88, 1.15), big))
	if wide and solid <= 0.0:   # long things lie along the slope
		var s := Vector3(-(ground.height(p + Vector2(2, 0)) - ground.height(p - Vector2(2, 0))), 4.0, -(ground.height(p + Vector2(0, 2)) - ground.height(p - Vector2(0, 2)))).normalized()
		b = Basis(Quaternion(Vector3.UP, s)) * b
	var square: Dictionary = (out["squares"] as Dictionary).get_or_add(key, {})
	var list: Array = square.get_or_add(kind, [PackedFloat32Array()])
	var buffer: PackedFloat32Array = list[0]
	buffer.append_array([b.x.x, b.y.x, b.z.x, p.x - mid.x, b.x.y, b.y.y, b.z.y, y - 0.05, b.x.z, b.y.z, b.z.z, p.y - mid.y])
	list[0] = buffer
	if ALSO.has(kind):
		var at := Vector3(p.x - mid.x, y - 0.05, p.y - mid.y) + b * (ALSO[kind][1] as Vector3)
		var on: Array = square.get_or_add(ALSO[kind][0], [PackedFloat32Array()])
		var more: PackedFloat32Array = on[0]
		more.append_array([b.x.x, b.y.x, b.z.x, at.x, b.x.y, b.y.y, b.z.y, at.y, b.x.z, b.y.z, b.z.z, at.z])
		on[0] = more
	if solid > 0.0:
		((out["solid"] as Dictionary).get_or_add(key, []) as Array).append([Vector3(p.x, y, p.y), solid * big])
	if LAMPS.has(kind):
		out["glow"].append({"at": Vector3(p.x, y, p.y) + b * (LAMPS[kind][0] as Vector3), "colour": LAMPS[kind][1], "big": LAMPS[kind][2], "order": rng.randf_range(0.1, 0.9), "floor": y, "core": 1.0})
	elif GLOW.has(kind):
		for l: Array in spots_of(about[0], about[1], "lights"):
			out["glow"].append({"at": Vector3(p.x, y, p.y) + b * Vector3(l[0], l[1], l[2]), "colour": GLOW[kind], "big": float(l[3]) * big * (1.3 if kind != "dandelion" else 1.6), "order": rng.randf_range(0.3, 0.95), "floor": INF, "core": 0.0})
	if kind == "dandelion":
		(out.get_or_add("clocks", []) as Array).append(Vector3(p.x, y, p.y) + b * Vector3(0, 1.9, 0))
	elif kind == "flag mast":
		(out.get_or_add("masts", []) as Array).append(Vector3(p.x, y, p.y) + b * Vector3(0, 9.3, 0))
	for l: Array in spots_of(about[0], about[1], "smoke"):
		(out.get_or_add("smoke", []) as Array).append(Vector3(p.x, y, p.y) + b * Vector3(l[0], l[1], l[2]))


## Where a model's lanterns or chimneys are, by its kit.
static func spots_of(kit: String, model: String, what: String) -> Array:
	if not _kit_json.has(kit):
		_kit_json[kit] = (JSON.parse_string(FileAccess.get_file_as_string("res://assets/houses/%s/kit.json" % kit)) as Dictionary)["models"]
	return ((_kit_json[kit] as Dictionary).get(model, {}) as Dictionary).get(what, [])


# --- Standing it up ------------------------------------------------------------------------------------------------------------------------

## One kit's pictures and models, with none of its houses stood. It touches nothing in the scene.
static func kit_of(ground: TownGround, kit: String) -> PlankHouses:
	var had := ground.houses
	ground.houses = []
	var more := {"blocks": 0, "lamps": false, "boats": false}
	if kit == "tidesend":
		more["props"] = RoadDressing.KIT
	var made := PlankHouses.new(ground, "res://assets/houses/%s/" % kit, more)
	if kit == "tidesend":
		for id: String in ["bush", "bush_2", "gorse", "scrub"]:
			made._models[id] = {"prop": true, "folder": TownScatter.WILD}
	ground.houses = had
	made.visible = false
	return made


func hang(kit: String, made: PlankHouses) -> void:
	_dress[kit] = made
	add_child(made)


const SWAYS := """
uniform float seen = 100.0;
uniform float sway = 0.0;
uniform float spin = 0.0;
uniform vec3 him = vec3(0.0, -99.0, 0.0);
uniform float clear_to = 0.0;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	if (spin > 0.0) {
		float round_ = TIME * spin * (0.7 + 0.6 * fract(root.x * 0.37 + root.z * 0.71)) + root.x;
		VERTEX.xy = mat2(vec2(cos(round_), sin(round_)), vec2(-sin(round_), cos(round_))) * VERTEX.xy;
		NORMAL.xy = mat2(vec2(cos(round_), sin(round_)), vec2(-sin(round_), cos(round_))) * NORMAL.xy;
	}
	VERTEX *= 1.0 - smoothstep(seen - 14.0, seen, distance(root.xz, CAMERA_POSITION_WORLD.xz));
"""
## The wind bends a plant by how high up it is, in gusts that cross the country, and it leans out of his way.
const BENDS := """
	if (sway > 0.0) {
		vec3 at_ = mat3(MODEL_MATRIX) * VERTEX;
		vec2 gone = root.xz - home;
		float gust = 0.5 + 0.5 * sin(dot(gone, vec2(0.11, 0.05)) - TIME * 1.1 + 1.7 * sin(gone.y * 0.06 + TIME * 0.23));
		float t_ = TIME * 2.3 + gone.x * 1.3 + gone.y * 0.9;
		vec2 push = vec2(0.94, 0.34) * (0.05 + 0.15 * gust * gust) + vec2(sin(t_), cos(t_ * 0.83)) * 0.025;
		vec2 away = root.xz - him.xz;
		float near_ = (1.0 - smoothstep(0.5, 2.1, length(away))) * step(abs(root.y - him.y), 2.5);
		push += normalize(away + 0.001) * near_ * 0.55;
		float up_ = max(at_.y, 0.0);
		vec2 by = push * up_ * min(up_, 1.6) * sway;
		at_.xz += by;
		at_.y -= dot(by, by) * 0.35 / max(up_, 0.1);
		VERTEX = inverse(mat3(MODEL_MATRIX)) * at_;
	}
}
"""
const THIN := """void fragment() {
	float off_ = length(VERTEX);
	vec2 mid_ = (SCREEN_UV - 0.5) * vec2(1.5, 1.0);
	float keep_ = max(smoothstep(clear_to - 2.5, clear_to, off_), smoothstep(0.26, 0.42, length(mid_)) * smoothstep(3.0, 6.0, off_));
	if (!IN_SHADOW_PASS && keep_ <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) {
		discard;
	}
"""
static var _shaders := {}


## The kit's paint or its ink, made to sway, to sink away at the end of its range, and (`thins`) to let him be seen through it.
static func _made(from: ShaderMaterial, thins: bool) -> ShaderMaterial:
	var key := "%d %s" % [from.shader.get_instance_id(), thins]
	if not _shaders.has(key):
		var code := from.shader.code
		var a := code.find("void vertex() {")
		var b := code.find("\n}\n", a)
		var head := "" if code.contains("uniform vec2 home") else "uniform vec2 home = vec2(0.0);\n"
		code = code.substr(0, a) + head + SWAYS + code.substr(a + 15, b - a - 15) + BENDS + code.substr(b + 3)
		if thins:
			code = code.replace("void fragment() {", THIN)
		var s := Shader.new()
		s.code = code
		_shaders[key] = s
	var m := from.duplicate() as ShaderMaterial
	m.shader = _shaders[key]
	return m


var _worn := {}

## [its paint, its ink line or null, its meshes] for a kind.
func wear(ground: TownGround, kind: String) -> Array:
	if not _worn.has(kind):
		var about: Array = KINDS[kind]
		var kit: PlankHouses = _dress[about[0]]
		var skin: String = about[2] if kit._skins.has(about[2]) else "grey"
		var soft := float(about[5]) <= 0.0 and not kind in ALONE
		var tall := not soft
		var m := _made(kit.paint(skin), tall)
		m.set_shader_parameter("seen", float(about[6]) * Quality.reach())
		m.set_shader_parameter("tide_mark", 0.78 if not soft else -99.0)
		if about.size() > 7:
			m.set_shader_parameter("wash", about[7])
		elif about[0] == "tidesend" and float(about[6]) > 140.0:
			m.set_shader_parameter("wash", Vector3(0.90, 0.84, 0.84))
		var line: ShaderMaterial = null
		if kind.ends_with("sails"):
			m.set_shader_parameter("spin", 2.4)
		elif soft:
			m.set_shader_parameter("sway", 1.0)
			_soft.append(m)
		else:
			line = _made(kit._ink, true)
			_tall.append_array([m, line])
		_worn[kind] = [m, line, [kit.mesh(about[1]), kit.mesh(about[1], 1), kit.mesh(about[1], 2)]]
	return _worn[kind]


## Stands one square of it.
func plant(ground: TownGround, at: Vector2i, kinds: Dictionary) -> void:
	_stands[at] = kinds
	var mid := Vector3((at.x + 0.5) * SQUARE, 0.0, (at.y + 0.5) * SQUARE)
	for kind: String in kinds:
		var worn := wear(ground, kind)
		var seen := float(KINDS[kind][6]) * Quality.reach()
		var meshes: Array = worn[2]
		var ends := seen + HALF
		if worn[1] == null:
			_many(mid, kinds[kind], meshes[0], worn[0], 0.0, minf(ends, NEAR + 30.0 if seen > 90.0 else ends))
			if seen > 90.0:
				_many(mid, kinds[kind], meshes[2], worn[0], NEAR + 30.0, ends)
		else:
			_many(mid, kinds[kind], meshes[0], worn[0], 0.0, NEAR).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_many(mid, kinds[kind], meshes[2], worn[0], NEAR, ends)
			Quality.tag_ink(_many(mid, kinds[kind], meshes[1], worn[1], 0.0, INKED))
		planted += int(kinds[kind][1])


## The kinds that stand within `r` metres of a place in the wild's own metres. Only the square it is in is looked through.
func near(p: Vector2, r: float) -> Array[String]:
	var out: Array[String] = []
	var square := Vector2i((p / SQUARE).floor())
	var from := p - (Vector2(square) + Vector2(0.5, 0.5)) * SQUARE
	var kinds: Dictionary = _stands.get(square, {})
	for kind: String in kinds:
		var all: PackedFloat32Array = kinds[kind][0]
		for i in range(0, all.size(), 12):   # a MultiMesh's rows: its place is the last of each four
			if absf(all[i + 3] - from.x) < r and absf(all[i + 11] - from.y) < r:
				out.append(kind)
				break
	return out


func _many(mid: Vector3, what: Array, mesh: Mesh, paint: Material, from: float, to: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = what[1]
	mm.buffer = what[0]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = paint
	mi.position = mid
	mi.visibility_range_begin = from
	mi.visibility_range_end = to
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## The trunks and stones of one square, which stop him.
func firm_up(at: Vector2i, posts: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Trunks %d %d" % [at.x, at.y]
	body.collision_layer = TownWalker.EDGE   # only Pip feels them: the camera looks through (_made, `thins`) and isn't shoved about
	for p: Array in posts:
		var shape := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = p[1]
		post.height = 4.0
		shape.shape = post
		shape.position = (p[0] as Vector3) + Vector3.UP
		body.add_child(shape)
	add_child(body)


## Every frame: where he is, in the world, and how far the camera is from him.
func tick(him: Vector3, clear_to: float) -> void:
	if him.distance_squared_to(_him) > 0.0004:
		_him = him
		for m in _soft:
			m.set_shader_parameter("him", him)
	for m in _tall:
		m.set_shader_parameter("clear_to", clear_to)
