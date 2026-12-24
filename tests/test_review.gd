extends SmokeTest
## The review list (ReviewList, data/review/): every item points somewhere real, verdicts are remembered, and a
## jump never touches the real run or its saves.

const STORE := "user://test_review/"
const REAL := "user://test_saves_review/"


func _enter_tree() -> void:
	ReviewList.store = ProjectSettings.globalize_path(STORE)
	SaveGame.folder = REAL


func _exit_tree() -> void:
	ReviewList.store = ""
	var dir := DirAccess.open(STORE)
	if dir != null:
		for file in dir.get_files():
			dir.remove(file)
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	GameState.reset()


func test_items_point_somewhere_real() -> void:
	var chapters := StorySpine.chapters().map(func(c: Dictionary) -> String: return c["id"])
	var items := ReviewList.items()
	check(not items.is_empty(), "no review items found")
	for it in items:
		var id: String = it["id"]
		check(it.get("title", "") != "" and not (it.get("look", []) as Array).is_empty(), "%s: no title or look" % id)
		var j: Dictionary = it.get("jump", {})
		if j.has("game"):
			check(MinigameSpots.minigames().has(j["game"]), "%s: no minigame %s" % [id, j["game"]])
		else:
			check(ResourceLoader.exists(j.get("scene", ReviewList.WORLD)), "%s: no scene" % id)
		if j.has("chapter"):
			check(j["chapter"] in chapters, "%s: no chapter %s" % [id, j["chapter"]])


## The user reads the number out on a call, so every item has one of its own that never changes.
func test_every_item_has_its_own_number() -> void:
	var seen := {}
	for it in ReviewList.items():
		var no := int(it.get("no", 0))
		check(no > 0, "%s: no \"no\" number (take one more than the highest)" % it["id"])
		check(not seen.has(no), "%s: number %d is taken by %s" % [it["id"], no, seen.get(no, "")])
		seen[no] = it["id"]


func test_every_item_says_who_judges_it() -> void:
	for it in ReviewList.items():
		check(it.get("who", "") in ReviewList.GROUPS, "%s: \"who\" is not one of %s" % [it["id"], ReviewList.GROUPS])
	var last := 0
	var order: Array[String] = ["first"]
	order.append_array(ReviewList.GROUPS)
	var place := 0
	for it in ReviewList.pending():
		var at := order.find(ReviewList.group_of(it))
		if it.has("first"):
			check(int(it["first"]) >= place, "%s: the opening hour isn't in play order" % it["id"])
			place = int(it["first"])
		check(at >= last, "%s: the list isn't a group at a time" % it["id"])
		last = at


func test_verdicts_are_remembered() -> void:
	var items := ReviewList.items()
	var first := items[0]
	var second := items[1]
	var before := ReviewList.pending().size()
	ReviewList.record(first, "good")
	ReviewList.record(second, "skip")
	var left := ReviewList.pending()
	check(left.size() == before - 1, "a good verdict didn't take its item off the list")
	check(left[-1]["id"] == second["id"], "a skipped item didn't go to the bottom")
	var again := first.duplicate()
	again["rev"] = 2
	check(ReviewList.verdict_of(again, ReviewList.results()) == "", "a new rev didn't ask again")
	check(FileAccess.get_file_as_string(STORE + "results.md").contains(first["id"]), "results.md doesn't name the item")


func test_jump_keeps_the_real_run() -> void:
	GameState.reset()
	GameState.set_flag("real_run_marker")
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	list._keep()
	SaveGame.new_game()
	ReviewList._set_up({"chapter": "wk_tutorial", "flags": {"tadpoles_asked": true}})
	check(SaveGame.folder == ReviewList.SANDBOX, "saves aren't sent to the sandbox")
	check(GameState.get_flag("tadpoles_asked") and not GameState.get_flag("real_run_marker"), "the scratch run isn't set up")
	ReviewList.on_title()
	check(SaveGame.folder == REAL, "the real save folder didn't come back")
	check(GameState.get_flag("real_run_marker") and not GameState.get_flag("tadpoles_asked"), "the real run didn't come back")


