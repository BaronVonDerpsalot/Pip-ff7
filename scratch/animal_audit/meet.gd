extends "res://scratch/divide_quest/scenes.gd"
## Somebody in The Divide, close up from a camera of its own.  --fixed-fps 60 ... meet.tscn -- --out=<dir> plashett
func plashett() -> void:
	var body: Node3D = folk.who("plashett")["body"]
	pip.put(body.global_position + Vector3(3, 0.1, 3))
	await _wait_frames(40)
	var cam := Camera3D.new()
	add_child(cam)
	for i in 3:
		var way := (body.global_basis.z.normalized()).rotated(Vector3.UP, [0.0, -0.5, -0.9][i])
		cam.look_at_from_position(body.global_position + way * 1.5 + Vector3(0, 0.95, 0), body.global_position + Vector3(0, 0.6, 0))
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for j in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/plashett_%d.jpg" % [_out, i])
