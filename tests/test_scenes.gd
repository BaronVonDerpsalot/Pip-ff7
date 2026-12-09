extends SmokeTest
## Every other scene in scenes/ loads and runs a moment with no errors (the screens have their own test).


func test_each_scene_runs() -> void:
	for file in DirAccess.get_files_at("res://scenes/"):
		if not file.ends_with(".tscn"):
			continue
		var packed := load("res://scenes/" + file) as PackedScene
		check(packed != null, "%s doesn't load" % file)
		if packed == null:
			continue
		var node := packed.instantiate()
		add_child(node)
		await frames(10)
		node.queue_free()
		await frames(2)
