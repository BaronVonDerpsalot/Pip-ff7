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
		var line := _meet(talk, "squirrel" if i % 3 == 2 else "frog", "crowd_h1_froglets" if i % 2 == 0 else "bark_festival_frog")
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
	var murk := talk._written("frog", true)
	check(murk.size() >= 5, "nobody mentions the murk")
	GameState.set_flag("ch:wk_murk_done")
	check(talk._written("frog", true).is_empty(), "the murk is still news once it's gone")


func test_every_set_is_right() -> void:
	var seen := {}
	for s in StreetTalk.sets():
		check(s["who"] in ["any", "frog", "squirrel", "goose"], "%s: who is '%s'?" % [s["id"], s["who"]])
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


func test_a_goose_borrows_nothing() -> void:
	GameState.reset()
	StreetTalk.forget()
	var talk := StreetTalk.new(_barks)
	var goose: Array = StreetTalk.sets().filter(func(s: Dictionary) -> bool: return s["who"] == "goose")[0]["lines"]
	for i in 8:
		var line := _meet(talk, "goose", "crowd_h1_froglets")
		check(line in goose, "a goose said '%s'" % line)
