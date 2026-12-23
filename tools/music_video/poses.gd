extends Node3D
## A sheet of FilmPose's poses, front and from the side: -- out=<png>

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfd8c4")
	add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.0
	cam.position = Vector3(5.1, -1.7, 10)
	add_child(cam)
	var i := 0
	for pose in FilmPose.NAMES:
		for side in 2:
			var pip := FilmPip.make(Vector3(-0.4, -0.7, -0.6).normalized())
			add_child(pip)
			FilmPip.wake(pip)
			pip.position = Vector3((i % 8) * 1.45, -(i / 8) * 3.0 + (0.0 if side == 0 else -1.45), 0)
			pip.rotation_degrees.y = 0.0 if side == 0 else 70.0
			var p: FilmPose = pip.get_meta(&"pose")
			p.on = {pose: 1.0}
			p.now = 0.2
		var l := Label3D.new()
		l.text = pose
		l.pixel_size = 0.006
		l.modulate = Color.BLACK
		l.outline_size = 0
		l.position = Vector3((i % 8) * 1.45, -(i / 8) * 3.0 - 0.2, 1)
		add_child(l)
		i += 1
	for f in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("out="))
	get_tree().quit()
