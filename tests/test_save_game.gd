extends SmokeTest
## Saves: a run saved into a slot reads back the same, the newest slot wins Continue, and loading a slot puts
## Pip back where he stood on the saved screen with the run's flags, items and woken villagers. Uses its own
## folder, so the player's saves are never touched.

const SCREEN := "res://scenes/screens/marsh.tscn"


func _enter_tree() -> void:
	SaveGame.folder = "user://test_saves/"
	SaveGame.autosave_enabled = false
	SaveGame.clear_all()


func _exit_tree() -> void:
	SaveGame.clear_all()
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	SaveGame.autosave_enabled = true
	GameState.reset()


func test_round_trip() -> void:
	GameState.reset()
	check(not SaveGame.has_any(), "a fresh folder has a save")
	GameState.set_flag("mole_awake")
	GameState.set_flag("lily_count", 3)
	GameState.add_item("acorn", 2)
	GameState.add_item("acorn")
	check(GameState.remove_item("acorn", 1), "couldn't take an acorn back")
	check(not GameState.remove_item("acorn", 9), "took more acorns than Pip has")
	var screen := (load(SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(5)
	screen.pip.arrive_at(Vector2(900, 800), Vector2.LEFT)
	check(SaveGame.save(2, screen), "slot 2 wasn't written")
	await frames(2)
	check(SaveGame.save(1, screen), "slot 1 wasn't written")
	var info := SaveGame.info(2)
	check(not info["empty"], "slot 2 reads back empty")
	check(info.get("place") == "Marsh", "slot 2's place is %s" % info.get("place"))
	check(SaveGame.info(3)["empty"], "slot 3 isn't empty")
	check(SaveGame.latest() == 1, "newest slot is %d, not 1" % SaveGame.latest())
	check(not SaveGame.save(SaveGame.SLOTS + 1, screen), "saved into a slot that doesn't exist")
	screen.queue_free()
	await frames(2)

	GameState.reset()
	check(not GameState.get_flag("mole_awake"), "reset kept a flag")
	check(SaveGame.restore(2) == SCREEN, "slot 2 didn't load")
	check(GameState.get_flag("mole_awake") == true, "flag not loaded")
	check(GameState.get_flag("lily_count") == 3, "count flag not loaded")
	check(GameState.item_count("acorn") == 2, "acorns loaded as %d" % GameState.item_count("acorn"))
	check(GameState.has_visited(SCREEN), "visited screens not loaded")
	# The screen takes Pip's saved spot as it arrives (load_slot would change to it through ScreenChanger).
	var loaded := (load(SCREEN) as PackedScene).instantiate() as Screen
	add_child(loaded)
	await frames(3)
	check(loaded.pip.position.distance_to(Vector2(900, 800)) < 1.0, "Pip loaded at %s" % loaded.pip.position)
	check(loaded.pip.heading.x < -0.5, "Pip loaded facing %s" % loaded.pip.heading)
	check(SaveGame.take_arrival(SCREEN).is_empty(), "the arrival was left for the next screen too")
	loaded.queue_free()
	await frames(2)


func test_a_detour_keeps_his_place() -> void:
	# THE-239: the credits, opened from the Options menu, came back to where the place begins.
	var screen := (load(SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(3)
	screen.pip.arrive_at(Vector2(900, 800), Vector2.LEFT)
	SaveGame.hold_place(screen)
	screen.queue_free()
	await frames(2)
	var back := (load(SCREEN) as PackedScene).instantiate() as Screen
	add_child(back)
	await frames(3)
	check(back.pip.position.distance_to(Vector2(900, 800)) < 1.0, "Pip came back at %s" % back.pip.position)
	back.queue_free()
	await frames(2)


func test_formats() -> void:
	check(SaveGame.place_name("res://scenes/screens/marsh_wide.tscn") == "Marsh Wide", "place name")
	check(SaveGame.format_time(754.0) == "12:34", "short time")
	check(SaveGame.format_time(4000.0) == "1:06:40", "long time")
