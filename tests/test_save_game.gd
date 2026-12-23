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


func test_a_half_written_save_is_not_loaded() -> void:
	SaveGame.clear_all()
	GameState.reset()
	GameState.set_flag("first")
	var fake := Node.new()
	fake.scene_file_path = SCREEN
	fake.set_script(load("res://tools/break_probe/spot.gd"))
	add_child(fake)
	SaveGame.save(1, fake)
	var whole := FileAccess.get_file_as_bytes(SaveGame.path(1))
	# Cut at line ends, where what is left still parses (a cut mid-line makes the engine log a parse error).
	var text := whole.get_string_from_utf8()
	for cut: int in [0, text.find("[pip]"), text.find("[run]"), text.find("party_stats=")]:
		var f := FileAccess.open(SaveGame.path(1), FileAccess.WRITE)
		f.store_buffer(whole.slice(0, cut))
		f.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(1) + ".bak"))
		check(SaveGame.read(1).is_empty(), "a save cut at %d bytes still reads" % cut)
		check(not SaveGame.has_any(), "a save cut at %d bytes offers Continue" % cut)
	# With a good save before it, the cut one falls back to that.
	SaveGame.clear_all()
	SaveGame.save(1, fake)
	GameState.set_flag("second")
	SaveGame.save(1, fake)
	var broken := FileAccess.open(SaveGame.path(1), FileAccess.WRITE)
	broken.store_buffer(PackedByteArray([0, 0, 0, 0]))
	broken.close()
	var back := SaveGame.read(1)
	check(back.get("run", {}).get("flags", {}).has("first"), "a zeroed save doesn't fall back to the one before")
	fake.queue_free()


## Closing the window saves Pip where he stands, but only on somewhere that can be saved.
func test_closing_the_window_saves() -> void:
	SaveGame.clear_all()
	check(not PauseMenu.save_for_quit(), "saved with autosaves off")
	SaveGame.autosave_enabled = true
	check(not PauseMenu.save_for_quit(), "saved on a scene with nowhere to save")
	SaveGame.autosave_enabled = false
