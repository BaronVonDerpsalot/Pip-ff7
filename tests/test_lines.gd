extends SmokeTest
## Every conversation a scene or the villager script asks for is in lines/slice.txt, or in the scene's own
## lines_file when it sets one.


func test_conversations_exist() -> void:
	var ids := {}
	var villager := Villager.new()
	for prop: String in ["conversation", "conversation_waking", "conversation_awake"]:
		ids[villager.get(prop)] = "villager.gd default"
	villager.free()
	var files := {}
	var re := RegEx.create_from_string('conversation[a-z_]* = "([a-z_0-9]+)"')
	var file_re := RegEx.create_from_string('lines_file = "([^"]+)"')
	for path in _scenes("res://scenes/"):
		var text := FileAccess.get_file_as_string(path)
		var own := file_re.search(text)
		for m in re.search_all(text):
			ids[m.get_string(1)] = path
			files[m.get_string(1)] = own.get_string(1) if own else DialogueBox.LINES_FILE
	for id: String in ids:
		if id == "":
			continue
		var lines: String = files.get(id, DialogueBox.LINES_FILE)
		check(not DialogueBox.load_conversation(id, lines).is_empty(), "conversation %s (from %s) not in %s" % [id, ids[id], lines])


func _scenes(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir + d + "/"))
	return out


func test_speaker_tags() -> void:
	var who := DialogueBox.parse_speaker("Mole [worried, scared]")
	check(who.speaker == "Mole" and who.expression == "worried" and who.mood == "scared", "full tag: %s" % who)
	who = DialogueBox.parse_speaker("Pip [happy]")
	check(who.speaker == "Pip" and who.expression == "happy" and who.mood == "", "expression only: %s" % who)
	who = DialogueBox.parse_speaker("Mole")
	check(who.speaker == "Mole" and who.expression == "" and who.mood == "", "plain: %s" % who)


func test_slice_lines_parse_with_tags() -> void:
	var lines := DialogueBox.load_conversation("mole_wakes")
	check(lines.size() == 8, "mole_wakes has %d lines" % lines.size())
	var last: Dictionary = lines[-1]
	check(last.speaker == "Mole" and last.mood == "grumpy", "tag not parsed: %s" % last)
	var talk := DialogueBox.load_conversation("mole_hypnotised")
	var with_choices := 0
	for l: Dictionary in talk:
		check(not String(l.speaker).contains("["), "tag left in speaker: %s" % l.speaker)
		if not l.choices.is_empty():
			with_choices += 1
	check(with_choices == 1, "mole_hypnotised should offer one choice, has %d" % with_choices)
	for c: Dictionary in talk[8].choices:
		check(c.goto == "" or not DialogueBox.load_conversation(c.goto).is_empty(), "choice goes nowhere: %s" % c)


## Every conversation lines/story_3d.txt points at (talk, again and each case) is in its lines file, and every
## story id the 3D hand files place has an entry there (THE-165).
func test_story_3d_conversations_exist() -> void:
	var ids := {}
	for block: Dictionary in Story3D.read_blocks():
		if block["kind"] != "npc":
			continue
		ids[block["id"]] = true
		var specs: Array[String] = []
		for k in ["talk", "again"]:
			if block.has(k):
				specs.append(String(block[k]))
		for c: String in block.get("cases", []):
			var parts := c.split("|")
			check(parts.size() >= 2, "%s: case without a conversation: %s" % [block["id"], c])
			if parts.size() >= 2:
				specs.append(parts[1].strip_edges())
		check(not specs.is_empty(), "%s: no talk" % block["id"])
		for spec in specs:
			var conv := spec.get_slice(" ", 0)
			var file := spec.get_slice(" ", 1) if spec.find(" ") > 0 else DialogueBox.LINES_FILE
			check(not DialogueBox.load_conversation(conv, file).is_empty(), "%s: conversation %s not in %s" % [block["id"], conv, file])
	# the other blocks name conversations too: a villager's wake line, a carry's fail, a race's win and lose
	for block: Dictionary in Story3D.read_blocks():
		for k in ["wake", "win", "lose", "fail"]:
			if block.has(k):
				var spec := String(block[k])
				var file2 := spec.get_slice(" ", 1) if spec.find(" ") > 0 else DialogueBox.LINES_FILE
				check(not DialogueBox.load_conversation(spec.get_slice(" ", 0), file2).is_empty(),
						"%s %s: %s %s isn't in %s" % [block["kind"], block["id"], k, spec.get_slice(" ", 0), file2])
		if block["kind"] == "bark_swap":
			var barks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/lantern_market/barks.json"))
			check(barks.has(String(block.get("to", ""))), "bark_swap %s: no bark %s in data/lantern_market/barks.json" % [block["id"], block.get("to", "")])
	var placed := RegEx.create_from_string('"story": "([a-z_0-9]+)"')
	for hand in ["res://tools/district3d/wickwater_hand.json", "res://tools/district3d/lantern_market_hand.json"]:
		for m in placed.search_all(FileAccess.get_file_as_string(hand)):
			check(ids.has(m.get_string(1)), "%s places story id %s, which lines/story_3d.txt doesn't have" % [hand, m.get_string(1)])


## Pip can't read (THE-215): no line has Pip saying he read something. Firefly reads, and Pip reacts.
func test_pip_never_reads() -> void:
	var re := RegEx.create_from_string("(?i)\\b(i|i'll|i've|i can|i could) (read|reads|have read)\\b")
	for path in ["res://lines/wickwater.txt", "res://lines/lantern_market.txt", "res://lines/story_3d.txt", "res://lines/quests.txt"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("Pip") and re.search(line.get_slice(":", 1)) != null:
				check(false, "Pip says he reads in %s: %s" % [path, line])
