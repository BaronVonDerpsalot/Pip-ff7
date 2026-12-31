extends SmokeTest
## Passers-by in a 3D district (scripts/street_talk.gd, lines/street_talk.txt): nobody repeats a line while a fresh one is
## left, news only comes in its own chapter, and geese keep to themselves.

const BARKS := "res://data/lantern_market/barks.json"

var _barks: Dictionary


func _enter_tree() -> void:
	_barks = JSON.parse_string(FileAccess.get_file_as_string(BARKS))
	StreetTalk.forget()


func _exit_tree() -> void:
	StreetTalk.forget()
	GameState.reset()


## Meets somebody new, and stays long enough to hear them out.
func _meet(talk: StreetTalk, folk: String, own: String) -> String:
	var n := {"folk": folk}
	var line := talk.line_for(n, own)
	n["said_from"] = int(n["said_from"]) - 2000
	check(talk.line_for(n, own) == line, "a passer-by changed their line while Pip stood there")
	return line


func test_no_repeats() -> void:
	GameState.reset()
	var talk := StreetTalk.new(_barks)
	var heard := {}
	for i in 60:
		var line := _meet(talk, "squirrel" if i % 3 == 2 else "frog", "crowd_h1_bench_grumblers" if i % 2 == 0 else "bark_festival_frog")
		check(line != "" and not heard.has(line), "passer-by %d repeated '%s'" % [i, line])
		heard[line] = true


func test_a_line_nobody_read_is_kept() -> void:
	GameState.reset()
	StreetTalk.forget()
	var talk := StreetTalk.new({"one": {"lines": ["Only this."]}})
	talk.line_for({}, "one")
	check(StreetTalk._said.is_empty(), "a line Pip ran past counted as heard")


func test_running_past_doesnt_loop() -> void:
	GameState.reset()
	StreetTalk.forget()
	GameState.set_flag("ch:wk_festival_prep")
	var talk := StreetTalk.new(_barks)
	var last := {}
	for i in 40:   # a crowd nobody stops for
		var line := talk.line_for({"folk": "frog"}, "bark_festival_frog")
		check(not last.has(line), "'%s' came back after %d people" % [line, i - int(last.get(line, i))])
		last[line] = i
	StreetTalk.forget()


func test_news_waits_for_its_chapter() -> void:
	GameState.reset()
	var talk := StreetTalk.new(_barks)
	check(talk._written("frog", true).is_empty(), "news before the story began: %s" % [talk._written("frog", true)])
	GameState.set_flag("ch:wk_murk")
	check(talk._written("frog", true).is_empty(), "the murk is news before it has arrived")
	GameState.set_flag("murk_arrived")
	var murk := talk._written("frog", true)
	check(murk.size() >= 5, "nobody mentions the murk")
	GameState.set_flag("ch:wk_murk_done")
	check(talk._written("frog", true).is_empty(), "the murk is still news once it's gone")


func test_every_set_is_right() -> void:
	var seen := {}
	for s in StreetTalk.sets():
		check(s["who"] in ["any", "frog", "squirrel", "child", "goose"], "%s: who is '%s'?" % [s["id"], s["who"]])
		check(not (s["lines"] as Array).is_empty(), "%s has no lines" % s["id"])
		for check_: String in s["when"]:
			var parts := check_.trim_prefix("!").split(":")
			if parts[0] == "ch":
				check(FileAccess.get_file_as_string("res://lines/story.txt").contains("== %s\n" % parts[1].trim_suffix("_done")), "%s: no chapter %s" % [s["id"], parts[1]])
			elif parts[0] == "quest":
				check(FileAccess.get_file_as_string("res://lines/quests.txt").contains("== %s\n" % parts[1]), "%s: no quest %s" % [s["id"], parts[1]])
		for line: String in s["lines"]:
			check(not seen.has(line), "said twice: %s" % line)
			check(line.length() <= 130, "too long to read in passing: %s" % line)
			seen[line] = true
	for who: String in StreetTalk.SHARED:
		for id: String in StreetTalk.SHARED[who]:
			check(_barks.has(id), "no bark set %s" % id)


