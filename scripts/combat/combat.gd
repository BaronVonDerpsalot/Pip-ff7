class_name Combat
extends RefCounted
## The combat spike's switchboard (Later: Combat, throwaway). Exploration hands a fight to the battle scene
## (scenes/combat/turn_based.tscn, TurnFight): the screen swirls into murk, the battle plays FF7-style with
## time gauges, and the game fades back to the screen when it's over. Turn-based is the direction (DECISIONS,
## 2026-12-09), so the spike's action mode is gone.
##
## Everything a battle needs to know about Pip, the foe and the moves lives here, so the numbers can be tuned
## in one place. The spike's extra buttons are made here at run time, so project.godot is untouched: once combat
## joins the game they're added properly in the editor (CLAUDE.md).

## The one foe the spike fights.
const FOE := {
	"name": "Murk blob",
	"model": "res://assets/creatures/murk_blob/murk_blob_live.glb",
	"hp": 180,
	## The blob's height, in Pip-heights.
	"height": 1.0,
	## Seconds for its time gauge to fill (faster once it's angry, below ANGRY_AT of its health).
	"atb": 4.6,
	"atb_angry": 3.4,
	"angry_at": 0.45,
	"exp": 36,
	"drop": "Murk bead",
}

## Pip's health, gas (what fart abilities cost) and the seconds his time gauge takes to fill.
const PIP_HP := 72
const PIP_GP := 30
const PIP_ATB := 3.0

## Pip's moves. kind: "attack", "fart", "item", "defend" or "limit". cost is gas for farts, count for items.
## dmg is a damage range (Vector2i), heal what it gives back. Lines are the help text at the top of the screen.
const ATTACK := {"name": "Bonk", "dmg": Vector2i(14, 19), "hit": 0.94, "help": "Headbutt. Reliable."}
const FARTS := [
	{"id": "toot", "name": "Toot", "cost": 3, "dmg": Vector2i(20, 26),
		"help": "A sharp little blast. Murk hates fresh air."},
	{"id": "stink", "name": "Stink cloud", "cost": 7, "dmg": Vector2i(6, 9),
		"help": "Leaves the blob Stinky: it loses health as time passes."},
	{"id": "squeak", "name": "Squeaker", "cost": 5, "dmg": Vector2i(4, 6),
		"help": "A startling squeak. Knocks its time gauge back, and pops a swell."},
	{"id": "bubble", "name": "Bubble guff", "cost": 6, "dmg": Vector2i(0, 0),
		"help": "A bubble of gas around Pip. Halves the damage he takes for a while."},
]
const ITEMS := [
	{"id": "berry", "name": "Marsh berry", "count": 3, "heal": 30, "help": "Restores 30 HP."},
	{"id": "fizz", "name": "Fizzy water", "count": 2, "gas": 15, "help": "Restores 15 GP. Bubbly."},
]
const DEFEND_HELP := "Curl up. Halves damage until Pip's next turn."
const LIMIT := {"name": "Trouser thunder", "dmg": Vector2i(60, 72),
	"help": "Pip's Limit Break. Everything he's been holding in."}

## The blob's moves: [name, damage range, chance to hit]. Swell readies Burst for its next turn.
const SLAM := ["Sludge slam", Vector2i(10, 14), 0.9]
const SPIT := ["Murk spit", Vector2i(6, 9), 0.9]
const BURST := ["Murk burst", Vector2i(24, 30), 1.0]

## Seconds a status lasts, in battle time (time stops while Pip picks from a list, as FF7's Wait mode).
const STINKY_TIME := 15.0
const STINKY_TICK := 2.5
const STINKY_DMG := Vector2i(4, 6)
const BUBBLE_TIME := 16.0
const MURKY_TIME := 12.0
## Bonk's chance to hit while Pip has murk in his eyes.
const MURKY_HIT := 0.5
## How much of the Limit bar a hit fills: damage over Pip's health, times this.
const LIMIT_GAIN := 1.5

const TURN_SCENE := "res://scenes/combat/turn_based.tscn"

# --- Battle depth (a trial, off by default) ---
# The battle lab (scenes/combat/battle_lab.tscn) turns it on for the fights it starts: more foes, Sleepy, Stinky and
# Hypnotised on both sides, and an FF7 victory screen whose rewards (EXP and levels, pebbles, items) carry from
# fight to fight for the run. Off, the spike plays exactly as before.

