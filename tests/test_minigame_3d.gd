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