## Lines about a district are only said in it, and one passer-by in a few says one there.
func test_a_district_has_its_own_talk() -> void:
	GameState.reset()
	StreetTalk.forget()
	for pair: Array in [["A", "LM"], ["st:CD", "LM"], ["SB.c", "SB"], ["st:OC.b1~f1", "OC"], ["st:Organ Courtyard:e1~Lantern Market:c#0", ""], ["", ""]]:
		check(StreetTalk.district_of(pair[0]) == pair[1], "%s is in '%s'" % [pair[0], StreetTalk.district_of(pair[0])])
	for s in StreetTalk.sets():
		check(s["in"] in ["", "LM", "OC", "RR", "BG", "CH", "SB"], "%s: in where? '%s'" % [s["id"], s["in"]])
	var talk := StreetTalk.new(_barks)
	var baths := talk._written("frog", false, "SB")
	check(baths.size() >= 5, "nobody talks about the baths")
	var heard := {"SB.c": 0, "RR.c": 0}
	for i in 24:
		for sq: String in heard:
			var n := {"folk": "frog", "sq": sq}
			var line := talk.line_for(n, "crowd_h1_bench_grumblers")
			n["said_from"] = int(n["said_from"]) - 2000
			talk.line_for(n, "crowd_h1_bench_grumblers")
			heard[sq] += int(line in baths)
	check(heard["SB.c"] >= 3 and heard["RR.c"] == 0, "talk about the baths: %s" % [heard])


func test_a_goose_borrows_nothing() -> void:
	GameState.reset()
	StreetTalk.forget()
	var talk := StreetTalk.new(_barks)
	var goose: Array = StreetTalk.sets().filter(func(s: Dictionary) -> bool: return s["who"] == "goose")[0]["lines"]
	for i in 8:
		var line := _meet(talk, "goose", "crowd_h1_froglets")
		check(line in goose, "a goose said '%s'" % line)


func test_children_sound_like_children() -> void:
	GameState.reset()
	StreetTalk.forget()
	var talk := StreetTalk.new(_barks)
	var theirs: Array = _barks["crowd_h1_froglets"]["lines"] + StreetTalk.sets().filter(func(s: Dictionary) -> bool: return s["who"] == "child")[0]["lines"]
	for i in 9:
		var line := _meet(talk, "child", "crowd_h1_bench_grumblers")
		check(line in theirs, "a child said '%s'" % line)


## A set tied to a creature, a part of the story or a square is only heard there.
func test_a_set_keeps_to_its_place() -> void:
	GameState.reset()
	var talk := StreetTalk.new(_barks)
	check(not talk._fits({"folk": "frog"}, "bark_festival_squirrel"), "a frog talks like a squirrel")
	check(talk._fits({"folk": "squirrel"}, "bark_festival_squirrel"), "a squirrel can't talk like one")
	check(not talk._fits({"folk": "frog", "sq": "A"}, "crowd_h1_pond_tiptoers"), "tiptoeing past the Organ in the market")
	check(talk._fits({"folk": "frog", "sq": "OC.c"}, "crowd_h1_pond_tiptoers"), "nobody tiptoes round the pond")
	check(not talk._fits({"folk": "frog"}, "bark_after_tidier_frog"), "clearing up before the festival")
	GameState.set_flag("wickwater_done")
	check(talk._fits({"folk": "frog"}, "bark_after_tidier_frog"), "nobody clears up after the festival")


func test_every_bark_stands_alone() -> void:
	for id: String in _barks:
		var s: Dictionary = _barks[id]
		check(not (s["lines"] as Array).is_empty(), "%s has nothing to say" % id)
		for line: String in s["lines"]:
			check(line.length() <= 130, "too long to read in passing: %s" % line)
			for lore: String in ["Exhale", "Courtes", "Clause", "Ondril", "Dry Tower", "Turning Year", "Gorbold", " Tide", "Lanternwort"]:
				check(not line.contains(lore), "%s needs the lore: %s" % [id, line])
