extends Node
## How fast Pip goes at a full run over the wild, by how steep it is and what is underfoot, up and down.
##   godot --headless --fixed-fps 60 --path . res://scratch/district_loading/slopes.tscn


func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	town.call("set_tide", "low", true)
	town.set_physics_process(false)
	var g: TownGround = town.get("ground")
	var pip: TownWalker = town.get("pip")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var rows := {}
	for n in 260:
		var at := Vector2(rng.randf() * g.size.x, rng.randf() * g.size.y)
		if n % 5 == 0:
			var w: Dictionary = g.ways[rng.randi() % g.ways.size()]
			at = (w["line"] as PackedVector2Array)[rng.randi() % (w["line"] as PackedVector2Array).size()]
		if g.height(at) < g.level + 0.5:
			continue
		town.call("put_pip", at)
		await get_tree().physics_frame
		var dir := Vector2.from_angle(rng.randf() * TAU)
		for i in 40:
			var was := pip.position
			town.call("step", dir, 1.0 / 60.0)
			var along := Vector2(pip.position.x - was.x, pip.position.z - was.z).length()
			if i < 25 or along < 0.01:
				continue
			var rise := snappedf((pip.position.y - was.y) / along, 0.25)
			var key := "%s %+.2f" % ["rough" if pip.under == town.get("_land") else "road ", rise]
			var row: Array = rows.get_or_add(key, [0, 0.0])
			row[0] += 1
			row[1] += along * 60.0
	var keys := rows.keys()
	keys.sort()
	for k: String in keys:
		print("%s up a metre: %.1f m/s (%d steps)" % [k, rows[k][1] / rows[k][0], rows[k][0]])
	get_tree().quit()
