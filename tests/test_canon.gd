extends SmokeTest
## Questions whose answers become canon (Canon, lines/canon.txt): a pick is kept, checked, quoted and written down.

const FILE := "res://lines/canon.txt"
const SCRATCH := "user://test_minutes.txt"


func _enter_tree() -> void:
	Canon.minutes = SCRATCH
	DirAccess.remove_absolute(SCRATCH)


func _exit_tree() -> void:
	DirAccess.remove_absolute(SCRATCH)
	Canon.minutes = ""
	GameState.reset()


func test_every_answer_has_its_own_tag_and_reply() -> void:
	var seen := {}
	var replies := {}
	for raw in FileAccess.get_file_as_string(FILE).split("\n"):
		if not raw.begins_with(">"):
			continue
		var c := DialogueBox.parse_choice(raw)
		check(c.canon.count("=") == 1 and not c.canon.contains(":") and not c.canon.contains(" "), "no good tag: %s" % raw)
		check(not seen.has(c.canon), "two answers are tagged %s" % c.canon)
		seen[c.canon] = true
		var reply: String = c.goto.get_slice(" + ", 0)
		check(not replies.has(reply), "two answers get the reply %s" % reply)
		replies[reply] = true
		for part: String in c.goto.split(" + "):
			check(FileAccess.get_file_as_string(FILE).contains("\n== %s\n" % part), "no conversation %s" % part)
	check(seen.size() == 27, "nine questions of three answers, not %d" % seen.size())


func test_checks_and_quotes() -> void:
	GameState.reset()
	check(not QuestLog.passes("canon:crate") and QuestLog.passes("!canon:crate"), "nothing is picked yet")
	check(Canon.fill("So \"{canon:crate}\"") == "", "a line about an unanswered question is left out")
	Canon.pick("crate=spoon", "Twitch", "Did you take any?", "One spoon.")
	GameState.from_dict(GameState.to_dict())
	check(QuestLog.passes("canon:crate") and QuestLog.passes("canon:crate=spoon") and not QuestLog.passes("canon:crate=all"), "the pick is kept over a save")
	check(Canon.fill("So \"{canon:crate}\"") == "So \"One spoon. Don't write that down.\"", "and quoted in her words")
	var paper := FileAccess.get_file_as_string(SCRATCH)
	check(paper.begins_with(Canon.HEADER) and paper.contains("Twitch: Did you take any?\nPip: One spoon.\n(crate=spoon)"), "and written down: %s" % paper)
	Canon.pick("crate=all", "Twitch", "Did you take any?", "ALL of it.")
	paper = FileAccess.get_file_as_string(SCRATCH)
	check(paper.contains("crate=spoon") and paper.contains("crate=all") and paper.count(Canon.HEADER) == 1, "a new game adds to the page")


## Her form from the hello, as the game opens it: every question answered with the second choice, by pressing buttons.
func test_the_form_from_end_to_end() -> void:
	GameState.reset()
	var box := DialogueBox.open(get_tree(), "wk_twitch_hello", false, "res://lines/wickwater.txt")
	box.add_lines(DialogueBox.load_conversation("cn_form", FILE))
	var over := [false]
	box.finished.connect(func() -> void: over[0] = true)
	var presses := 0
	while not over[0] and presses < 600:
		if not box._choices.is_empty() and not box._revealing() and box._choice == 0:
			_press(box, "move_down")
		_press(box, "talk")
		presses += 1
		await get_tree().create_timer(0.02).timeout
	check(over[0], "the form ends")
	for tag: String in ["age=half", "crate=none", "sword=not_for", "door=shy", "kin=five", "business=see"]:
		check(Canon.holds(tag), "%s was picked, not %s" % [tag, Canon.answer(tag.get_slice("=", 0))])
	var back := DialogueBox.load_conversation("cn_form_back", FILE)
	check(back.any(func(l: Dictionary) -> bool: return l.text.contains("Five of them. Have you got room?")), "she reads it back")


func _press(box: DialogueBox, action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	box._unhandled_input(e)
