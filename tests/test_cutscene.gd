extends SmokeTest
## Every cutscene in lines/cutscenes.txt reads cleanly, and the conversations they `say` exist.


func test_steps_parse() -> void:
	var step := Cutscene.parse_step("walk Pip 2290,1000 run &")
	check(step.verb == "walk" and step.together and step.args == PackedStringArray(["Pip", "2290,1000", "run"]),
		"walk step read as %s" % step)
	step = Cutscene.parse_step("Mole: Oh! A visitor.")
	check(step.verb == "line" and step.speaker == "Mole" and step.text == "Oh! A visitor.", "spoken line read as %s" % step)
	check(Cutscene.parse_step("(Narration.)").speaker == "", "narration has no speaker")
	check(Cutscene.parse_step("juggle wildly").is_empty(), "an unknown step is refused")


func test_cutscenes_read() -> void:
	var ids: Array[String] = []
	for line in FileAccess.get_file_as_string(Cutscene.FILE).split("\n"):
		if line.begins_with("=="):
			ids.append(line.trim_prefix("==").strip_edges())
	check(not ids.is_empty(), "no cutscenes in %s" % Cutscene.FILE)
	for id in ids:
		var steps := Cutscene.load_script(id, Cutscene.FILE)
		check(not steps.is_empty(), "cutscene %s has no steps" % id)
		for s in steps:
			if s.verb == "say":
				var file: String = s.args[1] if s.args.size() > 1 else DialogueBox.LINES_FILE
				check(not DialogueBox.load_conversation(s.args[0], file).is_empty(),
					"%s says %s, which isn't in %s" % [id, s.args[0], file])


## Every quest giver's opening (`scene:` in lines/story_3d.txt) exists, says the conversation it stands in for, starts a quest,
## and each `cue` in it is still in that conversation: a rewritten line must take its cue with it.
func test_openings() -> void:
	var found := 0
	for block: Dictionary in Story3D.read_blocks():
		if not block.has("scene"):
			continue
		found += 1
		var parts := String(block["scene"]).split("|")
		check(parts.size() == 2, "%s: scene is <conversation> | <cutscene>" % block["id"])
		var conv := parts[0].strip_edges()
		var id := parts[1].strip_edges()
		check(FileAccess.get_file_as_string(Story3D.FILE).contains(conv), "%s: no talk %s" % [block["id"], conv])
		GameState.set_flag("cutscene:" + id, false)
		check(Story3D.opening_of(block, conv) == id, "%s: the first talk is the scene" % block["id"])
		check(Story3D.opening_of(block, "something_else") == "", "%s: any other talk is plain" % block["id"])
		GameState.set_flag("cutscene:" + id)
		check(Story3D.opening_of(block, conv) == "", "%s: once only" % block["id"])
		GameState.set_flag("cutscene:" + id, false)
		if block["id"] == "nanny_thrupp":   # her story is written in the cutscene itself, since it asks questions
			continue
		var said: Array[Dictionary] = []
		var last := -1
		for s in Cutscene.load_script(id, Cutscene.FILE):
			if s.verb == "say":
				check(s.args[0] == conv, "%s says %s, not %s" % [id, s.args[0], conv])
				said = DialogueBox.load_conversation(s.args[0], s.args[1])
			elif s.verb == "cue" and s.args[0] != "end":
				var words := " ".join(s.args)
				var at := -1
				for i in said.size():
					if at < 0 and String(said[i].text).contains(words):
						at = i
				check(at > last, "%s: nobody says '%s' after the cue before it" % [id, words])
				last = at
		check(not said.is_empty(), "%s never says its conversation" % id)
	check(found >= 6, "only %d openings" % found)


## Each of Wickwater's six districts has a moment of its own that can be skipped (THE-211), and Nanny Thrupp's story is a seventh: one block in the story file, a script
## that starts and ends in the village, and whatever it does to a body or a room is something the kit knows.
func test_moments() -> void:
	var ids: Array[String] = []
	for block: Dictionary in Story3D.read_blocks():
		if block["kind"] == "trigger" and block.get("moment", "") == "yes":
			ids.append(block["cutscene"])
	check(ids.size() == 7, "%d moments, not seven: %s" % [ids.size(), ids])
	for id in ids:
		var away := false
		for s in Cutscene.load_script(id, Cutscene.FILE):
			if s.verb == "room" and s.args[0] == "on":
				check(MomentSet.knows(s.args[1]), "%s: no room called %s" % [id, s.args[1]])
				away = true
			elif s.verb == "room" and s.args[0] == "off":
				away = false
			elif s.verb == "bend":
				check(s.args.size() >= 3 and s.args[2].split_floats(",").size() == 3, "%s: bend %s" % [id, s.args])
			elif s.verb == "hold" and s.args[0] != "off":
				check(ResourceLoader.exists("res://assets/creatures/props/%s.glb" % s.args[0]), "%s holds %s" % [id, s.args[0]])
		check(not away, "%s never comes back from its room" % id)


func test_foot_lands_on_the_beat() -> void:
	check(BoneBend.lift(4.0) == 0.0 and BoneBend.lift(4.95) < 0.35, "the foot is down on the beat")
	check(BoneBend.lift(4.65) > 0.95, "and up between beats")
