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


## A one-off rumble on every pad: [weak, strong, seconds], scaled by the Rumble setting (Feel).
static func rumble(weak: float, strong: float, seconds: float) -> void:
	Feel.vibrate(weak, strong, seconds)
