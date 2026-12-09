class_name Combat
extends RefCounted
## The combat spike's switchboard (side-track spike, throwaway; see scenes/combat/README in the PR). Exploration
## hands a fight to one of two modules, chosen by `mode`:
## - ACTION: the fight happens in place on the screen (ActionFight), Zelda-style.
## - TURN_BASED: the game fades to a battle scene (scenes/combat/turn_based.tscn, TurnFight), Pokémon-style,
##   and fades back to the screen when it's over.
## Both modules fight the same foe with the same numbers (FOE, PIP_HP), so only the way of fighting differs.
##
## The spike's extra buttons are made here at run time, so project.godot is untouched: whichever way wins gets
## them added properly in the editor (CLAUDE.md).

enum Mode { ACTION, TURN_BASED }

## Which module the next fight uses. CombatSpike sets it from its inspector setting, and the swap button flips it.
static var mode := Mode.ACTION

## The one foe both spikes fight, and Pip's health. Same numbers in both modules.
const FOE := {
	"name": "Murk blob",
	"model": "res://assets/creatures/murk_blob/murk_blob_live.glb",
	"hp": 100,
	## The blob's height, in Pip-heights.
	"height": 1.0,
}
const PIP_HP := 60

const TURN_SCENE := "res://scenes/combat/turn_based.tscn"

## Spike-only buttons: [action, pad button, key]. Pad first: A bonks (`talk`), X farts (`fart`), and these two.
const EXTRA_ACTIONS := [
	["combat_dodge", JOY_BUTTON_B, KEY_R],
	["combat_swap", JOY_BUTTON_Y, KEY_TAB],
]

## Where to send Pip back to after a turn-based fight: the screen's path and where he stood.
static var return_to := ""
static var return_at := Vector2.ZERO
## "won", "lost" or "" (no fight yet), for the screen to show when he's back.
static var last_result := ""


static func mode_name(m: Mode = mode) -> String:
	return "Action" if m == Mode.ACTION else "Turn-based"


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
