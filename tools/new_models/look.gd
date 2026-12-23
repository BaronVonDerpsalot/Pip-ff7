extends Node
## Pictures of the new models where they stand in Wickwater (THE-293). For each square: one from above, then each of its new things.
## `xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 10
## --resolution 960x540 res://tools/new_models/look.tscn -- --out=/tmp/look --squares=A,CH.d1`. `--folk` adds the passers-by,
## `--only=<id>` keeps to one model and `--turn=` looks at it from another side. `--old` switches every new model off.
## Set XDG_DATA_HOME to a scratch folder.

const PLACE := "res://scenes/wickwater_3d.tscn"


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	var out := _arg("--out=", "/tmp/look")
	DirAccess.make_dir_recursive_absolute(out)
	get_tree().current_scene = null
	GameState.reset()
	for flag: String in ["lm_welcomed", "firefly_joined"]:
		GameState.set_flag(flag, true)
	NewModels.set_all(not OS.get_cmdline_user_args().has("--old"))
	get_tree().change_scene_to_file(PLACE)
	await get_tree().scene_changed
	var w := get_tree().current_scene
	w.get("_story").set("links_on", false)
	w.set("_cam_follow", false)
	for layer: Node in w.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 45.0
	w.add_child(cam)
	for id: String in _arg("--squares=", "A").split(","):
		var sq: Dictionary = {}
		for s: Dictionary in (w.get("layout") as Dictionary)["squares"]:
			if s["id"] == id:
				sq = s
		var c := Vector2(sq["c"][0], sq["c"][1])
		var pip: Node3D = w.get("_pip")
		pip.position = Vector3(c.x, w.call("_ground_y", c.x, c.y), c.y)
		for i in 900:
			await get_tree().process_frame
			var ch: Dictionary = (w.get("_chunks") as Dictionary).get(id, {})
			if ch.get("state", "") == "ready":
				break
		print("SQUARE %s: %s" % [id, (w.get("_chunks") as Dictionary).get(id, {}).get("state", "none")])
		for i in 12:
			await get_tree().process_frame
		cam.make_current()
		var r: float = sq["r"]
		await _shot(cam, pip.position, 35.0, r * 1.7, r * 1.0, "%s/%s" % [out, id])
		var seen := {}
		var things: Array[Node] = get_tree().get_nodes_in_group(NewModels.GROUP)
		if OS.get_cmdline_user_args().has("--folk"):
			for n: Dictionary in w.get("_active_npcs"):
				var body := n.get("node") as Node3D
				if body != null and body.scene_file_path.get_file().get_basename().trim_suffix("_live") in NewModels.VILLAGERS:
					body.set_meta("new_model", body.scene_file_path.get_file().get_basename().trim_suffix("_live"))
					things.append(body)
		for thing: Node3D in things:
			var what: String = thing.get_meta("new_model")
			if (_arg("--only=", what) != what) or seen.has(what) or Vector2(thing.global_position.x - c.x, thing.global_position.z - c.y).length() > r + 8.0:
				continue
			seen[what] = true
			var box: AABB = w.call("_aabb", thing, Transform3D.IDENTITY)
			var big := maxf(box.size.y, box.size.x) if not what in NewModels.VILLAGERS else 1.6
			print("  %s at %s, %.1f high" % [what, thing.global_position, box.size.y])
			await _shot(cam, thing.global_position + Vector3(0, big * 0.4, 0), rad_to_deg(thing.global_rotation.y) + float(_arg("--turn=", "28")), big * 1.9 + 1.0, big * 0.7,
					"%s/%s_%s" % [out, id, what])
	get_tree().quit()


func _shot(cam: Camera3D, at: Vector3, from: float, far: float, up: float, file: String) -> void:
	cam.look_at_from_position(at + Vector3(sin(deg_to_rad(from)) * far, up, cos(deg_to_rad(from)) * far), at)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(file + ".jpg", 0.85)
