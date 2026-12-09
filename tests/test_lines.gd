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
