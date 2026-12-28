extends Node
## Takes the two review jumps and prints what is set up.  godot --headless --fixed-fps 60 --path . res://scratch/divide_walk/jumps.tscn


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	SaveGame.folder = ReviewList.SANDBOX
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
