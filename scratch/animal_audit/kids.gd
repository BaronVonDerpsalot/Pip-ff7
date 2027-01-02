extends "res://scripts/towns/the_divide.gd"
## The children of The Divide from a camera of their own: in the pool, and the Mudges on their steps.  --fixed-fps 60 ... kids.tscn -- --out=<dir>
func _ready() -> void:
	super()
	var out := "/tmp/kids"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	while folk == null or not folk.settled: await get_tree().process_frame
	folk.hurry(); folk._arrived = true
	var cam := Camera3D.new()
	add_child(cam)
	for id: String in ["splasher_2", "mudge_3"]:
		var mid := Vector3.ZERO
		var n := 0
		for f: Dictionary in folk.folk:
			if f.has("splasher" if id.begins_with("splasher") else "mudge"):
				mid += (f["body"] as Node3D).global_position
				n += 1
		mid /= n
		var way: Vector3 = (folk.who("mudges")["body"] as Node3D).global_basis.z.normalized() if id.begins_with("mudge") else Vector3(0.3, 0, 1).normalized()
		pip.put(mid + way * 7.0 + Vector3(0, 0.5, 0))
		for i in 90: await get_tree().physics_frame
		cam.look_at_from_position(mid + way * 4.6 + Vector3(0, 2.0, 0), mid + Vector3(0, 0.3, 0))
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for j in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id])
		RenderingServer.render_loop_enabled = false
		print(id, " ", n)
	get_tree().quit()
