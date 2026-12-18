extends SmokeTest
## The release switch (Release, release.json) and the Prologue (Prologue, lines/prologue*.txt): which screens a
## build keeps shut, that a save made before a region was unlocked still loads and walks on after it, and that
## every Prologue scene has its lines and its screen.

const LAST_SCREEN := "res://scenes/screens/m1_dark_stretch_day_02.tscn"
const FIRST_WICKWATER := "res://scenes/screens/h1_approach_afternoon_01.tscn"


func _enter_tree() -> void:
	SaveGame.folder = "user://test_saves_release/"
	SaveGame.autosave_enabled = false
	SaveGame.clear_all()


func _exit_tree() -> void:
	SaveGame.clear_all()
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	SaveGame.autosave_enabled = true
	Release.gate_override = null
	Release.use()
	GameState.reset()


func test_regions_by_prefix() -> void:
	check(Release.region_of("res://scenes/screens/m1_arrival_morning_01.tscn") == "prologue", "m1_ isn't the Prologue")
	check(Release.region_of(FIRST_WICKWATER) == "wickwater", "h1_ isn't Wickwater")
	check(Release.region_of("res://scenes/screens/r12_a_causeway_midday_01.tscn") == "tidesend", "r12_ isn't Tidesend")
	check(Release.region_of("res://scenes/screens/marsh.tscn") == "", "the slice's marsh belongs to a region")


func test_gate_closes_and_opens() -> void:
	Release.gate_override = true
	Release.use({"regions": {"prologue": true, "wickwater": false}})
	check(Release.blocked(FIRST_WICKWATER), "Wickwater is open with its switch off")
	check(not Release.blocked(LAST_SCREEN), "the Prologue is shut")
	check(not Release.blocked("res://scenes/screens/marsh.tscn"), "a screen outside any region is shut")
	check(Release.blocked("res://scenes/screens/h2_gate_crossing_day_01.tscn"), "an unlisted region is open")
	Release.use({"regions": {"prologue": true, "wickwater": true}})
	check(not Release.blocked(FIRST_WICKWATER), "Wickwater is shut with its switch on")
	Release.gate_override = false
	check(not Release.blocked("res://scenes/screens/h2_gate_crossing_day_01.tscn"), "the gate off still blocks")


func test_save_survives_unlock() -> void:
	# A player saves on the last Prologue screen in a build that keeps Wickwater shut...
	Release.gate_override = true
	Release.use({"regions": {"prologue": true, "wickwater": false}})
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag("beat:pr_first_land")
	GameState.set_npc_flag("dark_mole", "woken")
	GameState.add_item("ice_cream_tub")
	var screen := (load(LAST_SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(5)
	screen.pip.arrive_at(Vector2(960, 800), Vector2.UP)
	check(SaveGame.save(1, screen), "the save wasn't written")
	var way_on: String = (screen.get_node("Exits/top") as ScreenExit).to_screen
	check(Release.blocked(way_on), "the way on isn't blocked before the unlock")
	screen.queue_free()
	await frames(2)
	# ...then a new build opens Wickwater. Nothing about the switch is in the save, so it loads as it was.
	Release.use({"regions": {"prologue": true, "wickwater": true}})
	GameState.reset()
	check(SaveGame.restore(1) == LAST_SCREEN, "the old save doesn't load after the unlock")
	check(GameState.get_flag(Prologue.FLAG) == true, "the Prologue flag was lost")
	check(GameState.get_flag("beat:pr_first_land") == true, "a played scene was lost")
	check(GameState.get_npc_flag("dark_mole", "woken") == true, "the woken mole was lost")
	check(GameState.item_count("ice_cream_tub") == 1, "an item was lost")
	check(not Release.blocked(way_on), "the way on is still shut after the unlock")
	var raw := FileAccess.get_file_as_string(SaveGame.path(1))
	check(not raw.contains("release") and not raw.contains("regions"), "the save carries release state")


func test_prologue_scenes_have_lines_and_screens() -> void:
	var f := FileAccess.open(Prologue.MAP, FileAccess.READ)
	check(f != null, "no prologue map")
	var seen := 0
	while f != null and not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split("|")
		var id := parts[0].strip_edges()
		var screen := "res://scenes/screens/%s.tscn" % parts[1].strip_edges()
		check(ResourceLoader.exists(screen), "%s plays on %s, which doesn't exist" % [id, screen])
		check(not DialogueBox.load_conversation(id, Prologue.LINES).is_empty(), "%s has no lines" % id)
		seen += 1
	check(seen >= 9, "only %d Prologue scenes" % seen)
	for id in ["mole_hypnotised", "mole_hypnotised_fix", "mole_wakes", "mole_awake", "end_card"]:
		check(not DialogueBox.load_conversation(id, Prologue.LINES).is_empty(), "%s has no lines" % id)


func test_last_screen_gates_the_way_on() -> void:
	var screen := (load(LAST_SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(3)
	var mole := screen.get_node("World/Mole") as Villager
	check(mole.hypnotised, "the mole isn't hypnotised")
	check(mole.lines_file == Prologue.LINES, "the mole reads the wrong lines")
	check(mole.get_node(mole.guards) == screen.get_node("Exits/top"), "the mole guards the wrong exit")
	screen.queue_free()
	await frames(2)


func test_fakeout_plays_through() -> void:
	# The opening runs start to end on its own (autoplay, short waits) and says it is finished.
	var scene := (load("res://scenes/fakeout.tscn") as PackedScene).instantiate() as Fakeout
	scene.autoplay = true
	scene.fast = true
	add_child(scene)
	var done := [false]
	scene.finished.connect(func() -> void: done[0] = true)
	var waited := 0
	while not done[0] and waited < 1800:
		await frames(1)
		waited += 1
	check(done[0], "the fakeout didn't finish in %d frames" % waited)
	scene.queue_free()
	await frames(2)


func test_fakeout_lines_exist() -> void:
	for id in ["fk_recap", "fk_title", "fk_room1", "fk_room1_wrong", "fk_room2", "fk_room2_wrong", "fk_room3",
			"fk_blow_stall", "fk_blow_fixed"]:
		check(not DialogueBox.load_conversation(id, Fakeout.LINES).is_empty(), "%s has no lines" % id)
