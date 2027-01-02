extends Node3D
## The silk's glints filling the picture, for tools/flash_check.py: a slow camera round a cousin talking, close to.  --fixed-fps 30 ... -- --out=<dir> [--plain] [--who=duchess]
func _ready() -> void:
	var dir := "/tmp/flash"
	var who := DivideFolk.DUKE
	var plain := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): dir = a.trim_prefix("--out=")
		if a == "--who=duchess": who = DivideFolk.DUCHESS
		plain = plain or a == "--plain"
	DirAccess.make_dir_recursive_absolute(dir)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("808080")
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(480, 480)
	var b := TownFolk.body_for(who)
	b.action = "talk_hip"
	b.walking = true
	add_child(b)
	TownFolk.dress(b, who)
	if plain:
		b._body_mats[-1].set_shader_parameter("silk", 0.0)
	b.set_process(false)
	var at := Vector3.UP * b.height * 0.5
	for f in 150:
		b._process(1.0 / 30.0)
		var turn := 3.6 * f / 150.0
		cam.position = at + Vector3(sin(turn), 0.15, cos(turn)) * b.height * 1.15
		cam.look_at(at)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [dir, f])
	get_tree().quit()