const LAB_SCENE := "res://scenes/combat/battle_lab.tscn"

## The foes the lab can pick. ai "blob" keeps the murk blob's own turns (slam, spit, swell); the rest pick from
## their moves by weight (angry_weight once they're angry). A move: name, dmg (Vector2i), hit chance, weight, how
## it lands (kind: "lunge" runs at Pip, "cast" stays put), an optional kit clip, and an optional effect on Pip:
## "sleepy", "hypno", "stinky" or "gas" (licks GP off him), with its chance. scale is how big it's drawn in the
## battle, frame the size of its viewport (tall foes need more). kit names a creature for KitCreature (rigged ones,
## so the shared clips play); otherwise model is drawn as the blob is. sleep_resist is the chance a Snoozer misses.
## exp and pebbles are the rewards, drops [item or keepsake, chance].
const FOES := {
	"murk_blob": {
		"name": "Murk blob", "model": "res://assets/creatures/murk_blob/murk_blob_live.glb", "ai": "blob",
		"hp": 180, "height": 1.0, "scale": 1.45, "atb": 4.6, "atb_angry": 3.4, "angry_at": 0.45,
		"exp": 36, "pebbles": 14, "drops": [["berry", 0.5], ["Murk bead", 1.0]], "sleep_resist": 0.2,
		"intro": "A murk blob oozes up out of the marsh!",
		"blurb": "The spike's blob. Slams, spits, swells.",
	},
	"stilt_licker": {
		"name": "Stilt-licker", "model": "res://assets/creatures/stilt_licker/stilt_licker_live.glb",
		"hp": 80, "height": 0.65, "scale": 1.5, "atb": 2.3, "atb_angry": 1.8, "angry_at": 0.4,
		"exp": 20, "pebbles": 9, "drops": [["fizz", 0.4], ["Gnawed splinter", 0.8]], "sleep_resist": 0.1,
		"intro": "A stilt-licker skitters out, tongue first!",
		"blurb": "Small and quick. Licks the gas right off Pip.",
		"moves": [
			{"name": "Nibble", "dmg": Vector2i(5, 8), "hit": 0.92, "weight": 5, "kind": "lunge"},
			{"name": "Long lick", "dmg": Vector2i(3, 5), "hit": 0.9, "weight": 3, "kind": "lunge",
				"effect": "gas", "chance": 1.0},
			{"name": "Sucker hop", "dmg": Vector2i(8, 11), "hit": 0.7, "weight": 2, "kind": "lunge"},
		],
	},
	"murk_wraith": {
		"name": "Murk wraith", "model": "res://assets/creatures/murk_wraith/murk_wraith_live.glb",
		"hp": 160, "height": 1.7, "scale": 1.3, "frame": 640, "atb": 4.0, "atb_angry": 3.2, "angry_at": 0.5,
		"exp": 64, "pebbles": 24, "drops": [["mint", 0.6], ["Purple lantern", 0.7]], "sleep_resist": 0.5,
		"intro": "A murk wraith unfolds out of the mist. Its lantern glows purple.",
		"blurb": "Sends Pip to sleep and swirls his eyes. Bubble guff keeps it out.",
		"moves": [
			{"name": "Wisp lash", "dmg": Vector2i(9, 13), "hit": 0.9, "weight": 4, "kind": "lunge"},
			{"name": "Lantern lullaby", "dmg": Vector2i(0, 0), "hit": 1.0, "weight": 3, "angry_weight": 2,
				"kind": "cast", "effect": "sleepy", "chance": 0.8},
			{"name": "Swirl stare", "dmg": Vector2i(0, 0), "hit": 1.0, "weight": 2, "angry_weight": 4,
				"kind": "cast", "effect": "hypno", "chance": 0.75},
		],
	},
	"murk_brute": {
		"name": "Murk brute", "kit": "murk_brute",
		"hp": 240, "height": 1.7, "scale": 1.3, "frame": 640, "atb": 6.2, "atb_angry": 4.6, "angry_at": 0.4,
		"exp": 110, "pebbles": 40, "drops": [["berry", 0.8], ["Broken oar", 0.6]], "sleep_resist": 0.0,
		"intro": "A murk brute heaves itself up, rowing boat and all!",
		"blurb": "Slow and huge. Hits like a falling tree. Sleeps like one too.",
		"moves": [
			{"name": "Rock fist", "dmg": Vector2i(16, 21), "hit": 0.85, "weight": 4, "kind": "lunge",
				"clip": "punch"},
			{"name": "Boat bash", "dmg": Vector2i(24, 30), "hit": 0.6, "weight": 2, "angry_weight": 3,
				"kind": "lunge", "clip": "slash"},
			{"name": "Bog belch", "dmg": Vector2i(5, 8), "hit": 1.0, "weight": 3, "kind": "cast", "clip": "stomp",
				"effect": "stinky", "chance": 1.0},
		],
	},
	"hypno_frog": {
		"name": "Hypnotised frog", "kit": "frog", "swirl": true, "hypnotised": true,
		"hp": 110, "height": 0.85, "scale": 1.45, "atb": 3.3, "atb_angry": 3.3, "angry_at": 0.0,
		"exp": 40, "pebbles": 0, "drops": [["berry", 1.0], ["berry", 0.6]], "sleep_resist": 0.3,
		"intro": "A frog lurches out of the reeds. Its eyes are swirling!",
		"blurb": "A villager under the murk's spell. A big enough smell might snap it out.",
		"moves": [
			{"name": "Tongue whip", "dmg": Vector2i(7, 10), "hit": 0.9, "weight": 4, "kind": "lunge",
				"clip": "slash"},
			{"name": "Dazed flop", "dmg": Vector2i(10, 13), "hit": 0.65, "weight": 2, "kind": "lunge",
				"clip": "knock_down"},
			{"name": "Blank stare", "dmg": Vector2i(0, 0), "hit": 1.0, "weight": 1, "kind": "cast"},
		],
	},
}
## The lab's order.
const FOE_ORDER := ["murk_blob", "stilt_licker", "murk_wraith", "murk_brute", "hypno_frog"]

