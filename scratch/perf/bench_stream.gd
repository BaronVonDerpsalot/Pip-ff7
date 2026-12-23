extends Node
## What one look round for districts to load costs (THE-314). Headless.
## godot --headless --path . res://scratch/perf/bench_stream.tscn -- --nocap --no-crash-log

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	await get_tree().create_timer(14.0).timeout
	w.set("debug_frozen", true)
	w.set_process(false)
	var kinds := {}
	for d: Dictionary in w.call("_defs"):
		kinds[d["kind"]] = kinds.get(d["kind"], 0) + 1
	print("STREAM defs ", kinds, " chunks ", (w.get("_chunks") as Dictionary).size(), " queue ", (w.get("_queue") as Array).size())
	for what: String in ["_update_stream", "_refresh_active"]:
		var t0 := Time.get_ticks_usec()
		for i in 50:
			if what == "_update_stream":
				w.call(what, true)
			else:
				w.call(what)
		print("STREAM %s %.2f ms" % [what, (Time.get_ticks_usec() - t0) / 50000.0])
	var got: Array = (w.get("_chunks") as Dictionary).keys()
	got.sort()
	print("STREAM set ", got.size(), " ", hash(got))
	get_tree().quit()
