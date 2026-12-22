extends "res://scripts/wickwater_3d.gd"
## Is the ground Pip and the props stand on (`_ground_y`) the ground you can see? Drops a ray on the drawn land every few
## metres over the whole region and lists where the two differ by more than TOLERANCE: a hill you can't see, or one you
## sink into (THE-239). Geometry only, no pictures, under a minute:
##   godot --headless --path . res://tools/ground_match/probe.tscn -- --nocap

const STEP := 5.0
const TOLERANCE := 1.0  ## the land is drawn on a 6 m grid, so its steepest banks are a little out


func _run_flags(_args: PackedStringArray) -> void:
	_match.call_deferred()


func _process(_delta: float) -> void:
	pass  # nothing streams: only the static land is measured


func _match() -> void:
	var land: Array[Dictionary] = []
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or _pip.is_ancestor_of(mi):
			continue
		land.append({"box": mi.global_transform * mi.get_aabb(), "inv": mi.global_transform.affine_inverse(), "at": mi.global_transform, "tri": mi.mesh.generate_triangle_mesh()})
	var cells := {}
	for m in land:
		var b: AABB = m["box"]
		for x in range(floori(b.position.x / 48.0), floori(b.end.x / 48.0) + 1):
			for z in range(floori(b.position.z / 48.0), floori(b.end.z / 48.0) + 1):
				if not cells.has(Vector2i(x, z)):
					cells[Vector2i(x, z)] = []
				cells[Vector2i(x, z)].append(m)
	var tried := 0
	var off: Array[Dictionary] = []
	var reach: float = _terrain.walk_radius()
	var n := int(reach / STEP)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := boundary_c + Vector2(i, j) * STEP
			if p.distance_to(boundary_c) > reach:
				continue
			tried += 1
			var seen := -INF
			for m: Dictionary in cells.get(Vector2i(floori(p.x / 48.0), floori(p.y / 48.0)), []):
				var b: AABB = m["box"]
				if p.x < b.position.x or p.x > b.end.x or p.y < b.position.z or p.y > b.end.z or b.position.y > 30.0:
					continue  # (a cloud)
				var inv: Transform3D = m["inv"]
				var hit: Dictionary = (m["tri"] as TriangleMesh).intersect_ray(inv * Vector3(p.x, 60.0, p.y), (inv.basis * Vector3.DOWN).normalized())
				if not hit.is_empty():
					seen = maxf(seen, ((m["at"] as Transform3D) * (hit["position"] as Vector3)).y)
			var stood := _ground_y(p.x, p.y)
			# the foot of the mountain rim bends sharply, so the coarse grid is up to 1.5 m out in its last few metres
			var allowed := 1.6 if p.distance_to(boundary_c) > reach - 14.0 else TOLERANCE
			if absf(stood - seen) > allowed:
				off.append({"p": p, "by": stood - seen, "open": _walkable_ground(p)})
	off.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a["by"]) > absf(b["by"]))
	for o in off:
		print("  at %s stands %+.1f m from the drawn ground%s" % [o["p"], o["by"], "" if o["open"] else " (Pip can't walk there)"])
	# a steep bank between two of the mesh's corners is allowed to differ, as nobody stands on it
	var bad := off.filter(func(o: Dictionary) -> bool: return o["open"]).size()
	print("%s  %d of %d spots stand off the drawn ground (and %d on banks Pip can't walk)" % ["PASS" if bad == 0 else "FAIL", bad, tried, off.size() - bad])
	get_tree().quit(0 if bad == 0 else 1)
