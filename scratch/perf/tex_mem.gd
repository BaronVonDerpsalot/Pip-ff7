extends Node
## What sits in video memory in Wickwater, and which pictures are the biggest. Needs a real renderer; the 3D picture is
## left undrawn, so it is quick (about a minute):
##   xvfb-run -a godot --path . --rendering-method forward_plus --resolution 480x270 res://scratch/perf/tex_mem.tscn -- --nocap --no-crash-log [--at=C,SB.c]

func _ready() -> void:
	get_viewport().disable_3d = true
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	w.set("slice_ms", 200.0)
	while not w.get("_preloaded"):
		await get_tree().process_frame
	_say("models loaded, %d ms" % Time.get_ticks_msec())
	var ids := PackedStringArray(["C", "SB.c", "OC.c", "BG.c", "RR.c"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			ids = a.get_slice("=", 1).split(",")
	var pip: Node3D = w.get("_pip")
	for id in ids:
		var c: Vector2 = w.get("squares")[id]["c"]
		pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
		w.call("_update_stream", true)
		for i in 5:
			await get_tree().process_frame
		while w.get("_building") or not (w.get("_queue") as Array).is_empty():
			await get_tree().process_frame
		_say(id)
	var rows: Array[Dictionary] = []
	_walk("res://assets", rows)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["mb"] > b["mb"])
	var kinds := {}
	for r in rows:
		kinds[r["kind"]] = kinds.get(r["kind"], 0.0) + r["mb"]
	print("TEXMEM pictures held from files, MB by kind: ", kinds)
	for r in rows.slice(0, 70):
		print("TEXMEM %5.1f MB %s %s" % [r["mb"], r["kind"], r["path"]])
	get_tree().quit()


func _say(what: String) -> void:
	print("TEXMEM %s: textures %.0f MB, buffers %.0f MB, all video %.0f MB, main memory %.0f MB" % [what,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


## Every picture file the game has open now, with what it takes.
func _walk(folder: String, rows: Array[Dictionary]) -> void:
	for f in DirAccess.get_files_at(folder):
		var path := folder.path_join(f.trim_suffix(".import"))
		if not f.ends_with(".import") or not path.get_extension() in ["png", "jpg", "webp"] or not ResourceLoader.has_cached(path):
			continue
		var img := (load(path) as Texture2D).get_image()
		rows.append({"path": path, "mb": img.get_data_size() / 1048576.0, "kind": "%s f%d" % ["packed" if img.is_compressed() else "PLAIN", img.get_format()]})
	for d in DirAccess.get_directories_at(folder):
		_walk(folder.path_join(d), rows)
