@tool
class_name KitVariants
extends RefCounted
## The villager variant kit (creature kit side track, Mike 2026-12-18): tonnes of different villagers out of a few
## bodies. One rigged body per species, and each villager is a seeded roll of cheap per-instance settings on a
## KitCreature:
##   look    hue turn and brightness of the skin, so one frog is green, rust, blue or mustard
##   build   height, width, head, belly, arms (the kit's own)
##   shape   a body type (subtle: tall, short, portly, spindly, big-head) and one or two quirks as small bone
##           scales (long legs, long neck, big hands...). Subtle only: the first, wild version was rejected.
##   wardrobe  one prop per slot (head, face, neck, hand) from the shared prop set, fitted by KitFit
##   pose    a shared clip, so every villager can do every clip without baking any into a model
## The same (species, seed) is always the same villager, so a villager can be saved as just two words.
## Only friendly species are listed. Baddies are NOT made here: they get their own menacing concepts
## (DECISIONS 2026-12-18), and a hue-shifted friendly never reads as one (brightness stays up, no red-black).

## The bodies that can be rolled: the rigged friendly species, each with the look and wardrobe it suits.
## `height`: usual height in Pips (min, max). `hue`: how far round the wheel its hue may turn (full 0..1, or a
## narrower span, for a species whose colour is the point). `skip`: props that don't suit it. `sat`: the saturation range when its hue is turned (default 0.95 to 1.3; the squirrel's skin is already vivid).
const SPECIES := {
	"frog": {"height": [0.75, 1.0], "hue": [0.0, 1.0], "skip": []},
	"squirrel": {"height": [0.7, 0.95], "hue": [0.0, 1.0], "skip": [], "sat": [0.5, 0.75]},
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

## Everyday body types: (head, belly, arms, width, height multiplier). Subtle on purpose (Mike, 2026-12-18: the first
## roll, with width stretched and limbs run wild, looked like a hall of mirrors). Width stays within a few percent
## of height's own change so nobody is squashed or stretched sideways; the belly is the only thing that goes round.
const BODIES := {
	"average": {"head": 1.0, "belly": 1.0, "arms": 1.0, "width": 1.0, "tall": 1.0},
	"tall": {"head": 0.96, "belly": 0.95, "arms": 1.05, "width": 1.0, "tall": 1.12},
	"short": {"head": 1.06, "belly": 1.05, "arms": 0.97, "width": 1.0, "tall": 0.9},
	"portly": {"head": 1.0, "belly": 1.25, "arms": 0.97, "width": 1.0, "tall": 0.96},
	"spindly": {"head": 0.97, "belly": 0.88, "arms": 1.08, "width": 0.97, "tall": 1.06},
	"big_head": {"head": 1.18, "belly": 1.0, "arms": 0.97, "width": 1.0, "tall": 0.97},
}

## Quirks: small bone scales, uniform on each bone so nothing is stretched out of shape, one or two per villager.
## A bone's scale carries down its limb, so each is a proportion nudge, never a limb on its own: legs and arms
## change together or not at all, and a neck that grows has its head's size cancelled.
const QUIRKS := {
	"long_legs": {"*UpLeg": Vector3(1.12, 1.12, 1.12)},
	"short_legs": {"*UpLeg": Vector3(0.88, 0.88, 0.88)},
	"long_arms": {"*Arm": Vector3(1.12, 1.12, 1.12)},
	"short_arms": {"*Arm": Vector3(0.88, 0.88, 0.88)},
	"big_hands": {"*Hand": Vector3(1.25, 1.25, 1.25)},
	"small_head": {"Head": Vector3(0.85, 0.85, 0.85)},
	"long_neck": {"neck": Vector3(1.0, 1.4, 1.0), "Head": Vector3(1.0, 0.72, 1.0)},
	"broad_chest": {"Spine02": Vector3(1.12, 1.0, 1.12)},
	"narrow_shoulders": {"Spine02": Vector3(0.9, 1.0, 0.9)},
}

## Quirks that grow what a hand carries.
const HAND_JOKES := ["big_hands"]

## Shared clips that suit a villager just standing about, with how often.
const IDLES := ["idle", "idle", "idle_2", "chat", "talk", "agree", "wave", "victory"]

## Where the pieces come from, for a whole village at once: `count` distinct villagers of one species.
static func roll_many(species: String, count: int, first_seed := 1, strange_share := 0.5) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in count:
		out.append(roll(species, first_seed + i, strange_share))
	return out


## One villager as a plain Dictionary (so it can be saved as JSON): the same species and seed always give the same
## one. `strange_share` is the chance of one or two quirks.
static func roll(species: String, seed_value: int, strange_share := 0.5) -> Dictionary:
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
	out["brightness"] = rng.randf_range(0.92, 1.15)
	var sat: Array = spec.get("sat", [0.95, 1.3])
	out["saturation"] = rng.randf_range(sat[0], sat[1]) if out["hue_turn"] != 0.0 else rng.randf_range(0.9, 1.1)

	# Build
	var body_names := BODIES.keys()
	var body_name: String = body_names[rng.randi() % body_names.size()]
	var body: Dictionary = BODIES[body_name]
	var h_range: Array = spec["height"]
	out["body"] = body_name
	out["height"] = snappedf(rng.randf_range(h_range[0], h_range[1]) * float(body["tall"]), 0.01)
	out["width"] = snappedf(float(body["width"]) * rng.randf_range(0.98, 1.03), 0.01)
	out["head"] = snappedf(float(body["head"]) * rng.randf_range(0.94, 1.08), 0.01)
	out["belly"] = snappedf(float(body["belly"]) * rng.randf_range(0.94, 1.08), 0.01)
	out["arms"] = snappedf(float(body["arms"]) * rng.randf_range(0.94, 1.08), 0.01)

	# Shape: one or two quirks on a share of the villagers (`strange_share`)
	out["bone_scales"] = {}
	out["strange"] = ""
	if rng.randf() < strange_share:
		var names := QUIRKS.keys()
		var picked: Array[String] = []
		for n in (1 + rng.randi() % 2):
			var q: String = names[rng.randi() % names.size()]
			# A quirk and its opposite would cancel, and two on one bone would pile up: one per bone family.
			if q in picked or (picked.size() == 1 and _same_bone(picked[0], q)):
				continue
			picked.append(q)
		out["strange"] = "+".join(picked)
		var scales := {}
		for q in picked:
			scales.merge((QUIRKS[q] as Dictionary).duplicate())
		out["bone_scales"] = scales

	# Wardrobe: each slot is filled about half the time, at most three slots
	var skip: Array = spec["skip"]
	var props: Array[String] = []
	for slot: Array in [HEAD, FACE, NECK, HAND]:
		if props.size() >= 3 or rng.randf() > 0.5:
			continue
		# A prop in a hand grows and hangs with it, so nothing is carried by a body whose hands or arms are the joke.
		if slot == HAND and HAND_JOKES.any(func(j: String) -> bool: return j in out["strange"]):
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
static func make(species: String, seed_value: int, strange_share := 0.5) -> KitCreature:
	var kc := KitCreature.new()
	apply(kc, roll(species, seed_value, strange_share))
	return kc


## One line to read under a villager on a sheet.
static func caption(v: Dictionary) -> String:
	var bits: Array[String] = ["%s #%d" % [v["species"], v["seed"]], v["strange"] if v["strange"] != "" else v["body"]]
	for p: String in v["props"]:
		bits.append(p.replace("_", " "))
	return "\n".join(bits)


## Whether two quirks scale the same bones.
static func _same_bone(a: String, b: String) -> bool:
	return (QUIRKS[a] as Dictionary).keys().any(func(k: String) -> bool: return (QUIRKS[b] as Dictionary).has(k))
