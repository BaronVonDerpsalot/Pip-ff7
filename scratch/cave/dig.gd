extends Node3D
## The digs by themselves, dug by the bot, with pictures:  xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility
## --audio-driver Dummy --fixed-fps 30 res://scratch/cave/dig.tscn -- <out dir> <dig 0-2>
var held := false
var _gait := ""
func say(_t: String) -> void: pass
func _words(at: Node, font_size: int, rect: Rect2) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.position = rect.position; l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.10, 0.08))
	at.add_child(l)
	return l
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().size = Vector2i(800, 450)
	DirAccess.make_dir_recursive_absolute(a[0])
	var g := DigGame.new(self, null, int(a[1]))
	add_child(g)
	g.set_physics_process(false)
	RenderingServer.render_loop_enabled = false
	var k := 0
	var i := 0
	var after := 0
	var due := -1
	while is_instance_valid(g) and after < 60:
		await get_tree().process_frame
		i += 1
		if g.going:
			var fart := false
			for b in g.rules.blobs:
				fart = fart or (b["state"] == "chase" and (b["at"] as Vector2).distance_to(g.rules.pip) < 2.4 and g.rules.rest <= 0.0)
			if fart: due = i + 14
			g.play(Vector2(g.rules._way_on()), fart, 1.0 / 30.0)
		else:
			after += 1
			g.show_it(1.0 / 30.0)
		if i == 2 or i % 75 == 0 or i == due or after == 45:
			RenderingServer.render_loop_enabled = true
			for f in 2: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/d%s_%02d.png" % [a[0], a[1], k]); k += 1
			RenderingServer.render_loop_enabled = false
	get_tree().quit()
