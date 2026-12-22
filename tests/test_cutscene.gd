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
