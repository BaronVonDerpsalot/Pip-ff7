extends Node
## Where the autopilot gets caught on each level of the Cypress Banks sneak, by how alert they are. Prints the ring, him and them once it is filling.
##   godot --headless --path . res://scratch/sneak/alert.tscn
func _ready() -> void:
	var arena := (load("res://scenes/grey/cypress_sneak.tscn") as PackedScene).instantiate() as MinigameArena
	add_child(arena)
	var game := arena.game as SneakTest
	await get_tree().process_frame
	await get_tree().process_frame
	game._talk()
	game.autopilot = true
	game.set_process(false)
	for alert in 3:
		for n in 3:
			game.open_level(n, false)
			game.alert = alert
			game._busy = false
			game._state = "playing"
			var t := 0.0
			var log := []
			while t < 120.0 and game.level == n and not game._busy and game._state == "playing":
				game._process(1.0 / 30.0)
				t += 1.0 / 30.0
				if game.seen > 0.3:
					log.append("%.2f seen %.2f him %s them %s" % [t, game.seen, game.pip_at, game.guards.map(func(g: Dictionary) -> String: return "%s %.1f %s" % [g.at, g.yaw, g.state])])
			print("alert %d level %d: %.0f s %s" % [alert, n + 1, t, "CAUGHT" if game.seen >= 1.0 else "fine"])
			if game.seen >= 1.0:
				print("\n".join(log.slice(-14)))
				get_tree().quit()
				return
	get_tree().quit()
