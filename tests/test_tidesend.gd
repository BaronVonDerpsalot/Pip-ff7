extends SmokeTest
## Tidesend keeps what it remembers in a save (THE-378): The Divide's old files come over once, a second visit goes on from the first, and
## the run and the save folder the player came with are put back untouched. The walk between districts is a probe: tidesend.tscn -- --check.

const SCENE := "res://scenes/grey/tidesend.tscn"
const OLD := "user://divide_quest.json"


func _visit() -> Node3D:
	var place := (load(SCENE) as PackedScene).instantiate() as Node3D
	place.set("_probe", false)   # as the player opens it
	add_child(place)
	await frames(3)
	return place


func test_what_it_remembers() -> void:
	GameState.reset()
	GameState.set_flag("mole_awake")
	var folder := SaveGame.folder
	FileAccess.open(OLD, FileAccess.WRITE).store_string(JSON.stringify({"heard": {"dv_nettle_fart": 2}, "has_drain": true, "washed": 3}))
	var place := await _visit()
	var quest: DivideQuest = (place.get("here") as Node3D).get("quest")
	check(SaveGame.folder != folder and not GameState.get_flag("mole_awake"), "looking round Tidesend plays on in the player's own run")
	check(quest.has_drain and quest.washed == 3 and quest.folk.heard.get("dv_nettle_fart") == 2, "what The Divide remembered before didn't come over")
	check(not FileAccess.file_exists(OLD), "the old file is still there, to come over again")
	quest.has_flood = true
	quest.keep()
	var memory := KartMemory.recall()
	memory.champion = "pip"
	memory.keep()
	(place.get("here") as Node3D).call("put_pip", Vector2(60, 184))
	check(SaveGame.save(SaveGame.AUTOSAVE, place), "it can't be saved")
	place.queue_free()
	await frames(3)
	check(SaveGame.folder == folder and GameState.get_flag("mole_awake") and GameState.towns.is_empty(), "the player's own run isn't put back")

	place = await _visit()
	var town := place.get("here") as Node3D
	quest = town.get("quest")
	check(quest.has_flood and quest.has_drain and KartMemory.recall().champion == "pip", "a second visit doesn't go on from the first")
	check(Vector2((town.get("pip") as Node3D).position.x, (town.get("pip") as Node3D).position.z).distance_to(Vector2(60, 184)) < 0.5, "Pip isn't where he was saved")
	SaveGame.clear_all()
	place.queue_free()
	await frames(3)
	GameState.reset()


func test_every_join_fits() -> void:
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	for id: String in maps["districts"]:
		check(ResourceLoader.exists(maps["districts"][id]["scene"]), "%s has no scene" % id)
	for j: Dictionary in maps["joins"]:
		var outs: Array[Vector2] = []
		for end: Array in [j["a"], j["b"]]:
			var ground := TownGround.read(end[0], [{"exit": end[1]}])
			check(not ground.join(end[1]).is_empty(), "%s has no way out called %s" % [end[0], end[1]])
			outs.append(ground.join(end[1]).get("out", Vector2.ZERO))
		check(outs[0].is_equal_approx(-outs[1]), "%s and %s don't face each other" % [j["a"], j["b"]])
