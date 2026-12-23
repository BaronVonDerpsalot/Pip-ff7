extends SmokeTest
## Searchable rubbish bins (BinSearch): the first bin is a grumble with a useful find, every bin after is naff, a
## grumble comes every 5 to 10 bins and is more exasperated each time, a bin searches once, and a save keeps it all.
## Prints a PASS/FAIL line per check through the runner.

const SCREEN := "res://scenes/screens/marsh.tscn"


func _enter_tree() -> void:
	SaveGame.folder = "user://test_saves_bins/"
	SaveGame.autosave_enabled = false
	SaveGame.clear_all()


func _exit_tree() -> void:
	SaveGame.clear_all()
	SaveGame.folder = SaveGame.PLAYER_FOLDER
	SaveGame.autosave_enabled = true
	GameState.reset()


func _conv_ok(id: String) -> bool:
	return not DialogueBox.load_conversation(id, BinSearch.FILE).is_empty()


func test_first_bin_is_useful_and_grumbled_about() -> void:
	GameState.reset()
	var mints := GameState.item_count("bog_mint")
	var pebbles := GameState.pebbles
	var r := BinSearch.search("bin:t1")
	check(r["status"] == "first", "first search status is %s" % r["status"])
	check(r["convs"] == ["bin_first"], "first search plays %s" % [r["convs"]])
	check(GameState.item_count("bog_mint") > mints, "the first bin gave no bog mint")
	check(GameState.pebbles > pebbles, "the first bin gave no pebbles")
	check(String(Inventory.item("bog_mint", "use", "")) == "wind", "the first find isn't a useful item")
	check(_conv_ok("bin_first"), "bin_first has no lines")


func test_later_bins_are_naff() -> void:
	GameState.reset()
	BinSearch.search("bin:0")
	var mints := GameState.item_count("bog_mint")
	var naff := 0
	for i in range(1, 40):
		var r := BinSearch.search("bin:%d" % i)
		check(r["status"] == "junk", "bin %d status %s" % [i, r["status"]])
		check(BinSearch.JUNK.has(r["item"]), "bin %d gave %s, which isn't junk" % [i, r["item"]])
		check(String(Inventory.item(r["item"], "use", "x")) == "", "junk %s is usable" % r["item"])
		naff += 1
	check(GameState.item_count("bog_mint") == mints, "later bins changed the bog mint (%d)" % GameState.item_count("bog_mint"))
	check(naff == 39, "searched %d" % naff)
	var kinds := {}
	for id: String in BinSearch.JUNK:
		kinds[id] = GameState.item_count(id)
		check(_conv_ok("bin_find_" + id), "no conversation bin_find_%s" % id)
		check(Inventory.item(id, "name") != null, "junk %s isn't in menu.cfg" % id)
	var distinct := 0
	for id: String in kinds:
		if kinds[id] > 0:
			distinct += 1
	check(distinct >= 5, "only %d kinds of junk turned up in 39 bins" % distinct)


func test_grumbles_escalate_every_5_to_10_bins() -> void:
	GameState.reset()
	var grumble_at: Array[int] = []
	var tiers: Array[int] = []
	for i in 120:
		var r := BinSearch.search("bin:g%d" % i)
		if int(r["grumble"]) > 0:
			grumble_at.append(i + 1)
			tiers.append(int(r["grumble"]))
			check(r["convs"][0] == "bin_grumble_%d" % r["grumble"], "grumble conversation is %s" % r["convs"][0])
	check(grumble_at.size() >= 10, "only %d grumbles in 120 bins" % grumble_at.size())
	check(grumble_at[0] >= 1 + BinSearch.GAP_MIN and grumble_at[0] <= 1 + BinSearch.GAP_MAX, "first extra grumble at bin %d" % grumble_at[0])
	for i in range(1, grumble_at.size()):
		var gap := grumble_at[i] - grumble_at[i - 1]
		check(gap >= BinSearch.GAP_MIN and gap <= BinSearch.GAP_MAX, "grumbles %d bins apart" % gap)
	for i in tiers.size():
		check(tiers[i] == mini(i + 1, BinSearch.GRUMBLE_TIERS), "grumble %d is tier %d" % [i + 1, tiers[i]])
	var gaps := {}
	for i in range(1, grumble_at.size()):
		gaps[grumble_at[i] - grumble_at[i - 1]] = true
	check(gaps.size() > 1, "the gap between grumbles never varies")
	for t in range(1, BinSearch.GRUMBLE_TIERS + 1):
		check(_conv_ok("bin_grumble_%d" % t), "no bin_grumble_%d" % t)
	# each tier is longer or louder than the one before: the later ones are not shorter in words
	var words: Array[int] = []
	for t in range(1, BinSearch.GRUMBLE_TIERS + 1):
		var n := 0
		for ln: Dictionary in DialogueBox.load_conversation("bin_grumble_%d" % t, BinSearch.FILE):
			n += String(ln["text"]).split(" ").size()
		words.append(n)
	check(words[-1] > words[0], "the last grumble isn't bigger than the first")


