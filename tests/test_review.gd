extends SmokeTest
## The review list (ReviewList, data/review/): every item points somewhere real, verdicts are remembered, and a
## jump never touches the real run or its saves.

const STORE := "user://test_review/"
const REAL := "user://test_saves_review/"


func _enter_tree() -> void:
	ReviewList.show_parked = true
	ReviewList.store = ProjectSettings.globalize_path(STORE)
	SaveGame.folder = REAL


func _exit_tree() -> void:
	ReviewList.show_parked = false
	ReviewList.store = ""
	var dir := DirAccess.open(STORE)
	if dir != null:
		for file in dir.get_files():
			dir.remove(file)
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	GameState.reset()


func test_the_review_copy_is_a_players_run() -> void:
	check(RendererRelaunch.players_run(PackedStringArray([ReviewList.ARG])), "the Review launcher's argument doesn't make it a probe, so it saves")
	check(not RendererRelaunch.players_run(PackedStringArray(["--check"])), "a check is still a probe")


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


## "needs" names a state the list knows, and the state really is written into what the jump sets up.
func test_what_an_item_needs_can_be_set() -> void:
	for it in ReviewList.items(true):
		var j: Dictionary = it.get("jump", {})
		for need: String in j.get("needs", []):
			check(ReviewList.STATES.has(need), "%s: nothing called \"%s\" (ReviewList.STATES)" % [it["id"], need])
	var set_up := ReviewList.with_needs({"needs": ["cousins_met", "tad_home"], "flags": {"tad_measured": false}})
	var heard: Dictionary = set_up["towns"]["divide"]["heard"]
	check(heard.has("dv_duchess") and heard.has("dv_tad_measure") and heard.has("dv_arrive"), "needs: %s" % [heard.keys()])
	check(set_up["district"] == "divide" and set_up["flags"]["tad_measured"] == false, "needs: an item keeps its own flags")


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


## Every pending item is at exactly one stop, the stops run by number, and a stop an item names exists.
func test_items_are_gathered_by_stop() -> void:
	for it in ReviewList.items():
		if it.has("stop"):
			check(ReviewList.STOPS.has(it["stop"]), "%s: no stop '%s' (ReviewList.STOPS)" % [it["id"], it["stop"]])
	var pending := ReviewList.pending()
	var seen := {}
	var last := -1
	for group in ReviewList.stops():
		var at := ReviewList.spot_no(group["id"])
		check(at > last, "the stop %s is out of order" % group["id"])
		last = at
		for it: Dictionary in group["items"]:
			check(not seen.has(it["id"]), "%s is at two stops" % it["id"])
			seen[it["id"]] = true
	check(seen.size() == pending.size(), "%d items are at no stop" % (pending.size() - seen.size()))
	var codes := {}
	for it in ReviewList.items():
		check(not codes.has(ReviewList.code(it)), "two items are %s" % ReviewList.code(it))
		codes[ReviewList.code(it)] = true
	var numbers := ReviewList.SPOT_NO.values()
	for id in ReviewList.STOPS:
		check(ReviewList.SPOT_NO.has(id) and numbers.count(ReviewList.SPOT_NO[id]) == 1, "the spot %s has no number of its own" % id)
	for it in ReviewList.items(true):
		check(int(it["no"]) < 500, "%s: an item number has reached the spot numbers" % it["id"])
	var here := {"chapter": "wk_arrive", "flags": {"lm_welcomed": true}, "at": [0, 0]}
	check(ReviewList.covered({"chapter": "wk_arrive", "at": [10, 0]}, here), "a near item with less set up isn't here")
	check(not ReviewList.covered({"chapter": "wk_arrive", "at": [200, 0]}, here), "a far item is here")
	check(not ReviewList.covered({"chapter": "wk_road", "at": [0, 0]}, here), "another chapter's item is here")
	check(not ReviewList.covered({"chapter": "wk_arrive", "flags": {"festival_over": true}, "at": [0, 0]}, here), "an item needing a flag is here")


