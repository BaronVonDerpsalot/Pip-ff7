extends "res://scripts/towns/the_divide.gd"
## Knocks the murk out of the Archduke and, under xvfb, takes pictures of it hanging and going back in (/tmp/murk).
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	var n: Dictionary = folk.who("archduke")
	put_pip(Vector2(n["pos"].x, n["pos"].z + 2.2))
	set_process(false)
	set_physics_process(false)
	var head: Vector3 = folk._head(n)
	cam.look_at_from_position(head + Vector3(1.0, 0.8, 4.2), head + Vector3(0.4, -0.2, 0))
	cam.current = true
	folk.view = [cam.global_position, head]
	for i in 12:
		await get_tree().process_frame
	folk._swirl_out(n)
	var shots := DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute("/tmp/murk")
	for k in 3:
		for i in 25:
			await get_tree().process_frame
		if shots:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/murk/%d.jpg" % k, 0.9)
		print("MURK ", folk._murk.hanging(), " ", folk._murk.position)
	folk._swirl_in(n)
	for i in 70:
		await get_tree().process_frame
	print("MURK after ", folk._murk.hanging())
	get_tree().quit()
