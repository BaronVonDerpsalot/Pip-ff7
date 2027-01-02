extends Node3D
## The Quay's two new animals in the shared clips: bodies.tscn -- <out.jpg>
func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cfe0d8")
	add_child(env)
	var clips := ["idle", "walk", "talk", "wave", "cheer"]
	for row in 2:
		for i in clips.size() + 1:
			var body := KitCreature.new()
			body.creature = ["hesper_bright", "keel_bright"][row]
			body.height = 1.1
			body.action = clips[mini(i, clips.size() - 1)] if i < clips.size() else "idle"
			add_child(body)
			body.position = Vector3(i * 1.15 - 2.9, -row * 1.45, 0)
			body.rotation.y = 0.35 if i < clips.size() else 2.9
			body.set_process(false)
			body._process(0.55)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.2
	cam.position = Vector3(0, -0.15, 6)
	add_child(cam)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0])
	get_tree().quit()