## Every teleport row comes from a word in the item's own lines, and "make" is one the list can set off.
func test_places_and_things_to_set_off() -> void:
	var seen := 0
	for it in ReviewList.items(true):
		check(String(it.get("make", "")) in ["", "rain", "clock"], "%s: nothing sets off '%s'" % [it["id"], it.get("make", "")])
		seen += ReviewList.places_in(it).size()
	check(seen > 20, "only %d places to teleport to" % seen)
	var land := {"jump": {"scene": ReviewList.DIVIDE}, "look": ["Run up Lookout Climb.", "Go through the cave to the waterfall."]}
	var says := ReviewList.places_in(land).map(func(p: Dictionary) -> String: return p["say"])
	check(says == ["the lookout", "the cave mouth"], "the places of a cliff item: %s" % [says])


## Judging one of a stop's items comes back to the stop's sheet, and what isn't judged stays on the list.
func test_a_stop_is_judged_a_part_at_a_time() -> void:
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	var group: Dictionary = ReviewList.stops().filter(func(g: Dictionary) -> bool: return (g["items"] as Array).size() > 2)[0]
	var its: Array = group["items"]
	list._open_stop(group["id"])
	check(list.page == ReviewList.Page.STOP, "no sheet for the stop")
	list._pick(its[0])
	list._decide("good")
	check(list.page == ReviewList.Page.STOP and list.stop == group["id"], "a verdict didn't come back to the stop")
	check(ReviewList.stops().filter(func(g: Dictionary) -> bool: return g["id"] == group["id"])[0]["items"].size() == its.size() - 1,
			"the judged item is still waiting, or others went with it")
	list._back()
	check(list.page == ReviewList.Page.LIST, "back didn't go up to the stops")
	list._close()
	check(list.item.is_empty() and not get_tree().paused, "closing left an item in hand or the game paused")
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))  # the other tests start with nothing judged


## The list serves one part at a time, and wrapping one up copies that part and no other.
func test_parts_are_wrapped_up_on_their_own() -> void:
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))
	for it in ReviewList.items(true):
		check(String(it.get("part", "shared")) in ReviewList.PARTS, "%s: no part '%s'" % [it["id"], it.get("part", "")])
	var count := 0
	for id: String in ReviewList.PARTS:
		count += ReviewList.in_part(id).size()
	check(count == ReviewList.pending().size(), "an item is in no part, or two")
	var first := ReviewList.in_part(ReviewList.first_part())[0]
	var other := ReviewList.in_part(ReviewList.part_after(ReviewList.first_part()))[0]
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	list._show_part(ReviewList.part_of(first))
	for row: Dictionary in list._rows:
		if row.has("stop"):
			list._open_stop(row["stop"])
			check(list.part == ReviewList.part_of(first), "opening a spot of the part changed the part")
			for r: Dictionary in list._rows:
				if r.has("id"):
					var shown: Dictionary = ReviewList.items().filter(func(i: Dictionary) -> bool: return i["id"] == r["id"])[0]
					check(ReviewList.part_of(shown) == list.part, "%s is shown outside its part" % r["id"])
			break
	list._close()
	ReviewList.record(first, "good")
	ReviewList.record(other, "good")
	var text := ReviewList.copy_text(ReviewList.part_of(first))
	check(text.contains("[%s]" % first["id"]) and not text.contains("[%s]" % other["id"]), "wrapping up copied the wrong items:\n%s" % text)
	check(text.contains("PART: ") and text.contains("END: 1 of 1"), "the part's copy isn't whole:\n%s" % text)
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))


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
	again["rev"] = int(first.get("rev", 1)) + 1
	check(ReviewList.verdict_of(again, ReviewList.results()) == "", "a new rev didn't ask again")
	check(FileAccess.get_file_as_string(STORE + "results.md").contains(first["id"]), "results.md doesn't name the item")


## The phone's Vulkan try-out never tries twice after a start that died.
func test_a_vulkan_start_that_died_is_not_retried() -> void:
	check(RendererRelaunch.trial_step("asked", true) == {"back": false, "mark": "starting", "failed": false}, "a first Vulkan start is turned back")
	check(RendererRelaunch.trial_step("starting", true)["back"], "a Vulkan start that died is tried again")
	check(RendererRelaunch.trial_step("asked", false)["failed"], "a fall back to OpenGL isn't noticed")
	check(RendererRelaunch.trial_step("", true) == {"back": false, "mark": "starting", "failed": false}, "a later Vulkan start is turned back")
	check(not RendererRelaunch.trial_step("", false)["failed"], "a plain OpenGL start says Vulkan failed")


