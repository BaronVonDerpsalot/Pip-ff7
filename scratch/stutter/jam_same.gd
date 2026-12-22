extends Node
## THE-266: the sliced grass jam gives the same mesh as the old one-frame build, and no slice runs long.
## godot --headless --path . res://scratch/stutter/jam_same.tscn -- --no-crash-log
## Prints a hash and size per tile: run it on two commits and compare, or read `worst slice`.

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	w.set("debug_frozen", true)
	w.set("stream_frozen", true)
	var holder: Node3D = w.get("_tuft_holder")
	var tiles: Array = (w.get("_tuft_pending") as Array).slice(0)
	(w.get("_tuft_pending") as Array).clear()
	tiles.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	tiles = tiles.slice(0, 25)
	var one_frame := not "_jam_todo" in w
	var worst := 0
	var over := 0
	var frames := 0
	for o: Vector2 in tiles:
		if one_frame:
			var t := Time.get_ticks_usec()
			w.call("_add_grass_jam", holder, o)
			worst = maxi(worst, Time.get_ticks_usec() - t)
			frames += 1
		else:
			(w.get("_jam_todo") as Array).append(o)
			while not (w.get("_jam_todo") as Array).is_empty():
				var t := Time.get_ticks_usec()
				w.call("_jam_stream")
				var took := Time.get_ticks_usec() - t
				worst = maxi(worst, took)
				over += int(took > 4000)
				frames += 1
	print("JAM worst slice %.1f ms, %d slices, %d over 4 ms" % [worst / 1000.0, frames, over])
	for n: Node in get_tree().get_nodes_in_group(&"grass_jam"):
		var a := (n as MeshInstance3D).mesh.surface_get_arrays(0)
		# the old build shares corners through an index, or not: compare the unrolled triangles
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var sum_v := Vector3.ZERO
		var sum_n := Vector3.ZERO
		var sum_c := 0.0
		for i in v.size():
			sum_v += v[i].abs()
			sum_n += nn[i] * (1.0 + i % 7)
			sum_c += c[i].g
		print("TILE %s %d v%.1v n%.0v c%.1f" % [(n as Node3D).position, v.size(), sum_v, sum_n, sum_c])
	get_tree().quit()
