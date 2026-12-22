extends Node
## Scouts camera poses over Wickwater for the first-sight reveal (THE-247). Run with a display:
## xvfb-run -a godot --path . --resolution 960x540 res://scratch/first_sight/scout.tscn -- --out=<dir> [--lights=golden,day]

## name: camera x,y,z, look-at x,y,z, fov
const POSES := {
	"0_before": [], "a_organ": [-14, 9, 206, 6, 4, 186, 46], "b_lift": [-38, 22, 222, 4, 4, 186, 50], "c_roofs": [-80, 34, 246, -5, 4, 190, 52],
	"d_high": [-125, 40, 275, -30, 4, 208, 52], "e_down": [-138, 16, 272, -90, 3, 243, 48], "f_pip": [-133, 7, 268, -121, 1.2, 260, 46],
	"g_far": [-60, 55, 260, 0, 0, 120, 55],
}


func _ready() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


func _run() -> void:
	var out := _arg("--out=", "/tmp/fs/scout")
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/wickwater_3d.tscn")
	await get_tree().scene_changed
	var w := get_tree().current_scene
	w.set("load_dist", 150.0)
	w.set("unload_dist", 400.0)
	w.get("_story").set("links_on", false)
	w.get("_map_hud").visible = false
	var t0 := Time.get_ticks_msec()
	w.call("_update_stream", true)
	while (Time.get_ticks_msec() - t0) < 80000 and (w.get("_building") or not (w.get("_queue") as Array).is_empty() or not w.get("_preloaded")):
		await get_tree().process_frame
	print("BUILT in ", Time.get_ticks_msec() - t0, " chunks ", (w.get("_chunks") as Dictionary).size())
	var cam: Camera3D = w.get("_cam")
	for i in 5:
		await get_tree().process_frame
	for light in _arg("--lights=", "day,golden").split(","):
		w.call("_apply_light", light)
		for p: String in POSES:
			var v: Array = POSES[p]
			w.set("_cam_follow", v.is_empty())
			if not v.is_empty():
				cam.position = Vector3(v[0], v[1], v[2])
				cam.look_at(Vector3(v[3], v[4], v[5]))
				cam.fov = v[6]
			for i in (8 if v.is_empty() else 3):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%s.jpg" % [light, p]), 0.85)
			print("SHOT ", light, " ", p, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
