extends "res://scripts/towns/the_divide.gd"
## What the people add to a frame (triangles, draw calls), and big pictures.  -- --out=<dir>
func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false
	folk.hurry(); folk._arrived = true
	var out := "/tmp/cost"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1600, 900)
	for v: Array in [["landing", Vector2(58, 206), -1.1], ["fifteen", Vector2(56, 168), 0.75], ["quay", Vector2(156, 208), 0.25], ["warren", Vector2(122, 66), 0.9], ["ferry", Vector2(80, 188), -2.2]]:
		put_pip(v[1]); _yaw = v[2]; pip.look.rotation.y = _yaw + PI
		if v[0] == "ferry": _ride()
		for i in 40: await get_tree().physics_frame
		_follow(1.0, true); dressing.tick(8.0); grass.tick(v[1], 9000000)
		var row := []
		for on: bool in ([false, true]):
			folk.visible = on
			for i in 8: folk.tick(0.05, cam, pip.position)
			RenderingServer.render_loop_enabled = true
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			row.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			RenderingServer.render_loop_enabled = false
		print("COST ", v[0], " without ", row[0], " with ", row[1])
		get_viewport().get_texture().get_image().save_jpg(out + "/" + v[0] + ".jpg", 0.9)
	get_tree().quit()
