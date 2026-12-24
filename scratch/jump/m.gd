extends Node
func _ready() -> void:
	SaveGame.autosave_enabled = false
	var it := {}
	for x in ReviewList.items():
		if x["id"] == "new_models_props":
			it = x
	SaveGame.new_game()
	ReviewList._set_up(it["jump"])
	var at: Array = it["jump"]["at"]
	SaveGame.place_at("res://scenes/wickwater_3d.tscn", Vector3(at[0], 0.0, at[1]), 0.0)
	var world := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	RenderingServer.render_loop_enabled = false
	add_child(world)
	await get_tree().create_timer(4.0).timeout
	var pip := world.get("_pip") as Node3D
	var guide: QuestGuide = world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is QuestGuide).front()
	print("pip ", pip.position, " now ", QuestNudge.now()["quest"], " goal ", guide.goal.get("pos", "-"), " h ", guide.goal.get("h", "-"), " shown ", guide._shown.map(func(m: Dictionary) -> String: return m["quest"]), " story busy ", world.get("_story").busy)
	RenderingServer.render_loop_enabled = true
	for i in 40: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg("/tmp/rp/m.jpg")
	get_tree().quit()
