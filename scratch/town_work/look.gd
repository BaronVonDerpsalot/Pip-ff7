extends "res://scripts/towns/the_divide.gd"
## A picture of each worker at it, and what a frame there costs.  -- --out=<dir> [--bare: the same people empty-handed]
var _view: Array[Vector3] = []


func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false
	while folk == null or not folk.settled:
		await get_tree().process_frame
	folk.hurry()
	folk._arrived = true
	var out := "/tmp/work"
	var bare := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		bare = bare or a == "--bare"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(960, 540)
	for i in 120:
		await get_tree().physics_frame
	var jobs := folk.work.hands.duplicate()
	if bare:
		for job: Dictionary in jobs:
			NpcJobs.let_go(job["s"])
		folk.work.hands.clear()
	var tris := 0
	var draws := 0
	for k in jobs.size():
		var job: Dictionary = jobs[k]
		var body: Node3D = job["n"]["body"]
		if job["kind"] == "haul" and not bare:   # half way over with it
			for i in 600:
				if job["stage"] != "carry":
					folk.tick(0.05, cam, pip.position)
			for i in 60:
				folk.tick(0.05, cam, pip.position)
		var p := body.position
		var beside := p + Vector3(2.5, 0, 2.0)
		put_pip(Vector2(beside.x, beside.z))
		pip.look.visible = false
		_view = [p + Vector3(0, 2.4, 4.6), p + Vector3.UP * 0.8]
		for turn in 12:
			var from := p + Vector3(cos(TAU * turn / 12.0 + 0.5) * 4.6, 2.3, sin(TAU * turn / 12.0 + 0.5) * 4.6)
			if ground.house_at(Vector2(from.x, from.z), 0.4) < 0:
				_view[0] = from
				break
		for i in (6 if job["kind"] == "haul" else 70):
			folk.tick(0.05, cam, pip.position)
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await get_tree().process_frame
			cam.global_position = _view[0]
			cam.look_at(_view[1])
		await RenderingServer.frame_post_draw
		tris += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, k, job["kind"]], 0.85)
		RenderingServer.render_loop_enabled = false
	var us := Time.get_ticks_usec()
	for i in 600:
		folk.tick(0.016, cam, pip.position)
	print("COST mean tris %d draws %d over %d views; folk tick %.3f ms" % [tris / jobs.size(), draws / jobs.size(), jobs.size(), (Time.get_ticks_usec() - us) / 600000.0])
	get_tree().quit()
