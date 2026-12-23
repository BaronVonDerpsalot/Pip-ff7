extends Node
## Headless and quick: what is in the camera's view at each square, by kind, and how many draw calls it can come down to, since
## Forward+ joins neighbours with the same mesh and material (THE-314).
##   godot --headless --path . res://scratch/perf/in_view.tscn -- --nocap --no-crash-log --at=OC.c,C [--list]

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	_run.call_deferred(w)


func _run(w: Node) -> void:
	w.set("debug_frozen", true)
	w.call("_skip_story_triggers")
	w.set("slice_ms", 100.0)
	var ids := "OC.c,C"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			ids = a.get_slice("=", 1)
	var pip: Node3D = w.get("_pip")
	var cam: Camera3D = w.get("_cam")
	for id in ids.split(","):
		var sq: Dictionary = w.get("squares")[id]
		var c: Vector2 = sq["c"] + Vector2(0, float(sq["r"]) * 0.55)
		pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
		w.set("_cam_focus", Vector3.INF)
		w.set("_cam_yaw", 0.0)
		w.call("_update_stream", true)
		var quiet := 0
		while quiet < 90:
			await get_tree().process_frame
			quiet = 0 if w.get("_building") or not (w.get("_queue") as Array).is_empty() or not w.call("ground_cover_ready", c) or not w.get("_preloaded") else quiet + 1
		var kinds := {}
		var looks := {}
		var total := 0
		var surfaces := 0
		var planes := cam.get_frustum()
		for g: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree() or g.get_world_3d() != cam.get_world_3d() or not _seen(planes, g.global_transform * g.get_aabb()):
				continue
			var oid := g.get_instance_id()
			var far := cam.global_position.distance_to(g.global_transform * g.get_aabb().get_center())
			if (g.visibility_range_end > 0.0 and far > g.visibility_range_end) or far < g.visibility_range_begin:
				continue
			total += 1
			var key := _kind(g, w)
			var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else ((g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D else null)
			var n := mesh.get_surface_count() if mesh != null else 1
			if not kinds.has(key):
				kinds[key] = {"n": 0, "s": 0, "looks": {}, "shade": 0}
			kinds[key]["n"] += 1
			kinds[key]["s"] += n
			kinds[key]["shade"] += int(g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			surfaces += n
			for i in n:
				var m: Material = g.material_override if g.material_override != null else ((g as MeshInstance3D).get_active_material(i) if g is MeshInstance3D else null)
				var look := [mesh, i, m] if g is MeshInstance3D and (g as MeshInstance3D).skin == null else [oid, i]
				looks[look] = true
				kinds[key]["looks"][look] = true
		print("VIEW %s: %d things, %d surfaces, %d looks" % [id, total, surfaces, looks.size()])
		var order := kinds.keys()
		order.sort_custom(func(a: String, b: String) -> bool: return kinds[a]["s"] > kinds[b]["s"])
		for k: String in order.slice(0, 26):
			print("  KIND %-44s things %4d surfaces %4d looks %4d casting %d" % [k, kinds[k]["n"], kinds[k]["s"], (kinds[k]["looks"] as Dictionary).size(), kinds[k]["shade"]])
	get_tree().quit()


## Our own look at the frustum: a headless renderer has no sizes for most meshes and finds nothing.
func _seen(planes: Array[Plane], box: AABB) -> bool:
	for p in planes:
		if p.is_point_over(box.get_support(-p.normal)):
			return false
	return true


func _kind(g: GeometryInstance3D, w: Node) -> String:
	if g is MultiMeshInstance3D:
		return "MultiMesh under " + String(g.get_parent().name).rstrip("0123456789@")
	if g.is_in_group(Quality.GROUP_INK):
		return "ink line"
	if not g is MeshInstance3D:
		return g.get_class()
	var n: Node = g
	while n != null and n != w:
		if n.get_script() != null:
			return (n.get_script() as Script).resource_path.get_file()
		if n.scene_file_path != "":
			return n.scene_file_path.get_file()
		n = n.get_parent()
	var mesh := (g as MeshInstance3D).mesh
	var m := g.material_override
	return "%s, %s" % [mesh.get_class() if mesh != null else "-", (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial and (m as ShaderMaterial).shader != null else (m.get_class() if m != null else "-")]