## The extra fart and item battle depth adds.
const SNOOZER := {"id": "snooze", "name": "Snoozer", "cost": 6, "dmg": Vector2i(0, 0),
	"help": "A warm, drowsy waft. May send it to sleep. A Bonk wakes it with a bump."}
const MINT := {"id": "mint", "name": "Pond mint", "count": 1, "cure": true,
	"help": "Clears Stinky and Murky. Fresh!"}
## Stink cloud's help when it can also break a spell.
const STINK_HELP_DEPTH := "Leaves it Stinky (loses health as time passes). Strong enough to break a spell."

## Statuses, in battle time. Sleepy: its gauge stops until a hit or the time runs out (Stinky's ticks don't
## wake it). Hypnotised: Pip's turns play themselves, and he may bonk himself; a hit snaps him out.
const SLEEPY_TIME := 12.0
## A Bonk on a sleeper lands this much harder.
const RUDE_AWAKENING := 1.5
const HYPNO_TIME := 12.0
## A hypnotised Pip's turn: chance he bonks the foe, else himself or he just stares.
const HYPNO_BONK := 0.45
const HYPNO_SELF := 0.3
## Stinky on Pip ticks like the foe's, a little softer.
const PIP_STINKY_DMG := Vector2i(2, 4)
## GP a Long lick takes.
const LICK_GAS := 5
## Chance a fart other than Stink cloud snaps a hypnotised foe out of it.
const UNSPELL_CHANCE := 0.35

## Levels: what each one adds, and the EXP it takes to reach the next.
const LEVEL_HP := 8
const LEVEL_GP := 3
const LEVEL_BONK := 2

## Battle depth on or off; the lab sets it. And which foe the next fight is against.
static var depth := false
static var encounter := "murk_blob"
## The run's progress, carried from fight to fight while battle depth is on (not saved).
static var level := 1
static var exp_total := 0
static var pebbles := 0
## Item id to how many Pip carries; filled from ITEMS (and MINT) the first time.
static var bag := {}
## Things that aren't items (Murk bead and so on): name to count.
static var keepsakes := {}
## How the last depth fight ended, for the lab: "won", "freed", "lost" or "".
static var last_rewards := {}


## The foe the battle fights: the spike's blob, or the lab's pick.
static func foe_data() -> Dictionary:
	return FOES[encounter] if depth else FOE


## Pip's fart abilities and items for this battle.
static func farts() -> Array:
	return FARTS + [SNOOZER] if depth else FARTS


static func items() -> Array:
	return ITEMS + [MINT] if depth else ITEMS


static func max_hp() -> int:
	return PIP_HP + (level - 1) * LEVEL_HP if depth else PIP_HP


