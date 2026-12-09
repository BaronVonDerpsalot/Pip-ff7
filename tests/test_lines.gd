extends SmokeTest
## Every conversation a scene or the villager script asks for is in lines/slice.txt.


func test_conversations_exist() -> void:
	var ids := {}
	var villager := Villager.new()
	for prop: String in ["conversation", "conversation_waking", "conversation_awake"]:
		ids[villager.get(prop)] = "villager.gd default"
	villager.free()
	var re := RegEx.create_from_string('conversation[a-z_]* = "([a-z_0-9]+)"')
	for path in _scenes("res://scenes/"):
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			ids[m.get_string(1)] = path
	for id: String in ids:
		if id == "":
			continue
		check(not DialogueBox.load_conversation(id).is_empty(), "conversation %s (from %s) not in lines" % [id, ids[id]])


func _scenes(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			out.append(dir + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir + d + "/"))
	return out
