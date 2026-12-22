extends Node
## How hard a nod-off game is, without playing it: sets run by hand at 30 steps a second.
##   godot --headless --path . res://scratch/stage_games/sim.tscn -- <scene> [property=value ...]
## Four kinds of player: quick, slow to notice, one who never fetches gas, and one who isn't there.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for player: Array in [["quick", 0.25], ["ordinary", 0.6], ["slow", 1.1], ["no fetching", 0.6], ["nobody", -1.0]]:
		var line := ""
		for go in 3:
			var arena := (load(args[0]) as PackedScene).instantiate() as MinigameArena
			add_child(arena)
			var game := arena.game as NodOff3D
			for a in args.slice(1):
				game.set(a.get_slice("=", 0), float(a.get_slice("=", 1)))
			game.set_process(false)
			game.autopilot = player[1] >= 0.0
			game.autopilot_reaction = player[1]
			if player[0] == "no fetching" and "bean_gas" in game:
				game.set("bean_gas", 0.0)
			game._talk()
			var low := 100.0
			var gas := 0.0
			var n := 0
			while game._state == "playing" and n < 6000:
				game._process(1.0 / 30.0)
				low = minf(low, game._crowd)
				gas += game._meter.gas
				n += 1
			line += "  %s at %.0f s, together %.0f, lowest crowd %.2f, mean gas %.0f |" % [game._state, n / 30.0, game._together, low, gas / n]
			arena.free()
		print("SIM %s:%s" % [player[0], line])
	get_tree().quit()
