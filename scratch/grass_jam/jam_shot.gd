extends Node
## Stands Pip on open grass in Wickwater and saves screenshots with the grass jam on and off, outline strong and soft.
## godot --path . --resolution 1280x720 res://scratch/grass_jam/jam_shot.tscn -- --out=/tmp/jam [--at=x,z]
var _w: Node


func _ready() -> void:
	_w = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(_w)
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/jam"
	var at := Vector2(0, 30)
	var at_given := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--at="):
			var p := a.trim_prefix("--at=").split(",")
			at = Vector2(float(p[0]), float(p[1]))
			at_given = true
	DirAccess.make_dir_recursive_absolute(out)
	if not at_given:
		var best := 0.0
		for x in range(-80, 81, 4):
			for z in range(-20, 141, 4):
				var q := Vector2(x, z)
				var dp: float = (_w.get("_terrain") as Object).call("dmin_paved", q, _w.call("_paving_radii"))
				if dp > 8.0 and q.distance_to(_w.get("boundary_c")) < float((_w.get("_terrain") as Object).call("walk_radius")) - 10.0:
					var d: float = _w.call("_grass_density", q)
					if d > best:
						best = d
						at = q
		print("GRASS SPOT ", at, " density ", best)
	var pip: Node3D = _w.get("_pip")
	_w.set("debug_frozen", true)
	if _w.has_method("_skip_story_triggers"):
		_w.call("_skip_story_triggers")
	_w.set("load_dist", 45.0)
	_w.set("unload_dist", 70.0)
	pip.position = Vector3(at.x, _w.call("_ground_y", at.x, at.y), at.y)
	_w.set("_cam_focus", Vector3.INF)
	_w.call("_update_stream")
	for i in 600:
		await get_tree().process_frame
		if i > 60 and _w.call("ground_cover_ready", at) and (_w.get("_queue") as Array).is_empty():
			break
	for i in 20:
		await get_tree().process_frame
	print("JAM meshes: ", get_tree().get_nodes_in_group(&"grass_jam").size())
	_w.set("_cam_pitch", deg_to_rad(38.0))
	var holder: Node3D = _w.get("_tuft_holder")
	for c in holder.get_children():
		if c is MultiMeshInstance3D:
			c.visible = false
	await _snap(out + "/tufts_off_jam_on.png")
	ViewPrefs.set_grass_jam(false)
	_w.call("apply_view_prefs")
	await _snap(out + "/tufts_off_jam_off.png")
	ViewPrefs.set_grass_jam(true)
	_w.call("apply_view_prefs")
	for c in holder.get_children():
		if c is MultiMeshInstance3D:
			c.visible = true
	await _snap(out + "/tufts_on_jam_on.png")
	ViewPrefs.set_camera_distance(3)
	await _snap(out + "/cam_very_far.png")
	ViewPrefs.set_camera_distance(1)
	print("OUTLINE ", ViewPrefs.outline_width(), " ", ViewPrefs.outline_strength())
	print("DONE")
	get_tree().quit()


func _snap(path: String) -> void:
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