func test_a_bin_searches_once() -> void:
	GameState.reset()
	BinSearch.search("bin:a")
	var r := BinSearch.search("bin:b")
	var count := BinSearch.total_searched()
	var items := GameState.inventory.duplicate()
	var again := BinSearch.search("bin:b")
	check(again["status"] == "again", "searching twice gave %s" % again["status"])
	check(BinSearch.total_searched() == count, "a repeat counted as another bin")
	check(GameState.inventory == items, "a repeat gave more items")
	check(again["convs"] == ["bin_again"] and _conv_ok("bin_again"), "a repeat has no 'again' line")
	check(BinSearch.searched("bin:b") and r["status"] == "junk", "bin b not marked searched")
	check(BinSearch.prompt("bin:b") != BinSearch.prompt("bin:fresh"), "the prompt doesn't change once searched")


func test_save_keeps_the_bins() -> void:
	GameState.reset()
	for i in 12:
		BinSearch.search("bin:s%d" % i)
	var next: Variant = GameState.get_flag("bin_next_grumble")
	var grumbles: Variant = GameState.get_flag("bin_grumbles")
	var screen := (load(SCREEN) as PackedScene).instantiate() as Screen
	add_child(screen)
	await frames(5)
	check(SaveGame.save(1, screen), "the save wasn't written")
	screen.queue_free()
	await frames(2)
	GameState.reset()
	check(not BinSearch.searched("bin:s0"), "reset kept a searched bin")
	check(SaveGame.restore(1) == SCREEN, "the save didn't load")
	check(BinSearch.searched("bin:s0") and BinSearch.searched("bin:s11"), "searched bins weren't saved")
	check(BinSearch.total_searched() == 12, "count loaded as %d" % BinSearch.total_searched())
	check(GameState.get_flag("bin_next_grumble") == next and GameState.get_flag("bin_grumbles") == grumbles, "grumble schedule wasn't saved")
	check(BinSearch.search("bin:s3")["status"] == "again", "a loaded save let a bin be searched twice")
	check(BinSearch.search("bin:new")["status"] == "junk", "the first bin was useful again after loading")


func test_bins_are_placed_in_the_districts() -> void:
	var f := FileAccess.open("res://data/districts/wickwater.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	var ids := {}
	var lm := 0
	for sq: Dictionary in data["squares"]:
		for it: Dictionary in sq.get("place", []):
			if it["t"] != "bin":
				continue
			var c: Array = sq["c"]
			var at: Array = it["at"]
			var id := "%d_%d" % [roundi((float(c[0]) + float(at[0])) * 2.0), roundi((float(c[1]) + float(at[1])) * 2.0)]
			check(not ids.has(id), "two bins share the id %s" % id)
			ids[id] = true
			if not String(sq["id"]).contains("."):
				lm += 1
	check(lm >= 12, "only %d bins in the Lantern Market" % lm)
	check(ids.size() >= 30, "only %d bins in Wickwater" % ids.size())


func test_somebody_lives_in_them() -> void:
	GameState.reset()
	var met := 0
	for i in 31:
		var id := "bin:d%d" % i
		if BinDweller.is_in(id):
			met += 1
			check(BinDweller.call_at(id) == met, "visit %d came out of order" % met)
			check(BinSearch.searched(id) and BinDweller.has_scene(id), "the bin he was in can still be searched")
			for conv: String in ["dustin_%d" % met, "dustin_%d_again" % met if met < BinDweller.VISITS.size() else "dustin_home_1"]:
				check(not DialogueBox.load_conversation(conv, BinDweller.FILE).is_empty(), "no conversation %s" % conv)
		else:
			BinSearch.search(id)
	check(met == BinDweller.VISITS.size(), "%d visits in Wickwater's 31 bins" % met)
	check(GameState.item_count(BinDweller.KEY) == 1 and Inventory.item(BinDweller.KEY, "name") != null, "no key for Pip's own bin")
	for i in BinDweller.HOME_TALKS:
		check(not DialogueBox.load_conversation("dustin_home_%d" % (i + 1), BinDweller.FILE).is_empty(), "no turn %d in his own bin" % (i + 1))
	for speaker: String in ["Dustin", "Voice from the bin"]:
		check(DialogueBox.portrait_for(speaker) != null and Babble.has_voice(speaker), "%s has no face or no voice" % speaker)
