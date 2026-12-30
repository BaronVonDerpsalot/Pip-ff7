extends SmokeTest
## Quest log, npc flags and the wake-the-villagers tracker: quests start and move on from the run's checks,
## counting steps count, finishing one quest can start another, it all survives a save and a load, and every
## hypnotised villager on a screen is on the tracker's list in lines/quests.txt.

const SAMPLE := "res://tests/quests_sample.txt"


func _enter_tree() -> void:
	QuestLog.file = SAMPLE
	QuestLog.reread()
	SaveGame.folder = "user://test_saves/"
	SaveGame.autosave_enabled = false


func _exit_tree() -> void:
	QuestLog.file = "res://lines/quests.txt"
	QuestLog.reread()
	SaveGame.clear_all()
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	SaveGame.autosave_enabled = true
	GameState.reset()


func test_quests_move_on() -> void:
	GameState.reset()
	var started: Array[String] = []
	var log_started := func(id: String) -> void: started.append(id)
	QuestLog.events.started.connect(log_started)
	check(QuestLog.active_quests().is_empty(), "a new game has quests under way")
	GameState.set_npc_flag("mole", "met")
	check(QuestLog.is_active("wake_the_mole"), "meeting the mole didn't start his quest")
	check(started == ["wake_the_mole"], "started signals: %s" % [started])
	check(QuestLog.current_step("wake_the_mole")["id"] == "wake", "the optional step counts as current")
	GameState.set_npc_flag("mole", "woken")
	check(QuestLog.is_done("wake_the_mole"), "waking the mole didn't finish his quest (the ask step is optional)")
	check(VillagerTracker.woken_count("Marsh") == 1 and VillagerTracker.total() == 3, "tracker counts: %d of %d"
			% [VillagerTracker.woken_count(), VillagerTracker.total()])

	check(QuestLog.start("lost_tadpoles"), "couldn't start the tadpoles")
	GameState.set_flag("tadpoles_found", 2)
	check(QuestLog.step_progress("lost_tadpoles", "find") == Vector2i(2, 3), "tadpole progress is %s"
			% QuestLog.step_progress("lost_tadpoles", "find"))
	check(not QuestLog.is_step_done("lost_tadpoles", "find"), "two tadpoles finished the step")
	GameState.set_flag("tadpoles_found", 3)
	GameState.set_flag("tadpoles_found", 0)
	check(QuestLog.is_step_done("lost_tadpoles", "find"), "a done step didn't stay done")
	GameState.set_npc_flag("bulratha", "talked", 1)
	check(QuestLog.is_done("lost_tadpoles"), "tadpoles not done")
	check(QuestLog.is_active("tune_the_band"), "finishing the tadpoles didn't start the band")
	GameState.add_item("band_part", 3)
	check(QuestLog.is_step_done("tune_the_band", "parts"), "three parts didn't tick the step")
	check(QuestLog.is_active("tune_the_band"), "a step with no check finished by itself")
	QuestLog.complete_step("tune_the_band", "tune")
	check(QuestLog.is_done("tune_the_band"), "complete_step didn't finish the band")
	check(QuestLog.done_quests()[0] == "tune_the_band", "the newest finished quest isn't first")

	QuestLog.start("wake_visitors")
	GameState.set_npc_flag("frog_drummer", "woken")
	check(QuestLog.step_progress("wake_visitors", "all") == Vector2i(1, 2), "village progress is %s"
			% QuestLog.step_progress("wake_visitors", "all"))
	GameState.set_npc_flag("visitor_a", "woken")
	check(QuestLog.is_done("wake_visitors"), "waking the village didn't finish its quest")
	check(not QuestLog.start("no_such_quest"), "started a quest that doesn't exist")
	QuestLog.events.started.disconnect(log_started)


