extends SmokeTest
## The story spine (lines/story.txt): the real file agrees with the quests and cutscenes and plays through, and the
## rules hold on a small sample: a pair opens the next when either is done, a prep pair needs both, a main quest can't
## start before its chapter, a leftover main quest drops to side, the giver's "not now" plays early, save and load.


func _enter_tree() -> void:
	QuestLog.file = "res://tests/story_sample_quests.txt"
	QuestLog.reread()
	StorySpine.file = "res://tests/story_sample.txt"
	StorySpine.reread()


func _exit_tree() -> void:
	QuestLog.file = "res://lines/quests.txt"
	QuestLog.reread()
	StorySpine.file = "res://lines/story.txt"
	StorySpine.reread()
	GameState.reset()


func test_sample_rules() -> void:
	GameState.reset()
	check(StorySpine.is_open("one") and not StorySpine.is_open("two"), "a new game: chapter one open, two closed")
	GameState.set_flag("pa_go")
	check(not QuestLog.is_active("prep_a"), "a main quest started before its chapter opened")
	check(not QuestLog.start("prep_a"), "start() let a quest in a closed chapter begin")
	check(QuestLog.is_active("pair_a") or QuestLog.start("pair_a"), "chapter one's quest wouldn't start")
	QuestLog.start("pair_b")
	check(not StorySpine.is_open("two"), "chapter two opened before chapter one was done")
	GameState.set_flag("b_go")
	check(StorySpine.is_done("one") and StorySpine.is_open("two"), "finishing either quest should open the next chapter")
	check(QuestLog.is_active("pair_a") and StorySpine.kind_of(QuestLog.quest("pair_a")) == "side",
			"the leftover main quest should drop to side")
	check(StorySpine.kind_of(QuestLog.quest("pair_b")) == "side" and StorySpine.kind_of(QuestLog.quest("prep_a")) == "main",
			"kinds after chapter one: pair_b %s, prep_a %s" % [StorySpine.kind_of(QuestLog.quest("pair_b")), StorySpine.kind_of(QuestLog.quest("prep_a"))])
	QuestLog.start("prep_a")
	QuestLog.start("prep_b")
	GameState.set_flag("pa_go")
	check(not StorySpine.is_done("two"), "the prep pair finished with only one quest done")
	check(not StorySpine.is_open("three"), "chapter three opened before the prep pair was done")
	GameState.set_flag("pb_go")
	check(StorySpine.is_done("two") and StorySpine.is_open("three"), "both prep quests done should open chapter three")
	check(not StorySpine.is_done("three"), "chapter three finished without its flag")
	var saved := GameState.to_dict()
	GameState.reset()
	check(not StorySpine.is_open("two"), "a new game kept chapter two")
	GameState.from_dict(saved)
	check(StorySpine.is_open("three") and StorySpine.is_done("two"), "chapters were lost on save and load")
	GameState.reset()  # a jump leaves quests alone, so a run whose quests are done would move straight on
	StorySpine.jump("two")
	check(StorySpine.is_done("one") and StorySpine.is_open("two") and not StorySpine.is_done("two") and not StorySpine.is_open("three"),
			"jump to chapter two left the wrong flags")
	check(StorySpine.held_time() == "", "no chapter holds the clock here")
	check(QuestLog.passes("!ch:three") and QuestLog.passes("ch:two") and not QuestLog.passes("ch:three_done"), "ch: checks")


func test_real_spine_probe() -> void:
	StorySpine.file = "res://lines/story.txt"
	QuestLog.file = "res://lines/quests.txt"
	StorySpine.reread()
	QuestLog.reread()
	var bad := StorySpine.probe()
	for b in bad:
		fail("spine: " + b)
	check(bad.is_empty(), "the real spine probe has problems")
	# the giver says "not now" before the tutorial chapter opens, and hello after
	GameState.reset()
	var def: Dictionary = {}
	for b in Story3D.read_blocks():
		if b["id"] == "her_moistness_bulratha":
			def = b
	check(not def.is_empty(), "Bulratha's story block is missing")
	check(Story3D.pick_talk(def)[0].begins_with("wk_bulratha_not_now"), "Bulratha should say not now before her chapter: %s" % [Story3D.pick_talk(def)])
	GameState.flags["ch:wk_arrive"] = true
	StorySpine.jump("wk_tutorial")
	check(Story3D.pick_talk(def)[0].begins_with("wk_bulratha_hello"), "Bulratha should greet Pip once her chapter is open: %s" % [Story3D.pick_talk(def)])
	GameState.reset()
	StorySpine.file = "res://tests/story_sample.txt"
	QuestLog.file = "res://tests/story_sample_quests.txt"
	StorySpine.reread()
	QuestLog.reread()
