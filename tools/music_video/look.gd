extends Node3D
## A still of the anime run and the flock meshes, to judge them: -- out=<png>

func _ready() -> void:
	var sun := Vector3(-0.4, -0.7, -0.6).normalized()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfd8c4")
	add_child(env)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.4
	cam.position = Vector3(0, 1.2, 10)
	add_child(cam)
	for k in 8:
		var pip := FilmPip.make(sun)
		add_child(pip)
		FilmPip.wake(pip)
		pip.position = Vector3(-2.6 + k * 0.75, 1.5, 0)
		pip.rotation_degrees.y = 90.0 if k < 4 else (35.0 if k < 6 else 180.0)
		var anim := pip.get_node("AnimationPlayer") as AnimationPlayer
		anim.play(&"anime/run", 0.0)
		anim.seek(k / 12.0, true)
		anim.pause()
	var x := -2.6
	for detail: float in [1.0, 0.2, 0.06, 0.02]:
		var m := await FilmPip.flock_meshes(self, sun, &"anime/run", detail)
		print("detail ", detail, " tris ", m[0].get_faces().size() / 3)
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = m[k * 3]
			mi.scale = Vector3.ONE * FilmPip.SCALE
			mi.position = Vector3(x, -0.1, 0)
			mi.rotation_degrees.y = 70.0
			add_child(mi)
			x += 0.75
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("out="))
	get_tree().quit()
