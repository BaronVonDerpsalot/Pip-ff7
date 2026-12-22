extends SmokeTest
## The release switch (Release, release.json) and the Prologue (Prologue, lines/prologue*.txt): which screens a
## build keeps shut, that a save made before a region was unlocked still loads and walks on after it, and that
## every Prologue scene has its lines and its screen.

const LAST_SCREEN := "res://scenes/screens/m1_light_in_mist_morning_01.tscn"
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


func test_far_road_ends_on_the_ending() -> void:
	GameState.reset()
	check(Release.or_ending(Release.END_CARD) == Release.END_CARD, "the ending shows before the finale")
	GameState.set_flag("wickwater_done")
	check(Release.or_ending(Release.END_CARD) == Release.ENDING, "the finale is over but the plain end card still shows")
	check(Release.or_ending(FIRST_WICKWATER) == FIRST_WICKWATER, "another screen was sent to the ending")
	check(ResourceLoader.exists(Release.ENDING), "no ending scene")
	GameState.reset()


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


## The Windows builds' own switch (the `christmas` block in release.json).
func test_christmas_builds() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Release.FILE))
	Release.gate_override = true
	Release.use(Release.for_christmas(data))
	check(not Release.blocked("res://scenes/wickwater_3d.tscn"), "Christmas: Wickwater is shut")
	check(not Release.blocked(LAST_SCREEN), "Christmas: the last Prologue screen is shut")
	check(Release.blocked("res://scenes/screens/m1_camp_dawn_01.tscn"), "Christmas: the long marsh route is open")
	for id: String in ["r12_leave_morning_01", "h2_gate_crossing_day_01", "h3_garden_square_day_01"]:
		check(Release.blocked("res://scenes/screens/%s.tscn" % id), "Christmas: %s is open" % id)


func test_save_survives_unlock() -> void:
	# A player saves on the last Prologue screen in a build that keeps Wickwater shut...
	Release.gate_override = true
	Release.use({"regions": {"prologue": true, "wickwater": false}})
	GameState.reset()
	GameState.set_flag(Prologue.FLAG)
	GameState.set_flag("beat:pr_first_land")
	GameState.set_npc_flag("frog_drummer", "woken")
	GameState.add_item("ice_cream_tub")
	var screen := (load(LAST_SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(5)
	screen.pip.arrive_at(Vector2(960, 800), Vector2.UP)
	check(SaveGame.save(1, screen), "the save wasn't written")
	screen.queue_free()
	await frames(2)
	# ...then a new build opens Wickwater. Nothing about the switch is in the save, so it loads as it was.
	Release.use({"regions": {"prologue": true, "wickwater": true}})
	GameState.reset()
	check(SaveGame.restore(1) == LAST_SCREEN, "the old save doesn't load after the unlock")
	check(GameState.get_flag(Prologue.FLAG) == true, "the Prologue flag was lost")
	check(GameState.get_flag("beat:pr_first_land") == true, "a played scene was lost")
	check(GameState.get_npc_flag("frog_drummer", "woken") == true, "the woken drummer was lost")
	check(GameState.item_count("ice_cream_tub") == 1, "an item was lost")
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
		var spoken := Cutscene.load_script(id, Prologue.LINES).filter(func(step: Dictionary) -> bool: return step.verb == "line")
		check(not spoken.is_empty(), "%s has no lines" % id)
		seen += 1
	check(seen >= 5, "only %d Prologue scenes" % seen)
	for id in ["frog_hypnotised", "frog_hypnotised_again", "frog_wakes", "frog_awake", "end_card", "hint_fart"]:
		check(not DialogueBox.load_conversation(id, Prologue.LINES).is_empty(), "%s has no lines" % id)


func test_marsh_story_order_and_drummer() -> void:
	# THE-214: the marsh plays in the tight order, the drummer (not the mole) holds the pool's exit, and the squirrel
	# flight leaves the last screen's exit open.
	var order: Array[String] = []
	var f := FileAccess.open(Prologue.MAP, FileAccess.READ)
	while f != null and not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line != "" and not line.begins_with("#"):
			order.append(line.split("|")[0].strip_edges())
	var want := ["pr_first_land", "pr_first_puddle", "pr_first_tub", "pr_fairy_and_frog", "pr_firefly_arrives",
		"pr_spread_the_light", "pr_whos_her", "pr_squirrels_run", "pr_after_the_squirrel"]
	check(order == want, "the marsh plays in the wrong order: %s" % [order])
	check(Prologue.extra("pr_first_tub", "give:") == "ice_cream_tub", "the first tub gives no tub")
	check(Prologue.extra("pr_firefly_arrives", "after:woken:") == "frog_drummer", "Firefly doesn't wait for the drummer")
	check(not Cutscene.load_script(Prologue.extra("pr_squirrels_run", "flight:")).is_empty(), "no squirrel flight steps")
	var asks_her := false
	for step in Cutscene.load_script("pr_whos_her", Prologue.LINES):
		asks_her = asks_her or (step.verb == "line" and step.speaker == "Firefly" and "Who's her?" in step.text)
	check(asks_her, "Firefly never asks \"Who's her?\"")
	var pool := (load("res://scenes/screens/m1_lilypad_pool_morning_01.tscn") as PackedScene).instantiate() as Screen
	add_child(pool)
	await frames(3)
	var drummer := pool.get_node("World/FrogDrummer") as Villager
	check(drummer.hypnotised, "the drummer isn't hypnotised")
	check(drummer.lines_file == Prologue.LINES, "the drummer reads the wrong lines")
	check(drummer.get_node(drummer.guards) == pool.get_node("Exits/top_85"), "the drummer guards the wrong exit")
	check(not (pool.get_node("Exits/top_85") as ScreenExit).open, "the pool's exit is open while the drummer drums")
	check(pool.get_node_or_null("World/Mistle") != null, "no Mistle at the pool")
	check(pool.is_walkable(drummer.aside_at), "the drummer's aside spot %s isn't walkable" % [drummer.aside_at])
	pool.queue_free()
	await frames(2)
	var mist := (load(LAST_SCREEN) as PackedScene).instantiate() as Screen
	add_child(mist)
	await frames(3)
	check(mist.get_node_or_null("World/Mole") == null, "the mole is still on the last screen")
	check((mist.get_node("Exits/top") as ScreenExit).open, "the last screen's exit is shut")
	mist.queue_free()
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
	for id in ["fk_title", "fk_room1", "fk_room1_wrong", "fk_room2", "fk_room2_wrong", "fk_room3",
			"fk_room3_wrong", "fk_room4", "fk_room4_wrong", "fk_room5", "fk_room5_wrong", "fk_room6", "fk_blow_stall",
			"fk_blow_fixed"]:
		check(not DialogueBox.load_conversation(id, Fakeout.LINES).is_empty(), "%s has no lines" % id)
