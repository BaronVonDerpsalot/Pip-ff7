extends "res://scripts/towns/the_divide.gd"
## Pictures from above or anywhere: -- --out=<dir> --views=x,y,z,tx,ty,tz;...
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp/top"
	var views: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--views="):
			views = Array(a.trim_prefix("--views=").split(";"))
	DirAccess.make_dir_recursive_absolute(out)
	await _settle()
	_hint.visible = false
	set_process(false)
	set_physics_process(false)
	var i := 0
	for v: String in views:
		var n := v.split_floats(",")
		cam.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		for k in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%d.jpg" % [out, i], 0.85)
		i += 1
	get_tree().quit()
