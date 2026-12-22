extends Node
## Headless count of what Wickwater draws once its first chunks are built (THE-266). Run:
##   godot --headless --path . res://scratch/perf/counts.tscn -- --bench
## Any argument after `--` keeps the run off the player's autosave.

func _ready() -> void:
	var w := (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(w)
	var t := Time.get_ticks_msec()
	await get_tree().create_timer(5.0).timeout
	while (w.get("_building") or not (w.get("_queue") as Array).is_empty()) and Time.get_ticks_msec() - t < 200000:
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(5.0).timeout
	var materials := {}
	var by_shader := {}
	var meshes := 0
	for mi: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		meshes += 1
		for i in mi.mesh.get_surface_count():
			var m: Material = mi.material_override if mi.material_override != null else mi.get_active_material(i)
			if materials.has(m):
				continue
			materials[m] = true
			var shader := (m as ShaderMaterial).shader if m is ShaderMaterial else null
			var key := shader.resource_path.get_file() if shader != null else "other"
			by_shader[key] = int(by_shader.get(key, 0)) + 1
	print("COUNT %d meshes, %d distinct materials: %s" % [meshes, materials.size(), by_shader])
	get_tree().quit()
