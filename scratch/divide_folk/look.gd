extends "res://scripts/towns/the_divide.gd"
## Pictures of The Divide's people.  -- --look=<dir> [names of views]
var _views := {
	"archduke": [Vector3(70,1.4,204), Vector3(4.2,2.0,3.6)], "duchess": [Vector3(151,1.4,200), Vector3(-4.2,2.0,3.0)],
}
func _ready() -> void:
	super()
	_auto = true
	var dir := "/tmp/look"; var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--look="): dir = a.trim_prefix("--look=")
		else: only.append(a)
	DirAccess.make_dir_recursive_absolute(dir)
	folk.hurry()
	set_process(false); set_physics_process(false)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(760, 480)

	RenderingServer.render_loop_enabled = false
	for name_ in only:
		var n: Dictionary = folk.who(name_.get_slice("@", 0))
		var at: Vector3 = n["body"].position + Vector3.UP * 0.7
		var face: float = n["body"].rotation.y
		var far := float(name_.get_slice("@", 1)) if name_.contains("@") else 4.0
		var turn := float(name_.get_slice("@", 2)) if name_.get_slice_count("@") > 2 else 0.5
		cam.position = at + Vector3(sin(face + turn), 0.32, cos(face + turn)) * far
		cam.look_at(at)
		pip.position = at + Vector3(0, -0.7, 0) + Vector3(sin(face), 0, cos(face)) * 30
		folk.tick(0.1, cam, pip.position)
		dressing.tick(4.0)
		RenderingServer.render_loop_enabled = true
		for i in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_jpg(dir + "/" + name_.get_slice("@", 0) + ".jpg", 0.9)
	get_tree().quit()
