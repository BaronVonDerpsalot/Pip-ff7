extends SmokeTest
## Nobody gets through Cypress Banks by running for the exit (SneakRunner): past somebody who stands guard never, past people on
## their rounds only now and then. Room by room: scratch/sneak/runner.gd prints it.

const SCENES := {"cypress_sneak": [0.5, 0.0, 0.0], "cypress_break_in": [0.0, 0.0, 0.0, 0.0], "cypress_heist": [0.25, 0.0, 0.0, 1.0]}


func test_no_running_past() -> void:
	for title: String in SCENES:
		var arena := (load("res://scenes/grey/%s.tscn" % title) as PackedScene).instantiate() as MinigameArena
		add_child(arena)
		await frames(2)
		var game := arena.game as SneakTest
		game.set_process(false)
		for n in game._levels().size():
			var got := SneakRunner.tries(game, n)
			var most: float = SCENES[title][n]
			check(got.x <= most * got.y, "%s, room %d: a runner gets through %d of %d" % [title, n + 1, got.x, got.y])
			await frames(1)
		arena.queue_free()
		await frames(2)
