extends Node
## How often somebody who just runs for the exit gets there uncaught, in every room of the three Cypress Banks tests. He sets off at
## eight moments of their beats, straight there and by nine ways round (along either edge and down the middle). Prints a line a room.
##   godot --headless --path . res://scratch/sneak/runner.tscn
## tests/test_sneak_runner.gd holds the answer down.

const SCENES := {"the climb": "cypress_sneak", "the break-in": "cypress_break_in", "the heist": "cypress_heist"}


func _ready() -> void:
	for title: String in SCENES:
		var arena := (load("res://scenes/grey/%s.tscn" % SCENES[title]) as PackedScene).instantiate() as MinigameArena
		add_child(arena)
		await get_tree().process_frame
		await get_tree().process_frame
		var game := arena.game as SneakTest
		game.set_process(false)
		for n in game._levels().size():
			var got := SneakRunner.tries(game, n)
			if got.y > 0:
				print("%s, room %d: a runner gets through %d of %d" % [title, n + 1, got.x, got.y])
		arena.queue_free()
		await get_tree().process_frame
	get_tree().quit()
