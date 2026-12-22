extends SmokeTest
## Stone skimming 3D (THE-231): the throw maths still behave (a sweet flat throw skips, a feeble one plops) and the
## arena host builds the game, glides to its camera mark, and leaves cleanly.


func _skips(power: float, angle: float) -> int:
	var s := StoneSkimming3D.Stone.new()
	s.launch(power, angle, 0.0, 20.0)
	for i in 600:
		if s.step(1.0 / 60.0) == "plop":
			break
	return s.skips


func test_throw_maths() -> void:
	check(_skips(0.9, 20.0) >= 5, "a strong sweet throw skips at least 5 times, got %d" % _skips(0.9, 20.0))
	check(_skips(0.0, 20.0) <= 1, "a feeble throw barely skips")
	check(_skips(0.9, 20.0) > _skips(0.9, 48.0), "the sweet angle beats a steep one")


func test_arena_host() -> void:
	var arena := (load("res://scenes/minigames/stone_skimming.tscn") as PackedScene).instantiate() as MinigameArena
	add_child(arena)
	check(arena.game is StoneSkimming3D, "the arena built the stone skimming game")
	var mark := arena.game.camera_mark()
	for key: String in ["position", "look_at", "fov", "glide"]:
		check(mark.has(key), "camera_mark has %s" % key)
	check(arena.game.exit().has("best"), "exit returns a result")
	arena.queue_free()


func test_place_spots() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json"))
	var lake_ids: Array = (layout["lakes"] as Array).map(func(lk: Dictionary) -> String: return lk["id"])
	var square_ids: Array = (layout["squares"] as Array).map(func(sq: Dictionary) -> String: return sq["id"])
	for spot: Dictionary in MinigameSpots.spots():
		if spot.get("host", "") != "place":
			continue
		var script: String = MinigameSpots.minigames()[spot["minigame"]].get("script", "")
		check(ResourceLoader.exists(script), "spot %s plays in the place but its game has no script" % spot["id"])
		check(spot.has("stage") or spot.has("lake"), "spot %s has neither a stage nor a lake" % spot["id"])
		check(not spot.has("lake") or spot["lake"] in lake_ids, "spot %s names an unknown lake" % spot["id"])
		check(spot.get("square", "") in square_ids, "spot %s names an unknown square" % spot["id"])
