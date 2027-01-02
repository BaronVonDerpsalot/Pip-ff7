extends Node3D
## Bodies in an outfit side by side, front and back: ... dressed.tscn -- <out.jpg> <outfit> <creature[:hue]> ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfe0d8")
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var n := a.size() - 2
	for i in n:
		for back in 2:
			var c := a[i + 2].split(":")
			var who := {"creature": c[0], "height": 1.1, "outfit": a[1]}
			if c.size() > 1: who["hue"] = float(c[1])
			var body := DivideFolk.body_for(who)
			body.action = "idle"
			add_child(body)
			DivideFolk.dress(body, who)
			body.position = Vector3(i * 1.1 - (n - 1) * 0.55, -back * 1.45, 0)
			body.rotation.y = 0.35 + back * 2.6
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.0
	cam.position = Vector3(0, -0.1, 6)
	add_child(cam)
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(a[0])
	get_tree().quit()