## Picking an item makes its quest the one the strip, the trail and the marks follow (LPR-07, LPR-08: the post-runner's
## letter stayed the thing to do whatever was picked).
func test_jump_follows_the_items_own_quest() -> void:
	GameState.reset()
	ReviewList.install(get_tree())
	ReviewList.current()._keep()
	var followed := 0
	var map := WorldMapData.from_file("res://data/districts/wickwater.json")
	for it in ReviewList.items():
		var j: Dictionary = it.get("jump", {})
		var quests := ReviewList._quests_of(j)
		for q: String in quests:
			check(not QuestLog.quest(q).is_empty(), "%s is about a quest that doesn't exist: %s" % [it["id"], q])
		if not j.has("chapter"):
			continue
		SaveGame.new_game()
		ReviewList._set_up(j)
		QuestLog.refresh(true)
		if j["chapter"] != "wk_arrive":
			check(not QuestLog.is_active("owls_letter"), "%s: the letter chase is still under way" % it["id"])
		if quests.is_empty():
			continue
		followed += 1
		check(QuestNudge.now()["quest"] == quests[0], "%s: the guide follows %s, not %s" % [it["id"], QuestNudge.now()["quest"], quests[0]])
		var marks := map.quest_markers().filter(func(m: Dictionary) -> bool: return m["quest"] == quests[0])
		check(not marks.is_empty(), "%s: nothing on the map says where %s goes next" % [it["id"], quests[0]])
	check(followed >= 5, "only %d items name their quest" % followed)
	ReviewList.on_title()
	check(QuestNudge.focus.is_empty(), "the real run still follows a review item's quest")


## Whatever he reviews in the town, the marks point at the thing to see: never at the chapter's own quest instead (LPR-41:
## he couldn't find the Organ's pool). Places come one after another, and the last keeps its mark.
func test_every_town_item_points_at_its_thing() -> void:
	var map := WorldMapData.from_file("res://data/districts/wickwater.json")
	for it in ReviewList.items():
		var j: Dictionary = it.get("jump", {})
		if String(j.get("scene", ReviewList.WORLD)) != ReviewList.WORLD:
			continue
		SaveGame.folder = "user://test_review_saves/"
		SaveGame.new_game()
		ReviewList._set_up(j)
		for i in maxi(1, QuestNudge.sights.size()):
			var now := QuestNudge.now()
			var about: bool = now["quest"] in ([QuestNudge.PEOPLE, QuestNudge.SIGHT] + ReviewList._quests_of(j))
			check(about, "%s: the guide follows %s" % [it["id"], now["quest"]])
			var marks := map.quest_markers().filter(func(m: Dictionary) -> bool: return m["quest"] == now["quest"])
			check(not marks.is_empty(), "%s: nothing to follow for '%s'" % [it["id"], now["log"]])
			QuestNudge.at_sight(0.0)
	QuestNudge.look_at([])
	QuestNudge.focus.clear()
	QuestNudge.people = {}
	GameState.reset()
	check(map.quest_markers().all(func(m: Dictionary) -> bool: return m["quest"] != QuestNudge.SIGHT), "a place to look at is marked in normal play")


## The people an item is about are real, each has a mark until Pip has met them, and normal play has none (LPR-35: "I have
## no idea which of the characters are the people that I should be speaking to").
func test_people_to_meet_are_marked() -> void:
	var map := WorldMapData.from_file("res://data/districts/wickwater.json")
	var story := FileAccess.get_file_as_string("res://lines/story_3d.txt")
	var marked := func() -> Array:
		return map.quest_markers().filter(func(m: Dictionary) -> bool: return m["quest"] == QuestNudge.PEOPLE)
	for it in ReviewList.items():
		var people: Dictionary = (it.get("jump", {}) as Dictionary).get("people", {})
		if people.is_empty():
			continue
		GameState.reset()
		ReviewList._set_up(it["jump"])
		check((marked.call() as Array).size() == people.size(), "%s: not everybody has a mark" % it["id"])
		for id: String in people:
			var at := story.find("== npc %s\n" % id)
			check(at >= 0, "%s: nobody called %s" % [it["id"], id])
			check((story.substr(at) + "\n\n").get_slice("\n\n", 0).contains("sets: %s" % people[id]), "%s: %s doesn't set %s" % [it["id"], id, people[id]])
			check(QuestNudge.now()["quest"] == QuestNudge.PEOPLE, "%s: the people aren't the thing to do" % it["id"])
			GameState.set_flag(people[id])
		check((marked.call() as Array).is_empty() and not QuestNudge.following(), "%s: a mark stayed after everybody was met" % it["id"])
	QuestNudge.people = {}
	GameState.reset()
	check((marked.call() as Array).is_empty(), "people are marked in normal play")
