extends "res://scripts/towns/the_divide.gd"
## The toll hut and the causeway from straight above.  xvfb-run ... above.tscn -- --out=<file>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp/above.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false   # nothing is drawn until the shot (needs --fixed-fps)
	await _settle()
	set_process(false)
	set_physics_process(false)
	_hint.visible = false
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 46.0
	cam.look_at_from_position(Vector3(36, 80, 206), Vector3(36, 0, 206), Vector3.FORWARD)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
