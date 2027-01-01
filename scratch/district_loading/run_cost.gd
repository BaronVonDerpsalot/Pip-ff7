extends Node
## What each script of The Divide costs while Pip runs 20 m in it: the longest single step and the mean, in milliseconds.
##   godot --headless --path . res://scratch/district_loading/run_cost.tscn -- [--from=59,-12]


func _ready() -> void:
	get_tree().current_scene = null
	var from := Vector2(59, -12)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = Vector2(float(a.get_slice("=", 1).get_slice(",", 0)), float(a.get_slice(",", 1)))
	var town := (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	town.set("alone", false)
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	town.call("put_pip", from)
	town.call("_follow", 1.0, true)
	town.process_mode = Node.PROCESS_MODE_DISABLED
	var rows := {}
	for turn in 150:
		var t0 := Time.get_ticks_usec()
		town.call("step", Vector2(0, 1), 1.0 / 60.0)
		_add(rows, "step", t0)
		for n: Node in [town] + town.find_children("*", "", true, false):
			for f: String in ["_physics_process", "_process"]:
				if n.get_script() == null or not n.has_method(f) or not (n.is_processing() if f == "_process" else n.is_physics_processing()):
					continue
				t0 = Time.get_ticks_usec()
				n.call(f, 1.0 / 60.0)
				_add(rows, "%s %s" % [(n.get_script() as Script).resource_path.get_file(), f], t0)
		await get_tree().physics_frame
	var names := rows.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return rows[a][1] > rows[b][1])
	for k: String in names.slice(0, 12):
		print("  longest %5.1f  mean a frame %5.2f  %s" % [rows[k][0], rows[k][1] / 150.0, k])
	get_tree().quit()


func _add(rows: Dictionary, what: String, t0: int) -> void:
	var took := (Time.get_ticks_usec() - t0) / 1000.0
	var row: Array = rows.get_or_add(what, [0.0, 0.0])
	rows[what] = [maxf(row[0], took), float(row[1]) + took]
