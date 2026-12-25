extends Node3D
## Pip in the kart from four sides: xvfb-run -a godot --rendering-method gl_compatibility --path . res://scratch/kart/close.tscn -- <out dir>
func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.7, 0.8, 0.85)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	add_child(sun)
	var kart := KartModel.new()
	add_child(kart)
	var body := KartBody.new()
	body.course = KartCourse.read("grey_lap")
	body.speed = 15.0
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var k := 0
	for view: Array in [[Vector3(2.4, 1.2, 0.1), 0.0], [Vector3(1.4, 1.2, 2.2), 0.0], [Vector3(-1.3, 1.3, -2.2), 1.0], [Vector3(0, 1.5, 2.6), 1.0]]:
		body.drift = int(view[1])
		for i in 40:
			kart.follow(body, view[1], 0.0, 0.0, 0.03)
			kart.position = Vector3.ZERO
		cam.look_at_from_position(view[0], Vector3(0, 0.65, 0))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/close_%d.png" % [out, k])
		k += 1
	get_tree().quit()
