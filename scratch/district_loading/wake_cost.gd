extends "res://scratch/district_loading/build_cost.gd"
## What each script of a district costs in its first step after Pip walks in: that step once came to 112 ms in The Divide.


func _ready() -> void:
	get_tree().current_scene = null
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	var town := (load(maps["districts"]["divide"]["scene"]) as PackedScene).instantiate()
	town.set("alone", false)
	town.set("gently", true)
	town.set("slice", 50)
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	await town.call("stand_next_door", Vector2.ZERO)
	Music.ensure(self)   # in the game something is always on already
	for i in 30:
		await get_tree().process_frame
	town.call("fall_asleep")
	town.call("wake", town.call("hand_over"))
	town.process_mode = Node.PROCESS_MODE_DISABLED
	for turn in 2:
		var rows := []
		for n: Node in [town] + town.find_children("*", "", true, false):
			for f: String in ["_physics_process", "_process"]:
				if n.get_script() == null or not n.has_method(f) or not (n.is_processing() if f == "_process" else n.is_physics_processing()):
					continue
				var t0 := Time.get_ticks_usec()
				n.call(f, 1.0 / 60.0)
				rows.append([(Time.get_ticks_usec() - t0) / 1000.0, f, n.name, (n.get_script() as Script).resource_path.get_file()])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("== step %d, %d scripts" % [turn + 1, rows.size()])
		for r: Array in rows.slice(0, 9):
			print("  %6.1f ms  %s of %s (%s)" % r)
	var t := Time.get_ticks_usec()
	var n_anims := 0
	for a: AnimationPlayer in town.find_children("*", "AnimationPlayer", true, false):
		a.advance(0.0)
		n_anims += 1
	print("%d animation players, first step %.1f ms" % [n_anims, (Time.get_ticks_usec() - t) / 1000.0])
	t = Time.get_ticks_usec()
	for i in 3:
		await get_tree().process_frame
	print("whatever was put off to the next frame %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	# then the engine's own work, one child at a time
	var kids := town.get_children().filter(func(n: Node) -> bool: return n.process_mode == Node.PROCESS_MODE_INHERIT)
	for n: Node in kids:
		n.process_mode = Node.PROCESS_MODE_DISABLED
	t = Time.get_ticks_usec()
	town.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 3:
		await get_tree().process_frame
	print("the town itself %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	Engine.max_fps = 0
	for n: Node in kids:
		t = Time.get_ticks_usec()
		n.process_mode = Node.PROCESS_MODE_INHERIT
		for i in 2:
			await get_tree().process_frame
		var took := (Time.get_ticks_usec() - t) / 1000.0
		if took > 17.0:
			print("  %6.1f ms  %s, %d nodes" % [took, n, n.find_children("*", "", true, false).size()])
	get_tree().quit()
