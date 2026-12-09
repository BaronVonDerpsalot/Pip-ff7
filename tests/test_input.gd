extends SmokeTest
## The input actions the game reads exist, and each has both a key and a pad binding, so the pad and the
## keyboard stay equal (CLAUDE.md). Creep is the exception: on the pad it's a gentle push of the stick
## (pip.gd, creep_below), so only its key is a binding.

const PLAYED := ["move_left", "move_right", "move_up", "move_down", "run_toggle", "talk", "fart"]


func test_actions_exist() -> void:
	for action: String in PLAYED + ["creep", "debug_walk_area"]:
		check(InputMap.has_action(action), "no input action %s" % action)


func test_key_and_pad_for_each() -> void:
	for action: String in PLAYED:
		if not InputMap.has_action(action):
			continue
		var key := false
		var pad := false
		for e in InputMap.action_get_events(action):
			key = key or e is InputEventKey
			pad = pad or e is InputEventJoypadButton or e is InputEventJoypadMotion
		check(key, "%s has no key" % action)
		check(pad, "%s has no pad button or stick" % action)
