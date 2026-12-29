extends "res://scripts/towns/the_divide.gd"
## The jars lighting across the bridge, from the scene's last camera.  xvfb-run ... --fixed-fps 60 jars.tscn -- --out=<folder>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false   # nothing is drawn until a shot (needs --fixed-fps)
	for i in 60:
		await get_tree().physics_frame
	folk.talking = true
	quest._look(Vector3(103.0, 4.6, 222.0), Vector3(116.0, 2.4, 205.0))
	quest._come_down()
	light_up(2.4)
	var at := 0
	for shot: int in [30, 110, 180, 240, 330]:   # frames since the gate started down
		while at < shot:
			await get_tree().process_frame
			at += 1
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/jars_%d.png" % [out, shot])
		RenderingServer.render_loop_enabled = false
		at += 1
		print(shot, " steps ", _lit_steps, " riding ", _riding, " down ", snappedf(_down, 0.01))
	get_tree().quit()
