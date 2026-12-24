extends Node
## Ends each minigame early and late through its own code and prints what it tells the host (MinigameLink.went).
## godot --headless --path . res://scratch/after_go/ends.tscn

const ENDS := {
	"mushroom_snake": [[{"_score": 0}, "_crash"], [{"_score": 10}, "_crash"], [{"_score": 15}, "_win"], [{"_score": 26, "_encore": true}, "_crash"]],
	"fart_flight": [[{"_score": 1}, "_down"], [{"_score": 13}, "_down"], [{"_score": 20}, "_win"], [{"_score": 31}, "_down"]],
	"mushroom_stack": [[{"board.lines": 2}, "_stuffed"], [{"board.lines": 25}, "_stuffed"], [{"board.lines": 32}, "_win"], [{"board.lines": 50}, "_stuffed"]],
	"zorbing": [[{"time": 90.0}, "_finish"], [{"time": 58.0}, "_finish"], [{"time": 50.0}, "_finish"], [{"time": 40.0}, "_finish"]],
	"band_awake": [[{"_t": 1.0}, "_lose"], [{"_t": 9999.0}, "_lose"], [{"_crowd": 0.5, "_together": 40.0}, "_win"], [{"_crowd": 1.0, "_together": 70.0}, "_win"]],
	"tune_choir": [[{"_t": 1.0}, "_lose"], [{"_t": 9999.0}, "_lose"], [{"_crowd": 0.5, "_together": 40.0}, "_win"], [{"_crowd": 1.0, "_together": 70.0}, "_win"]],
	"dance_off": [[{"_crowd": 0.0}, "_lose"], [{"_crowd": 0.4}, "_lose"], [{"_crowd": 0.6, "_level": 1}, "_win"], [{"_crowd": 0.6, "_level": 2}, "_win"]],
	"lullaby": [[{"_way_to": 0.1}, "_lose"], [{"_way_to": 0.8}, "_lose"], [{}, "_win"]],
	"symbol_sudoku": [[{"_level": 0}, "_win"], [{"_level": 2}, "_win"]],
	"pip_platformer": [[{"tumbles": 3}, "_die"], [{"tumbles": 3}, "_win"], [{"tumbles": 0}, "_win"]],
}


func _ready() -> void:
	for id: String in ENDS:
		var out: Array[String] = []
		for end: Array in ENDS[id]:
			var scene: Node = (load(MinigameSpots.minigames()[id]["scene"]) as PackedScene).instantiate()
			MinigameLink.start_here(get_tree(), id, func() -> void: pass)
			add_child(scene)
			for i in 5:
				await get_tree().process_frame
			var game := scene
			if not game.has_method(end[1]):
				for c in scene.find_children("*", "", true, false):
					if c.has_method(end[1]):
						game = c
			if id == "pip_platformer":
				game.play_level("res://data/platformer/levels/level_01.json")
				await get_tree().process_frame
			for key: String in end[0]:
				if key.contains("."):
					game.get(key.get_slice(".", 0)).set(key.get_slice(".", 1), end[0][key])
				else:
					game.set(key, end[0][key])
			if end[1] == "_die":
				game.call(end[1], "fall")
			else:
				game.call(end[1])
			out.append("%s %s" % [MinigameLink.how_it_went()["how"], MinigameLink.how_it_went()["score"]])
			MinigameLink.drop()
			scene.queue_free()
			await get_tree().process_frame
		print("ENDS ", id, ": ", ", ".join(out))
	get_tree().quit()
