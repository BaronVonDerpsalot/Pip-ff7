extends "res://scripts/towns/the_divide.gd"
## Tad's plane coming in over the mudflats, over his boat and over Pip, tipping her wings, as numbered frames at 30 a second:
## xvfb-run ... --fixed-fps 60 res://scratch/kart/flypast.tscn -- <dir> [every nth frame]   Nobody is flying her yet.

const FRAMES := 150


func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60: only the pictures are drawn
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	folk._arrived = true
	put_pip(Vector2(24, 224))
	for c in find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var plane := TadPlane.new()
	plane.parked = false
	add_child(plane)
	plane.set_process(false)
	plane.revs = TadPlane.FULL
	plane.turning = TadPlane.FULL
	var cam := Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	var y := pip.position.y
	for i in 6:
		await get_tree().process_frame
	pip.rotation.y = PI * 0.5
	for i in FRAMES:
		var t := i / float(FRAMES - 1)
		var at := Vector3(lerpf(92.0, 0.0, t), y + lerpf(13.0, 5.0, sin(minf(t * 1.15, 1.0) * PI * 0.5)) + 6.0 * maxf(t - 0.85, 0.0), lerpf(288.0, 214.0, t))
		plane.position = at
		plane.rotation.y = atan2(-92.0, -74.0)
		plane.roll = 0.62 * sin(clampf((t - 0.2) / 0.5, 0.0, 1.0) * TAU)
		plane.pitch = -0.06 + 0.2 * t
		plane.step(1.0 / 30.0)
		cam.position = Vector3(16.5, y + 1.5, 220.5)
		var look := (at + Vector3(0, 1.0, 0)).lerp(Vector3(40, y + 2.5, 229), 0.4)
		if t > 0.72:
			look = look.lerp(Vector3(24, y + 4.0, 224), smoothstep(0.72, 0.95, t))
		cam.look_at(look)
		cam.make_current()
		if i % (int(args[1]) if args.size() > 1 else 1) != 0:
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(args[0].path_join("%03d.jpg" % i), 0.92)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
