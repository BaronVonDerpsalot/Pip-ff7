extends SmokeTest
## The input actions the game reads exist, and each has both a key and a pad binding, so the pad and the
## keyboard stay equal (CLAUDE.md). Creep is the exception: on the pad it's a gentle push of the stick
## (pip.gd, creep_below), so only its key is a binding.

const PLAYED := ["move_left", "move_right", "move_up", "move_down", "run_toggle", "talk", "fart", "menu", "cancel", "what_now", "ui_cancel"]


func _enter_tree() -> void:
	GameSettings.ensure()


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


## Every action a script asks for by name is in the input map (an action added only in code, or misspelt,
## silently never fires).
func test_actions_in_scripts_exist() -> void:
	var re := RegEx.create_from_string('is_action(?:_just)?_(?:pressed|released)\\("([a-z_0-9]+)"')
	for file in DirAccess.get_files_at("res://scripts/"):
		if not file.ends_with(".gd"):
			continue
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			check(InputMap.has_action(m.get_string(1)), "%s asks for action %s, which isn't set up" % [file, m.get_string(1)])