## The phone's verdicts reach the chat only as copied text, so it holds every saved one, gone or changed items too.
func test_judging_again_keeps_the_note() -> void:
	var first := ReviewList.items()[0]
	ReviewList.record(first, "work", "Looks wrong", "too dark")
	ReviewList.record(first, "skip")
	ReviewList.record(first, "good", "", "fine now")
	check(ReviewList.results()[first["id"]]["note"] == "too dark / fine now", "a changed verdict lost the note")


func test_copied_reviews_miss_nothing() -> void:
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))
	check(ReviewList.copy_text() == "", "something to copy with nothing judged")
	var first := ReviewList.items()[0]
	var changed := ReviewList.items()[1].duplicate()
	changed["rev"] = int(changed.get("rev", 1)) + 5
	ReviewList.record(first, "work", "Looks wrong", "too dark")
	ReviewList.record(changed, "good")
	ReviewList.record({"id": "long_gone", "no": 9999, "title": "An old one"}, "skip")
	var text := ReviewList.copy_text()
	var folder := ReviewList.notes_dir()
	DirAccess.make_dir_recursive_absolute(folder)
	var f := FileAccess.open(folder.path_join("2026-12-28_10-00-00-lines.jsonl"), FileAccess.WRITE)
	f.store_line(JSON.stringify({"type": "session"}))
	f.store_line(JSON.stringify({"type": "note", "about": "line", "tag": "Joke falls flat", "text": "no punch",
			"moment": {"line": {"who": "Mole", "text": "Mind the gap.", "file": "lines/x.txt", "line": 12}}}))
	f.store_string('{"type": "no')  # half a line, as a killed app leaves it
	f.close()
	text = ReviewList.copy_text()
	for want: String in ["NOTES ON LINES: 1 (1 new)",
			'Mole: "Mind the gap." | Joke falls flat | words: "no punch" | lines/x.txt:12 | 2026-12-28', "END: 4 of 4"]:
		check(text.contains(want), "the copy lacks %s:\n%s" % [want, text])
	FileAccess.open(ReviewList.store.path_join("copied_notes.json"), FileAccess.WRITE).store_string(
			JSON.stringify(["2026-12-28_10-00-00-lines.jsonl:2"]))
	text = ReviewList.copy_text()
	check(text.contains("NOTES ON LINES: 1 (0 new)") and text.contains("| copied before"), "a copied note isn't marked:\n%s" % text)
	DirAccess.remove_absolute(folder.path_join("2026-12-28_10-00-00-lines.jsonl"))
	DirAccess.remove_absolute(ReviewList.store.path_join("copied_notes.json"))
	text = ReviewList.copy_text()
	for want: String in ["MY REVIEWS: 3", "[%s] | Needs work | Looks wrong | note: \"too dark\" | rev" % first["id"], "| on ", "item has since changed",
			"#9999 An old one [long_gone] | Skipped | rev 1 | on ", "| no longer on the list", "END: 3 of 3"]:
		check(text.contains(want), "the copy lacks %s:\n%s" % [want, text])
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))


