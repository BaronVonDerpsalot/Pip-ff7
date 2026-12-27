extends Node3D
## The four karts side by side from behind and in front, for a picture: xvfb-run ... res://scratch/kart/karts.tscn -- out.jpg


func _ready() -> void:
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/kart/divide_race.json"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d9e2d6")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var who: Array = [{}] + (cast["rivals"] as Array)
	var ks: Array[KartModel] = []
	for row in 2:
		for i in who.size():
			var k := KartModel.new()
			if i > 0:
				k.driver = who[i]
				var side: String = "duchess" if who[i]["side"] == "other" else who[i]["side"]
				k.colour = Color(String(cast["sides"][side]["colour"]))
				k.hat = cast["sides"][side]["hat"]
			add_child(k)
			k.fly(k.colour if i > 0 else Color("d9a520"))
			ks.append(k)
			k.position = Vector3(i * 1.7 - 2.55, 0, -row * 3.2)
			k.rotation.y = PI + 0.4 if row == 0 else 0.5
			if k.pip != null:
				k.pip.sit(0.1, 0.0, KartBody.new())
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2.4, 3.6)
	cam.look_at(Vector3(0, 0.4, -1.2))
	cam.fov = 60
	for i in 30:
		await get_tree().process_frame
	for k in ks:   # as `follow` does, once they are sat down
		if k.rider != null:
			k._put_on()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.9)
	get_tree().quit()
