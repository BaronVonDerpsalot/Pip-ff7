extends Node
## How long each piece of building a Tidesend district holds the game up, and what the district leaves in memory (docs/recipes/district-joins.md).
##   godot --headless --path . res://scratch/district_loading/build_cost.tscn -- --of=divide,quay

const Town := preload("res://scripts/towns/grey_town.gd")


func _ready() -> void:
	get_tree().current_scene = null
	var ids := ["divide", "quay"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--of="):
			ids = Array(a.trim_prefix("--of=").split(","))
	var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
	Town.time_pieces = true
	for id: String in ids:
		Town.pieces.clear()
		var mem := OS.get_static_memory_usage()
		var nodes := get_tree().get_node_count()
		var t0 := Time.get_ticks_usec()
		var scene := load(maps["districts"][id]["scene"]) as PackedScene
		var t1 := Time.get_ticks_usec()
		var town := scene.instantiate()
		var joins := []
		for j: Dictionary in maps["joins"]:
			for e: Array in [[j["a"], j["b"]], [j["b"], j["a"]]]:
				if e[0][0] == id:
					joins.append({"exit": e[0][1], "to": e[1][0], "to_exit": e[1][1]})
		town.set("joins", joins)
		town.set("alone", false)
		town.set("gently", true)
		town.set("slice", 6)
		var t2 := Time.get_ticks_usec()
		town.set("_piece_from", Time.get_ticks_usec())
		add_child(town)
		print("== %s: load %.0f ms, instantiate %.0f, first frame %.0f" % [id, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
		var frames := 0
		while not bool(town.get("built")):
			await get_tree().process_frame
			frames += 1
		print("built in %.1f s, %d frames" % [(Time.get_ticks_usec() - t2) / 1e6, frames])
		town.set("_piece_from", Time.get_ticks_usec())
		await town.call("stand_next_door", Vector2(500, 0))
		print("stood in %.1f s; %d nodes, %d MB" % [(Time.get_ticks_usec() - t2) / 1e6, get_tree().get_node_count() - nodes, (OS.get_static_memory_usage() - mem) / 1000000])
		var rows := []
		var whole := 0.0
		for at: String in Town.pieces:
			rows.append([Town.pieces[at][0], Town.pieces[at][1], Town.pieces[at][2], at])
			whole += Town.pieces[at][1]
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("main thread %.0f ms in all; the longest pieces:" % whole)
		for r: Array in rows.slice(0, 16):
			print("  %6.1f ms  (all %6.0f, %4d)  %s" % r)
		for k in 2:
			t0 = Time.get_ticks_usec()
			town.call("move_to", Vector2(300, 0) * k)
			t1 = Time.get_ticks_usec()
			await get_tree().physics_frame
			await get_tree().physics_frame
			print("move_to %.1f ms" % ((t1 - t0) / 1000.0))
		t0 = Time.get_ticks_usec()
		town.call("_tuck")
		print("tuck %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		t0 = Time.get_ticks_usec()
		town.call("fall_asleep")
		print("fall_asleep %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	get_tree().quit()