## Frame rate goes with a verdict and reads in the copy; an old result without any still copies.
func test_frame_rate_goes_with_a_verdict() -> void:
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))
	var stats := FrameStats.new()
	var now := 0
	for i in 600:
		now += 210000 if i == 100 else (40000 if i % 50 == 0 else 16000)
		stats.tick(now)
		if i == 300:   # a menu: the minute in it isn't counted
			stats.hold()
			now += 60000000
	var perf := stats.summary()
	check(perf.get("worst_ms") == 210 and int(perf.get("secs", 0)) < 15, "the worst frame or the time is wrong: %s" % perf)
	check(int(perf.get("fps", 0)) in range(57, 63) and int(perf.get("low", 0)) in range(23, 27), "the rates are wrong: %s" % perf)
	stats.taken = true
	check(stats.summary() == perf, "a second verdict on the same play has no numbers")
	stats.tick(now + 16000)
	check(stats.summary().is_empty(), "play after a verdict didn't start afresh")
	var items := ReviewList.items()
	perf["on"] = FrameStats.setup(get_tree().root)
	perf["place"] = "Somewhere"
	ReviewList.record(items[0], "good", "", "", null, "", "", perf)
	ReviewList.record(items[1], "good")
	var text := ReviewList.copy_text()
	for want: String in ["worst 210 ms at 0:0", "(setup A)", "SETUP A: ", "END: 2 of 2"]:
		check(text.contains(want), "the copy lacks %s:\n%s" % [want, text])
	check(text.count("(setup ") == 1, "a result without frame rate got one:\n%s" % text)
	check(FileAccess.get_file_as_string(STORE + "results.md").contains("Somewhere: "), "results.md lacks the frame rate")
	DirAccess.remove_absolute(ReviewList.store.path_join("results.json"))


## A note that belongs to no item is copied, counted and marked once copied, with or without verdicts.
func test_a_free_note_is_copied() -> void:
	for file: String in ["results.json", "notes.json", "copied_notes.json"]:
		DirAccess.remove_absolute(ReviewList.store.path_join(file))
	ReviewList.record_note("  ")
	check(ReviewList.free_notes().is_empty(), "a blank note was saved")
	ReviewList.record_note("tilt shift does nothing", "in tidesend")
	var text := ReviewList.copy_text()
	for want: String in ["NOTES: 1 (1 new)", '"tilt shift does nothing" | in tidesend', "END: 1 of 1"]:
		check(text.contains(want), "the copy lacks %s:\n%s" % [want, text])
	ReviewList.record(ReviewList.items()[0], "good")
	check(ReviewList.copy_text().contains("END: 2 of 2"), "a note and a verdict don't add up")
	check(FileAccess.get_file_as_string(STORE + "results.md").contains("## Notes"), "results.md lacks the note")
	for file: String in ["results.json", "notes.json"]:
		DirAccess.remove_absolute(ReviewList.store.path_join(file))


## Notes pile up on an item without closing it, and go in with the verdict, good or not.
func test_notes_pile_up_on_an_item() -> void:
	for file: String in ["results.json", "notes.json", "drafts.json"]:
		DirAccess.remove_absolute(ReviewList.store.path_join(file))
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	var it := ReviewList.items()[0]
	list._pick(it)
	for text: String in ["first thought", "second thought"]:
		list.item = it
		list._open(ReviewList.Page.VERDICT)
		list._open(ReviewList.Page.ADD)
		list._add_note(text)
		check(list.page == ReviewList.Page.CLOSED and not get_tree().paused, "adding a note didn't let him play on")
	check(ReviewList.verdict_of(it, ReviewList.results()) == "" and ReviewList.drafts_of(it["id"]).size() == 2, "two notes should wait, and the item stay open")
	check(ReviewList.copy_text().contains("second thought") and ReviewList.copy_text().contains("END: 2 of 2"), "the copy lacks the waiting notes:\n%s" % ReviewList.copy_text())
	check(FileAccess.get_file_as_string(STORE + "results.md").contains("first thought"), "results.md lacks them")
	list.item = it
	list._open(ReviewList.Page.VERDICT)
	check(list._rows.any(func(r: Dictionary) -> bool: return String(r["text"]).begins_with("Good, and")), "no way to say why it's good")
	list._decide("good", "", "and it's lovely")
	list._close()
	var said := String(ReviewList.results()[it["id"]]["note"])
	check(said == "first thought / second thought / and it's lovely", "the verdict should carry all three: %s" % said)
	check(ReviewList.drafts().is_empty(), "the notes are still waiting after the verdict")
	for file: String in ["results.json", "drafts.json"]:
		DirAccess.remove_absolute(ReviewList.store.path_join(file))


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
	for it in ReviewList.items(true):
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
	for it in ReviewList.items(true):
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
	for it in ReviewList.items(true):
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
