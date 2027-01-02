extends Node3D
## The six in trouble, side by side, in the clips they might use: cast.tscn -- <out.jpg>
const WHO: Array[Dictionary] = [{"creature": "rabbit_gent_bright"}, {"creature": "goose"}, {"creature": "bat_bright", "height": 0.75}]
func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfe0d8")
	add_child(env)
	for i in WHO.size():
		for k in 3:
			var body := TownFolk.body_for(WHO[i])
			body.action = ["idle", "cheer", "wave"][k]
			add_child(body)
			TownFolk.dress(body, WHO[i])
			body.position = Vector3((i - 1) * 1.6, 1.3 - k * 1.45, 0)
			body.rotation.y = [0.3, 0.3, 0.3][k]
			body.set_process(false)
			body._process(0.55)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.0
	cam.position = Vector3(0, 0.3, 8)
	add_child(cam)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0])
	get_tree().quit()