static func max_gp() -> int:
	return PIP_GP + (level - 1) * LEVEL_GP if depth else PIP_GP


static func bonk_bonus() -> int:
	return (level - 1) * LEVEL_BONK if depth else 0


## EXP needed to go from level `lv` to the next.
static func exp_for(lv: int) -> int:
	return int(round(40.0 * pow(lv, 1.5)))


## EXP since the current level started.
static func exp_into_level() -> int:
	var spent := 0
	for lv in range(1, level):
		spent += exp_for(lv)
	return exp_total - spent


static func fill_bag() -> void:
	if not bag.is_empty():
		return
	for it: Dictionary in ITEMS + [MINT]:
		bag[it["id"]] = int(it["count"])


static func item_name(id: String) -> String:
	for it: Dictionary in ITEMS + [MINT]:
		if it["id"] == id:
			return it["name"]
	return id


## Starts the run over: level 1, an empty purse, the bag as it started.
static func reset_progress() -> void:
	level = 1
	exp_total = 0
	pebbles = 0
	bag.clear()
	keepsakes.clear()
	last_rewards = {}
	fill_bag()

## Spike-only buttons: [action, pad button, key]. Pad first: A (`talk`) chooses, B backs out of a list.
const EXTRA_ACTIONS := [
	["combat_back", JOY_BUTTON_B, KEY_ESCAPE],
]

## Where to send Pip back to after a fight: the screen's path and where he stood.
static var return_to := ""

## Battle backdrops, one folder per area (assets/combat/backdrops/<area>/*.jpg), painted from above at about
## 45 degrees with an open clearing in the middle (the RunPod battle backdrops). A battle picks one of its
## area's at random; an area with none falls back to the marsh painting (see AREA_BY_PREFIX).
const BACKDROPS := "res://assets/combat/backdrops"


## Which battle backdrop folder each screen-id prefix uses. m1 is the opening marsh, h1 the first village, h2 and
## h3 their hubs, r12 and r23 the roads between. h4 and r34 have no painting of their own yet, so they borrow the
## nearest one; anything else (fb, unknown) falls back to the marsh.
const AREA_BY_PREFIX := {
	"m1": "marsh", "h1": "village", "h2": "hub2", "h3": "hub3", "h4": "hub3",
	"r12": "road12", "r23": "road23", "r34": "road23",
}


## The backdrop folder for a screen: the slice's marsh, stream and boardwalk (and the spike) are "marsh"; any
## other screen takes its id prefix's area, or "marsh" if that has none.
static func area_of(screen_path: String) -> String:
	var id := screen_path.get_file().get_basename()
	if id in ["marsh", "marsh_wide", "stream", "boardwalk", "combat_spike", ""]:
		return "marsh"
	return AREA_BY_PREFIX.get(id.get_slice("_", 0), "marsh")


## A backdrop for a battle started from screen_path: one of its area's at random, else the marsh's, else null.
static func backdrop_for(screen_path: String) -> Texture2D:
	for area: String in [area_of(screen_path), "marsh"]:
		var dir := BACKDROPS.path_join(area)
		var found: Array[String] = []
		for file in ResourceLoader.list_directory(dir):
			if file.get_extension() in ["jpg", "png", "webp"]:
				found.append(dir.path_join(file))
		if not found.is_empty():
			return load(found.pick_random()) as Texture2D
	return null


static var return_at := Vector2.ZERO
## "won", "lost" or "" (no fight yet), for the screen to show when he's back.
static var last_result := ""


## Adds the spike's buttons to the input map for this run, once.
static func ensure_actions() -> void:
	for a: Array in EXTRA_ACTIONS:
		var action: StringName = a[0]
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.5)
		var pad := InputEventJoypadButton.new()
		pad.button_index = a[1]
		InputMap.action_add_event(action, pad)
		var key := InputEventKey.new()
		key.physical_keycode = a[2]
		InputMap.action_add_event(action, key)


## Ground distance between two feet positions on a screen, in Pip-heights at `at`'s depth (as Villager measures).
static func ground_distance(screen: Screen, from: Vector2, to: Vector2, vertical_factor: float) -> float:
	var d := to - from
	d.y /= vertical_factor
	var h := screen.height_at(from.y) if screen != null else 245.0
	return d.length() / h


## A one-off rumble on every pad: [weak, strong, seconds].
static func rumble(weak: float, strong: float, seconds: float) -> void:
	for pad in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, weak, strong, seconds)
