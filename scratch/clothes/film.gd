extends "res://scripts/towns/the_divide.gd"
## The two cousins filmed in The Divide, turning a slow camera round each.  --fixed-fps 30 ... -- --out=<dir> [--secs=5]
func _ready() -> void:
	super()
	_auto = true
	var dir := "/tmp/film"
	var secs := 5.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): dir = a.trim_prefix("--out=")
		if a.begins_with("--secs="): secs = float(a.trim_prefix("--secs="))
	DirAccess.make_dir_recursive_absolute(dir)
	folk.hurry()
	set_process(false); set_physics_process(false)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(720, 720)
	get_viewport().canvas_cull_mask = 0   # no map, no signs
	var i := 0
	for who: String in ["archduke", "duchess"]:
		var n: Dictionary = folk.who(who)
		var body: KitCreature = n["body"]
		body.show_swirl(false)
		var at := body.position + Vector3.UP * (1.75 if who == "archduke" else 1.1)
		for f in int(secs * 30.0):
			var turn := body.rotation.y + 0.7 - 1.5 * f / (secs * 30.0)
			cam.position = at + Vector3(sin(turn), 0.10, cos(turn)) * (6.0 if who == "archduke" else 4.0)
			cam.look_at(at)
			folk.tick(1.0 / 30.0, cam, at + Vector3(0, 0, 30))
			body._process(1.0 / 30.0)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dir, i], 0.92)
			i += 1
	get_tree().quit()
