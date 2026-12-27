extends "res://scripts/towns/the_divide.gd"
## Where the quest's places are, in numbers: godot --headless --path . res://scratch/divide_quest/where.tscn
func _ready() -> void:
	super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	for h in _find_hinges():
		print("hinge ", h["foot"], " dir ", h["dir"], " sea ", h["sea"], " post ", h["post"], " y ", h["y"])
	for p in _houses.placed:
		if p["model"] in ["winch_house", "tenement", "longhouse", "warren"]:
			print(p["model"], " c ", p["c"], " node ", (p["node"] as Node3D).transform if p.has("node") else "")
	for n in _houses.get_children():
		if n.has_meta("model") and n.get_meta("model") in ["winch_house"]:
			print("winch ", (n as Node3D).transform)
	for d in _houses.doors:
		if (d["at"] as Vector3).distance_to(Vector3(114, 1, 198)) < 9:
			print("winch door ", d)
	for state: Array in [["low", false]]:
		ground.freed = state[1]
		set_tide(state[0], true)
		await _settle()
		var f: Dictionary = _flood(_first_step())["dist"]
		print("--- ", state, " cells ", f.size())
		for z in range(180, 212):
			var row := ""
			for x in range(80, 126):
				var v := Vector2(x, z)
				var c := "."
				if f.has(Vector3i(x, z, 0)): c = "#"
				elif ground.house_at(v) >= 0: c = "H"
				elif ground.can_walk(v): c = "o"
				elif ground.water_at(v) > 0: c = "~"
				row += c
			print("%d %s" % [z, row])
	get_tree().quit()