func test_save_and_load() -> void:
	GameState.reset()
	GameState.set_npc_flag("mole", "met")
	GameState.set_npc_flag("mole", "talked", 2)
	QuestLog.start("lost_tadpoles")
	GameState.set_flag("tadpoles_found", 3)
	var data := GameState.to_dict()
	GameState.reset()
	check(QuestLog.active_quests().is_empty(), "reset kept quests")
	check(GameState.get_npc_flag("mole", "talked", 0) == 0, "reset kept npc flags")
	var started := [0]
	var count := func(_id: String) -> void: started[0] += 1
	QuestLog.events.started.connect(count)
	GameState.from_dict(data)
	QuestLog.events.started.disconnect(count)
	check(started[0] == 0, "loading sent started signals")
	check(QuestLog.is_active("wake_the_mole") and QuestLog.is_active("lost_tadpoles"), "quests not loaded: %s"
			% [QuestLog.active_quests()])
	check(QuestLog.is_step_done("wake_the_mole", "ask"), "a done step wasn't loaded")
	check(QuestLog.is_step_done("lost_tadpoles", "find"), "the tadpole step wasn't loaded")
	check(int(GameState.get_npc_flag("mole", "talked", 0)) == 2, "npc flag not loaded")
	# An older save without npc flags or quests still loads, and its woken villagers still count.
	GameState.from_dict({"woken": ["res://scenes/screens/marsh.tscn:Mole"]})
	check(VillagerTracker.is_woken("mole"), "an old save's woken mole doesn't count")
	check(QuestLog.active_quests().is_empty(), "an old save has quests")


func test_view_draws() -> void:
	GameState.reset()
	GameState.set_npc_flag("mole", "met")
	QuestLog.start("lost_tadpoles")
	var view := QuestLogView.new()
	view.size = Vector2(1500, 820)
	add_child(view)
	await frames(2)
	check(view.shown.size() == 2, "the view lists %d quests" % view.shown.size())
	view.move(1)
	check(view.chosen == 1, "move didn't move")
	GameState.set_npc_flag("mole", "woken")
	await frames(1)
	check(view.shown[0] == "lost_tadpoles", "the view didn't redraw when the mole quest finished")
	view.queue_free()


func test_real_quests_file() -> void:
	QuestLog.file = "res://lines/quests.txt"
	QuestLog.reread()
	check(not QuestLog.quests().is_empty(), "lines/quests.txt has no quests")
	var listed := {}
	for v in QuestLog.villager_roster():
		listed["%s:%s" % [v["screen"], v["node"]]] = true
		check(ResourceLoader.exists(v["screen"]), "tracker lists %s on a screen that doesn't exist" % v["npc"])
	for q in QuestLog.quests():
		for check_text: String in [q["starts"]] + q["steps"].map(func(s: Dictionary) -> String: return s["check"]):
			if check_text != "":
				var kind := check_text.split(":")[0]
				check(kind in ["flag", "item", "met", "talked", "woken", "npc", "visited", "quest", "wake_all", "ch", "town"],
						"quest %s has an unknown check %s" % [q["id"], check_text])
	# The mole stands on a screen the game no longer leads to: out of the count until he is awake (old saves).
	GameState.reset()
	check(VillagerTracker.total() == QuestLog.villager_roster().size() - 1, "the mole nobody can reach is counted")
	GameState.set_npc_flag("mole", "woken")
	check(VillagerTracker.total() == QuestLog.villager_roster().size(), "a woken mole isn't counted")
	GameState.reset()
	# Every hypnotised villager placed on a screen is on the tracker's list.
	var node_re := RegEx.create_from_string('\\[node name="([^"]+)"[^\\]]*\\]((?:\\n(?!\\[)[^\\n]*)*)')
	for f in DirAccess.get_files_at("res://scenes/screens/"):
		if not f.ends_with(".tscn"):
			continue
		var path := "res://scenes/screens/" + f
		for m in node_re.search_all(FileAccess.get_file_as_string(path)):
			if "hypnotised = true" in m.get_string(2):
				check(listed.has("%s:%s" % [path, m.get_string(1)]),
						"%s's hypnotised %s isn't in lines/quests.txt's @villagers" % [path, m.get_string(1)])
	QuestLog.file = SAMPLE
	QuestLog.reread()
