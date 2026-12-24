extends SmokeTest
## The Options menu and game feel (GameSettings, Feel, OptionsMenu, PipJuice): the menu opens, pauses and
## closes; a remap takes a key off the action that had it; Reduce flashing softens flashes; a hit-stop gives
## time back; and Pip walks with the juice on without errors. Settings are put back afterwards.


func test_menu_opens_and_closes() -> void:
	var menu := OptionsMenu.open(get_tree())
	await frames(2)
	check(OptionsMenu.is_open(), "the menu didn't open")
	check(get_tree().paused, "the menu didn't pause the game")
	check(InputMap.has_action(GameSettings.OPTIONS_ACTION), "no options action")
	menu.close()
	await frames(2)
	check(not OptionsMenu.is_open(), "the menu didn't close")
	check(not get_tree().paused, "the game stayed paused")


func test_rebind_moves_a_key() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q  # fart's key
	var taken := GameSettings.rebind(&"talk", key)
	check(&"fart" in taken, "Q wasn't taken off fart")
	check(GameSettings.binding_name(&"talk", false).begins_with("Q"), "talk's first key isn't Q: %s" % GameSettings.binding_name(&"talk", false))
	var pad_kept := false
	for e in InputMap.action_get_events(&"talk"):
		pad_kept = pad_kept or e is InputEventJoypadButton
	check(pad_kept, "rebinding talk's key lost its pad button")
	GameSettings.reset_controls()
	check(GameSettings.binding_name(&"fart", false) == "Q", "reset didn't give Q back to fart")


func test_reduce_flashing() -> void:
	var was := GameSettings.reduce_flashing
	GameSettings.reduce_flashing = true
	var c := GameSettings.flash_colour(Color(2.6, 2.6, 2.6))
	check(c.r <= 1.15 and c.g <= 1.15, "flash still bright: %s" % c)
	GameSettings.reduce_flashing = false
	check(GameSettings.flash_colour(Color(2.6, 2.6, 2.6)).r > 2.0, "flash softened with the option off")
	GameSettings.reduce_flashing = was


func test_hit_stop_gives_time_back() -> void:
	var was := GameSettings.hit_stop
	GameSettings.hit_stop = true
	Feel.hit_stop(0.05)
	check(Engine.time_scale < 0.5, "hit-stop didn't slow time")
	await get_tree().create_timer(0.2, true, false, true).timeout
	await frames(2)
	check(is_equal_approx(Engine.time_scale, 1.0), "time didn't come back: %s" % Engine.time_scale)
	GameSettings.hit_stop = was


func test_pip_walks_with_juice() -> void:
	var was := GameSettings.juicy_moves
	GameSettings.juicy_moves = true
	var screen := (load("res://scenes/screens/marsh.tscn") as PackedScene).instantiate()
	add_child(screen)
	await frames(3)
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	await frames(20)
	var pip := screen.get_node("World/Pip") as Pip
	check(pip.sprite.scale.is_equal_approx(Vector2.ONE) or pip.sprite.scale.distance_to(Vector2.ONE) < 0.2,
			"Pip's squash ran away: %s" % pip.sprite.scale)
	screen.queue_free()
	await frames(2)
	GameSettings.juicy_moves = was


## The Voices slider moves its own bus, and speech plays on it.
func test_voice_volume() -> void:
	var was := GameSettings.volume_voice
	GameSettings.volume_voice = 0.0
	GameSettings.apply_volumes()
	var i := AudioServer.get_bus_index("Voice")
	check(i >= 0 and AudioServer.is_bus_mute(i), "Voices at 0 didn't mute the Voice bus")
	var babble := Babble.new()
	add_child(babble)
	check((babble.get_child(0) as AudioStreamPlayer).bus == &"Voice", "babble isn't on the Voice bus")
	babble.queue_free()
	GameSettings.volume_voice = was
	GameSettings.apply_volumes()


## Pip babbles (tools/voice/pip_simlish.py), and his bank has statements and questions to pick from. Deleting "pip" from
## assets/voice/presets.json makes him silent again.
func test_pip_has_a_voice() -> void:
	check(Babble.has_voice("Pip"), "Pip has no voice")
	var bank := Babble._bank("pip", "neutral")
	check(not bank.is_empty() and bank.kind == "phrases", "no phrase bank for Pip")
	if not bank.is_empty():
		check(bank.units.any(func(u: Dictionary) -> bool: return u.question), "no questions in Pip's bank")
