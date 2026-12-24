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


func _press_b(down: bool) -> void:
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = down
	b.pressure = 1.0 if down else 0.0
	Input.parse_input_event(b)
	Input.flush_buffered_events()


## Every minigame says "B: leave" on the pad. A tap leaves from a card, and a hold leaves at any time (MinigameLink).
func test_pad_b_leaves_a_minigame() -> void:
	for tap: bool in [true, false]:
		var left := [false]
		MinigameLink.start_here(get_tree(), "hello_snap", func() -> void: left[0] = true)
		var game := (load("res://scenes/minigames/hello_snap.tscn") as PackedScene).instantiate()
		add_child(game)
		await frames(3)
		if not tap:
			game.answer()  # in a round, only the hold leaves
			await frames(2)
		_press_b(true)
		for i in 600:
			await frames(1)
			if left[0] or (tap and i > 3):
				break
		_press_b(false)
		await frames(2)
		check(left[0], "%s B on the pad didn't leave the minigame" % ("a tap of" if tap else "holding"))
		game.queue_free()
		MinigameLink.drop()
		await frames(2)
	GameState.clear_flag("played_hello_snap")


## Sudoku names its buttons from the bindings: an unbound one reads as a dash.
func test_sudoku_names_its_leave_button() -> void:
	for pad: bool in [true, false]:
		var named := GameSettings.binding_name(&"ui_cancel", pad)
		check(named.strip_edges() not in ["", "—"], "ui_cancel has no name on the %s: %s" % ["pad" if pad else "keyboard", named])
