extends Node
## The Divide's arrival under whichever renderer this run was started with. -- --out=<png>

func _ready() -> void:
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	reparent(get_tree().root)
	get_tree().current_scene = null
	GameState.reset()
	GameState.towns["divide"] = {"heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1,
			"dv_tolliver_gate": 1, "dv_tad_flypast": 1}}
	get_tree().change_scene_to_file("res://scenes/grey/tidesend.tscn")
	await get_tree().create_timer(10.0).timeout
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	var out := "/tmp/vk/shot.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	get_viewport().get_texture().get_image().save_png(out)
	print("RENDERER ", RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_current_rendering_driver_name())
	get_tree().quit()
