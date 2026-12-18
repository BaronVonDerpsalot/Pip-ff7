@tool
class_name KitVariants
extends RefCounted
## The villager variant kit (creature kit side track, Mike 2026-12-18): tonnes of different villagers out of a few
## bodies. One rigged body per species, and each villager is a seeded roll of cheap per-instance settings on a
## KitCreature:
##   look    hue turn and brightness of the skin, so one frog is green, rust, blue or mustard
##   build   height, width, head, belly, arms (the kit's own)
##   shape   a body type, as bone scales: tall, squat, round, lanky, big-head, and the really strange ones
##           (stilt legs, gorilla arms, pinhead, bobblehead, pear, flipper hands and feet)
##   wardrobe  one prop per slot (head, face, neck, hand) from the shared prop set, fitted by KitFit
##   pose    a shared clip, so every villager can do every clip without baking any into a model
## The same (species, seed) is always the same villager, so a villager can be saved as just two words.
## Only friendly species are listed. Baddies are NOT made here: they get their own menacing concepts
## (DECISIONS 2026-12-18), and a hue-shifted friendly never reads as one (brightness stays up, no red-black).

## The bodies that can be rolled: the rigged friendly species, each with the look and wardrobe it suits.
## `height`: usual height in Pips (min, max). `hue`: how far round the wheel its hue may turn (full 0..1, or a
## narrower span, for a species whose colour is the point). `skip`: props that don't suit it.
const SPECIES := {
	"frog": {"height": [0.75, 1.0], "hue": [0.0, 1.0], "skip": []},
	"squirrel": {"height": [0.7, 0.95], "hue": [0.0, 1.0], "skip": []},
	"badger": {"height": [0.9, 1.25], "hue": [0.0, 1.0], "skip": []},
	"rabbit": {"height": [0.8, 1.15], "hue": [0.0, 1.0], "skip": []},
	"goat": {"height": [0.95, 1.3], "hue": [0.0, 1.0], "skip": ["boater_hat"]},
	"donkey": {"height": [1.0, 1.4], "hue": [0.0, 1.0], "skip": []},
	"newt": {"height": [0.7, 1.0], "hue": [0.0, 1.0], "skip": []},
	"owl": {"height": [0.8, 1.15], "hue": [0.0, 1.0], "skip": ["curly_wig"]},
	"old_mole": {"height": [0.85, 1.1], "hue": [0.0, 1.0], "skip": []},
}

## Hue turns that keep a friendly look: skips the band of dried-blood reds and sickly purples.
const HUE_BLOCK := [0.93, 0.99]

## The wardrobe, by slot.
const HEAD := ["boater_hat", "curly_wig", "reed_crown", "reed_crown_lily"]
const FACE := ["round_glasses"]
const NECK := ["bead_necklace", "acorn_chain"]
const HAND := ["apple_basket", "letter_satchel", "ledger_pencil", "quill_paper"]

## Everyday body types: (head, belly, arms, width, height multiplier). Nothing here is unusual enough to need bones.
const BODIES := {
	"average": {"head": 1.0, "belly": 1.0, "arms": 1.0, "width": 1.0, "tall": 1.0},
	"tall": {"head": 0.95, "belly": 0.9, "arms": 1.1, "width": 0.88, "tall": 1.2},
	"squat": {"head": 1.1, "belly": 1.15, "arms": 0.9, "width": 1.15, "tall": 0.82},
	"round": {"head": 1.0, "belly": 1.5, "arms": 0.9, "width": 1.12, "tall": 0.92},
	"lanky": {"head": 0.9, "belly": 0.8, "arms": 1.3, "width": 0.8, "tall": 1.1},
	"big_head": {"head": 1.4, "belly": 1.0, "arms": 0.95, "width": 1.0, "tall": 0.95},
}

## The really strange bodies, as bone scales on top of the everyday ones (a bone's scale carries down its limb).
## Each is something a person would laugh at, not run from: that's the rule for everything but baddies.
const STRANGE := {
	# Thighs and shins stretched to stilts, the rest as it was.
	"stilts": {"*UpLeg": Vector3(0.8, 2.0, 0.8), "Spine01": Vector3(0.85, 1.0, 0.85), "Head": Vector3(1.15, 1.15, 1.15)},
	# Arms down to the knees and past, little legs.
	"gorilla": {"*Arm": Vector3(1.35, 2.1, 1.35), "*UpLeg": Vector3(1.1, 0.6, 1.1), "Spine02": Vector3(1.3, 1.0, 1.3)},
	# A tiny head on a big pear.
	"pinhead": {"Head": Vector3(0.55, 0.55, 0.55), "Spine01": Vector3(1.55, 1.0, 1.4), "Hips": Vector3(1.2, 1.0, 1.2)},
	# A head as big as the rest of him.
	"bobblehead": {"Head": Vector3(2.0, 2.0, 2.0), "*UpLeg": Vector3(0.8, 0.8, 0.8), "*Arm": Vector3(0.7, 0.7, 0.7)},
	# Flippers: huge hands and feet on ordinary limbs.
	"flippers": {"*Hand": Vector3(2.6, 2.6, 2.6), "*Foot": Vector3(2.3, 1.0, 2.8)},
	# All neck and no body (the head's own scale cancels the neck's, or the head stretches into a spike).
	"noodle": {"neck": Vector3(1.0, 2.6, 1.0), "Head": Vector3(1.0, 0.4, 1.0), "Spine01": Vector3(0.7, 1.4, 0.7), "*Arm": Vector3(0.8, 1.5, 0.8)},
	# Everything fat, nothing long: a dumpling with legs.
	"dumpling": {"Spine01": Vector3(1.9, 1.0, 1.9), "*UpLeg": Vector3(1.2, 0.55, 1.2), "*Arm": Vector3(1.2, 0.7, 1.2),
		"Head": Vector3(0.9, 0.9, 0.9)},
	# One enormous arm: a blacksmith who never swaps hands.
	"one_big_arm": {"RightArm": Vector3(2.2, 1.6, 2.2), "RightHand": Vector3(1.4, 1.4, 1.4)},
}

