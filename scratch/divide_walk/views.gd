extends "res://scripts/towns/the_divide.gd"
## Pictures: the squirrel on the roof from the front and side, and Pip in the mud.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x720 res://scratch/divide_walk/views.tscn -- --out=<dir>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp/dw"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	await _settle()
	_hint.visible = false
	var block: Node3D
	for p in _houses.placed:
		if p["model"] == "tenement":
			block = p["node"]
	set_process(false)
	set_physics_process(false)
	for v: Array in [["front", Vector3(1.35, 12.2, 7.0), Vector3(1.35, 11.4, 2.3)], ["side", Vector3(6.0, 12.0, 3.0), Vector3(1.35, 11.4, 2.3)], ["below", Vector3(2.5, 2.0, 18.0), Vector3(1.0, 9.0, 2.5)]]:
		cam.look_at_from_position(block.global_transform * (v[1] as Vector3), block.global_transform * (v[2] as Vector3))
		for i in 30:
			await get_tree().process_frame
			folk.tick(0.05, cam, Vector3(-50, 0, -50))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/" + v[0] + ".png")
	get_tree().quit()
