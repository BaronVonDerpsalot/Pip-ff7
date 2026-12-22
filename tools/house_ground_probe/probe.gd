extends "res://scripts/wickwater_3d.gd"
## Do Wickwater's houses stand on the ground that is drawn (THE-285)? Builds every square and street, then compares each
## house's base with the ground mesh under its corners, not with the height function, which the mesh only approximates.
##   godot --headless --path . res://tools/house_ground_probe/probe.tscn -- [--worst=40]
##   xvfb-run godot --path . res://tools/house_ground_probe/probe.tscn -- --views=<json> --out=<dir>
## A view is {"name", "at": [x, z] looked at, "from": [x, z], "up": metres above the ground there, "fov"}.

const MAX_GAP := 0.25     # daylight under a corner, in metres
const MAX_SUNK := 1.3     # and how deep the uphill side may be dug in: doors must stay clear


func _run_flags(_args: PackedStringArray) -> void:
	if _arg_value("--views=") != "":
		_views.call_deferred()
	else:
		_measure.call_deferred()


func _measure() -> void:
	if not await _build_all():
		print("FAIL the world did not build in time")
		get_tree().quit(1)
		return
	var rows: Array[Dictionary] = []
	var feet: Array[Dictionary] = []
	for mi in get_tree().get_nodes_in_group(&"footing"):
		var m := mi as MeshInstance3D
		feet.append({"at": Vector2(m.global_position.x, m.global_position.z), "low": m.global_position.y - (m.mesh as BoxMesh).size.y * 0.5})
	print("FOOTINGS ", feet.size())
	for id: String in _chunks:
		for b: Dictionary in _chunks[id]["blockers"]:
			if not b.has("house"):
				continue
			var c: Vector2 = b["c"]
			var half := float(b["house"]) * 0.45
			var rot := deg_to_rad(float(b["face"]))
			var base := _ground_y(c.x, c.y) + float(b.get("lift", 0.0))
			var foot := base
			for f: Dictionary in feet:
				if (f["at"] as Vector2).distance_to(c) < 0.1:
					foot = f["low"]
			var lo := INF
			var hi := -INF
			for sx in [-1.0, 0.0, 1.0]:
				for sz in [-1.0, 0.0, 1.0]:
					var g := _drawn_y(c + Vector2(sx * half, sz * half).rotated(-rot))
					lo = minf(lo, g)
					hi = maxf(hi, g)
			rows.append({"id": id, "c": c, "gap": foot - lo, "sunk": hi - base, "slope": hi - lo})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] > b["gap"])
	var floating := rows.filter(func(r: Dictionary) -> bool: return r["gap"] > MAX_GAP)
	var sunk := rows.filter(func(r: Dictionary) -> bool: return r["sunk"] > MAX_SUNK)
	print("HOUSES %d, floating by more than %.2f m: %d, dug in by more than %.1f m: %d" % [rows.size(), MAX_GAP, floating.size(), MAX_SUNK, sunk.size()])
	var worst := int(_arg_value("--worst=")) if _arg_value("--worst=") != "" else 15
	for r in rows.slice(0, worst):
		print("  gap %.2f sunk %.2f slope %.2f  %s at %.0f,%.0f" % [r["gap"], r["sunk"], r["slope"], r["id"], r["c"].x, r["c"].y])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sunk"] > b["sunk"])
	for r in rows.slice(0, 5):
		print("  deepest: sunk %.2f gap %.2f %s at %.0f,%.0f" % [r["sunk"], r["gap"], r["id"], r["c"].x, r["c"].y])
	print("PROBE %s" % ("OK" if floating.is_empty() and sunk.is_empty() else "FAIL"))
	get_tree().quit(0 if floating.is_empty() and sunk.is_empty() else 1)


func _views() -> void:
	slice_ms = 400.0   # a picture run needn't keep a frame rate while it builds
	var out := _arg_value("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	for v: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(_arg_value("--views="))):
		var at := _v2(v["at"])
		var from := _v2(v["from"])
		var pip := _v2(v.get("pip", v["at"]))
		_pip.position = Vector3(pip.x, _ground_y(pip.x, pip.y), pip.y)
		_update_stream(true)
		await _wait_ready(_ids_near(at), 200.0)
		if v.get("cover", false):
			while not ground_cover_ready(pip):
				await get_tree().process_frame
		var cam := Camera3D.new()
		add_child(cam)
		cam.fov = float(v.get("fov", 50.0))
		cam.position = Vector3(from.x, _ground_y(from.x, from.y) + float(v.get("up", 3.0)), from.y)
		cam.look_at(Vector3(at.x, _ground_y(at.x, at.y) + float(v.get("look_up", 1.5)), at.y))
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join(String(v["name"]) + ".jpg"), 0.85)
		print("SHOT ", v["name"])
		cam.queue_free()
	get_tree().quit()