## Strange bodies whose arms or hands are the joke: they carry nothing.
const HAND_JOKES := ["gorilla", "flippers", "one_big_arm", "noodle", "bobblehead"]

## Shared clips that suit a villager just standing about, with how often.
const IDLES := ["idle", "idle", "idle_2", "chat", "talk", "agree", "wave", "victory"]

## Where the pieces come from, for a whole village at once: `count` distinct villagers of one species.
static func roll_many(species: String, count: int, first_seed := 1, strange_share := 0.25) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in count:
		out.append(roll(species, first_seed + i, strange_share))
	return out


## One villager as a plain Dictionary (so it can be saved as JSON): the same species and seed always give the same
## one. `strange_share` is the chance of a really strange body.
static func roll(species: String, seed_value: int, strange_share := 0.25) -> Dictionary:
	assert(SPECIES.has(species), "KitVariants: %s is not a villager species" % species)
	var spec: Dictionary = SPECIES[species]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(species) ^ (seed_value * 2654435761)

	var out := {"species": species, "seed": seed_value}
	# Look
	var hue := rng.randf_range(0.0, 1.0)
	if hue > HUE_BLOCK[0] and hue < HUE_BLOCK[1]:
		hue = fmod(hue + 0.12, 1.0)
	# One in five keeps the species' own colours, so the village still has its recognisable frogs.
	out["hue_turn"] = 0.0 if rng.randf() < 0.2 else hue
	out["brightness"] = rng.randf_range(0.9, 1.25)
	out["saturation"] = rng.randf_range(0.95, 1.3) if out["hue_turn"] != 0.0 else rng.randf_range(0.9, 1.2)

	# Build
	var body_names := BODIES.keys()
	var body_name: String = body_names[rng.randi() % body_names.size()]
	var body: Dictionary = BODIES[body_name]
	var h_range: Array = spec["height"]
	out["body"] = body_name
	out["height"] = snappedf(rng.randf_range(h_range[0], h_range[1]) * float(body["tall"]), 0.01)
	out["width"] = snappedf(float(body["width"]) * rng.randf_range(0.94, 1.06), 0.01)
	out["head"] = snappedf(float(body["head"]) * rng.randf_range(0.94, 1.08), 0.01)
	out["belly"] = snappedf(float(body["belly"]) * rng.randf_range(0.94, 1.08), 0.01)
	out["arms"] = snappedf(float(body["arms"]) * rng.randf_range(0.94, 1.08), 0.01)

	# Shape: the really strange bodies
	out["bone_scales"] = {}
	out["strange"] = ""
	if rng.randf() < strange_share:
		var strange_names := STRANGE.keys()
		var strange_name: String = strange_names[rng.randi() % strange_names.size()]
		out["strange"] = strange_name
		out["bone_scales"] = (STRANGE[strange_name] as Dictionary).duplicate()

	# Wardrobe: each slot is filled about half the time, at most three slots
	var skip: Array = spec["skip"]
	var props: Array[String] = []
	for slot: Array in [HEAD, FACE, NECK, HAND]:
		if props.size() >= 3 or rng.randf() > 0.5:
			continue
		# A prop in a hand grows and hangs with it, so nothing is carried by a body whose hands or arms are the joke.
		if slot == HAND and out["strange"] in HAND_JOKES:
			continue
		var pool: Array = slot.filter(func(p: String) -> bool: return not (p in skip))
		if not pool.is_empty():
			props.append(pool[rng.randi() % pool.size()])
	out["props"] = props

	# Pose
	out["action"] = IDLES[rng.randi() % IDLES.size()]
	return out


## Puts a rolled villager onto a KitCreature, before or after it is in the tree.
static func apply(kc: KitCreature, v: Dictionary) -> void:
	kc.creature = v["species"]
	kc.hue_turn = v["hue_turn"]
	kc.brightness = v["brightness"]
	kc.saturation = v["saturation"]
	kc.height = v["height"]
	kc.width = v["width"]
	kc.head = v["head"]
	kc.belly = v["belly"]
	kc.arms = v["arms"]
	kc.bone_scales = (v["bone_scales"] as Dictionary).duplicate()
	var list: Array[KitProp] = []
	for name: String in v["props"]:
		var p := KitProp.new()
		p.prop = name
		list.append(p)
	kc.props = list
	kc.action = v["action"]


## A finished villager, ready to add to the scene.
static func make(species: String, seed_value: int, strange_share := 0.25) -> KitCreature:
	var kc := KitCreature.new()
	apply(kc, roll(species, seed_value, strange_share))
	return kc


## One line to read under a villager on a sheet.
static func caption(v: Dictionary) -> String:
	var bits: Array[String] = ["%s #%d" % [v["species"], v["seed"]], v["strange"] if v["strange"] != "" else v["body"]]
	for p: String in v["props"]:
		bits.append(p.replace("_", " "))
	return "\n".join(bits)
