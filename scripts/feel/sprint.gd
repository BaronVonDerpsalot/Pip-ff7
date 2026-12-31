class_name Sprint
extends Node
## Pip's sprint: a press of `sprint` (LB, or B on the keyboard) turns it on, another turns it off, and it never runs out
## (the user, 2026-12-31). It stays as it was from one district to the next.

const ACTION := &"sprint"
const GROUP := &"sprint_bar"  ## where there is one, Pip can sprint (TouchControls)
const BOOST := 1.45          ## times his run

static var wanted := false   ## switched on

var on := false              ## sprinting this step


## One step: how many times faster than his run he goes. `may` is false where he mustn't, such as under a crate.
func step(moving: bool, _delta: float, may := true) -> float:
	if InputMap.has_action(ACTION) and Input.is_action_just_pressed(ACTION):
		wanted = not wanted
	on = may and moving and wanted
	return BOOST if on else 1.0


## Hung on a scene where he can.
static func add(at: Node) -> Sprint:
	var s := Sprint.new()
	s.add_to_group(GROUP)
	at.add_child(s)
	return s
