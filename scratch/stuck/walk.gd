extends Node
## Runs him along every open way of a plain district and off centre, and says where he is on bare mud or stops short.
func _ready() -> void:
	var town: Node3D = (load("res://scenes/grey/market.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	town.held = true
	var g: TownGround = town.ground
	var pip: TownWalker = town.pip
	for tide in ["low", "mid", "high"]:
		town.set_tide(tide, true)
		for i in 4:
			await get_tree().physics_frame
		for w in g.ways:
			if w["kind"] != "planks" or not g.is_open(w):
				continue
			for off: float in [-2.8, 0.0, 2.8]:
				for back in [false, true]:
					var line: PackedVector2Array = w["line"].duplicate()
					if back:
						line.reverse()
					var path := PackedVector2Array()
					for i in line.size():
						var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
						path.append(line[i] + d * off)
					town.put_pip(path[0])
					var mud := 0
					var at := Vector2.ZERO
					var k := 1
					var t := 0
					var why := ""
					while k < path.size() and t < 3000:
						var here := Vector2(pip.position.x, pip.position.z)
						if here.distance_to(path[k]) < 0.7:
							k += 1
							continue
						var was := here
						pip.walk(path[k] - here, 6.9, 1.0 / 60.0)
						t += 1
						if pip.under == town._land and g.soft(Vector2(pip.position.x, pip.position.z)):
							mud += 1
							at = here
						if t > 20 and was.distance_to(Vector2(pip.position.x, pip.position.z)) < 0.01:
							why = "stopped at %s h %.2f, heading for %s" % [here.round(), pip.position.y, path[k].round()]
							break
					if mud > 5 or why != "":
						print("%s %s off %.1f %s: mud frames %d last %s %s" % [tide, w["id"], off, "back" if back else "fwd", mud, at.round(), why])
	print("done")
	get_tree().quit()
