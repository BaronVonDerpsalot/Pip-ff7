extends Node3D
## The hanging murk cloud alone, under xvfb, for tuning (/tmp/murk/p*.jpg).
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 0, 3.4)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.75, 0.6)
	add_child(env)
	var murk := FluidFartCloud.new()
	add_child(murk)
	for i in 10:
		await get_tree().process_frame
	murk.hang(Vector3.ZERO, 0.55)
	for k in 4:
		for i in 25:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().get_region(Rect2i(340, 60, 600, 600)).save_jpg("/tmp/murk/p%d.jpg" % k, 0.9)
	get_tree().quit()
