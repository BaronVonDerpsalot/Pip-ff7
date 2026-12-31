extends Node
## Takes the two review jumps and prints what is set up.  godot --headless --fixed-fps 60 --path . res://scratch/divide_walk/jumps.tscn
## With `-- --shots=<dir> <item id> ...` and a window: a picture of where each of those items lands instead.


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	SaveGame.folder = ReviewList.SANDBOX
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			await _shots(a.trim_prefix("--shots="))
			tree.quit()
			return
	for id: String in ["the_divide_look", "the_divide_land"]:
		var it: Dictionary = ReviewList.items().filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]
		var j: Dictionary = it["jump"]
		SaveGame.new_game()
		ReviewList._set_up(j)
		load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
		var world := (load(j["scene"]) as PackedScene).instantiate()
		add_child(world)
		while world.get("here") == null or world.get("here").get("quest") == null:
			await tree.process_frame
		for i in 600:
			await tree.physics_frame
		if j.has("at"):
			world.get("here").call("put_pip", Vector2(j["at"][0], j["at"][1]))
			for i in 60:
				await tree.physics_frame
		var town: Node3D = world.get("here")
		var q: DivideQuest = town.get("quest")
		var g: TownGround = town.get("ground")
		var pip: Node3D = town.get("pip")
		print(id, ": pip ", pip.position, " tide ", g.level, " strip '", q.next_step(), "'")
		var ok: bool = (q.held and q.can_free(pip.position)) if id == "the_divide_look" else (g.level < -0.8 and q.near(Vector3(108, 1.45, 197.1)) == "levers" and q.offer("levers") == "pull Flood")
		print("PASS " if ok else "FAIL ", id)
		if id == "the_divide_look":
			town.get("folk").quick = true
			await q.free_it()
			print("PASS " if g.freed else "FAIL ", "the gate comes down")
		world.queue_free()
		await tree.process_frame
	tree.quit()


func _shots(dir: String) -> void:
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60
	for id: String in OS.get_cmdline_user_args():
		if id.begins_with("--"):
			continue
		var j := ReviewList.with_needs(ReviewList.items().filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]["jump"])
		SaveGame.new_game()
		ReviewList._set_up(j)
		load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
		var world := (load(j["scene"]) as PackedScene).instantiate()
		add_child(world)
		while world.get("here") == null or world.get("here").get("quest") == null:
			await get_tree().process_frame
		world.get("here").call("put_pip", Vector2(j["at"][0], j["at"][1]))
		for i in 300:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join(id + ".jpg"))
		RenderingServer.render_loop_enabled = false
		print(id, " pip ", world.get("here").get("pip").position, " strip '", world.get("here").get("quest").next_step(), "'")
		world.queue_free()
		await get_tree().process_frame
