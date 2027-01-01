extends Node
## Tries every way a player might get past the murk on the sea road: running at it, at its ends, and turning the tide while leaning on it.
func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/sluice.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	town.held = true
	var g: TownGround = town.ground
	var pip: TownWalker = town.pip
	var s: Dictionary = g.stops[0]
	print("stop ", s["a"], " ", s["b"], " y ", s["y"])
	var through := {}
	for tide in ["low", "mid", "high"]:
		town.set_tide(tide, true)
		for i in 4:
			await get_tree().physics_frame
		for x in range(-8, 9):
			for turn: float in [-1.1, -0.6, 0.0, 0.6, 1.1]:
				town.put_pip(Vector2(196.0 + x, 22.0))
				var dir := Vector2.UP.rotated(turn)
				for i in 240:
					pip.walk(dir if i < 60 else (Vector2.UP if i < 150 else dir), 6.9 * 1.6, 1.0 / 60.0)
				if pip.position.z < 9.0:
					through["%s run x %d turn %.1f" % [tide, x, turn]] = pip.position
		for x in range(-5, 6):
			town.put_pip(Vector2(196.0 + x, 18.0))
			for i in 60:
				pip.walk(Vector2.UP, 6.9, 1.0 / 60.0)
			for t in ["low", "mid", "high", "mid", "low", tide]:
				town.held = false
				town.set_tide(t, true)
				town.held = true
				for i in 3:
					await get_tree().physics_frame
				for i in 40:
					pip.walk(Vector2.UP, 6.9, 1.0 / 60.0)
				if pip.position.z < 9.0:
					through["%s spam x %d to %s" % [tide, x, t]] = pip.position
					break
	print(through.size(), " ways past")
	for k in through.keys().slice(0, 25):
		print("  ", k, " -> ", through[k].snappedf(0.1))
	get_tree().quit()
