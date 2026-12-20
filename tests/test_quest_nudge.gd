extends SmokeTest
## "What now" nudges: the line follows the current chapter's main quest and its current step, comes from the nudge file
## when it has a line and is made from the quest's own text when not, the empty chapter and the default work, and the
## real lines/nudges.txt only names quests that exist.

func _enter_tree() -> void:
	QuestLog.file = "res://tests/story_sample_quests.txt"
	QuestLog.reread()
	StorySpine.file = "res://tests/story_sample.txt"
	StorySpine.reread()
	QuestNudge.file = "res://tests/nudges_sample.txt"
	QuestNudge.reread()


func _exit_tree() -> void:
	QuestLog.file = "res://lines/quests.txt"
	QuestLog.reread()
	StorySpine.file = "res://lines/story.txt"
	StorySpine.reread()
	QuestNudge.file = "res://lines/nudges.txt"
	QuestNudge.reread()
	GameState.reset()


func test_nudge_follows_the_run() -> void:
	GameState.reset()
	var n := QuestNudge.now()
	check(n["quest"] == "pair_a", "first live main quest expected, got '%s'" % n["quest"])
	check(n["log"] == "Find Alder on the Green.", "start line from the file with fields filled: '%s'" % n["log"])
	check(n["firefly"] == "I think Alder in the Green could use a hand, Pip.",
			"firefly line made from the giver: '%s'" % n["firefly"])
	QuestLog.start("pair_a")
	n = QuestNudge.now()
	check(n["log"] == "Go and do it, said the file.", "step line from the file: '%s'" % n["log"])
	check(n["firefly"] == "go", "no firefly line for the step: the step text is used, got '%s'" % n["firefly"])
	GameState.set_flag("a_go")  # the pair's other quest is still not started, so the chapter is still open
	GameState.set_flag("b_go")
	n = QuestNudge.now()
	check(n["quest"] == "prep_a", "the next chapter's quest after chapter one, got '%s'" % n["quest"])
	check(n["log"].begins_with("Find "), "an unmentioned quest gets a made line: '%s'" % n["log"])


func test_empty_chapter_and_default() -> void:
	GameState.reset()
	GameState.set_flag("ch:one_done")
	GameState.set_flag("ch:two")
	GameState.set_flag("ch:two_done")
	GameState.set_flag("ch:three")
	check(QuestNudge.log_line() == "Chapter three is empty.", "chapter entry: '%s'" % QuestNudge.log_line())
	check(QuestNudge.firefly_line() == "Have a wander.", "default for firefly: '%s'" % QuestNudge.firefly_line())


func test_real_file_names_real_quests() -> void:
	QuestLog.file = "res://lines/quests.txt"
	QuestLog.reread()
	QuestNudge.file = "res://lines/nudges.txt"
	QuestNudge.reread()
	var f := FileAccess.open("res://lines/nudges.txt", FileAccess.READ)
	check(f != null, "lines/nudges.txt is missing")
	while f != null and not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.begins_with("== ") and not line.begins_with("== ch:") and line != "== default":
			var id := line.trim_prefix("== ")
			check(not QuestLog.quest(id).is_empty(), "nudges.txt names a quest that isn't in quests.txt: %s" % id)
	QuestLog.file = "res://tests/story_sample_quests.txt"
	QuestLog.reread()
	QuestNudge.file = "res://tests/nudges_sample.txt"
	QuestNudge.reread()
