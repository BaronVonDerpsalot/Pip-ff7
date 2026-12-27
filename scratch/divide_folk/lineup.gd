extends Node3D
## Pictures of kit creatures in a row, for choosing who plays whom in The Divide.  -- --out=<jpg> name:skin:height:width ...
func _ready() -> void:
	var out := "/tmp/l.jpg"
	var x := 0.0
	var rows: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		else: rows.append(a.split(":"))
	for r: PackedStringArray in rows:
		var b := KitCreature.new()
		b.creature = r[0]
		b.skin = r[1] if r.size() > 1 else ""
		b.height = float(r[2]) if r.size() > 2 else 1.2
		b.action = "idle"; b.walking = true
		b.position.x = x; x += 1.5
		add_child(b)
		if r.size() > 3 and r[3] != "": b.width = float(r[3])
		if r.size() > 4: b.set_meta("fit", r[4])
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color("d9e2d6")
	add_child(env)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.0
	cam.position = Vector3((x - 1.5) / 2, 1.25, 8); add_child(cam)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(int(1.5 * rows.size() * 170), 408)
	for i in 3: await get_tree().process_frame
	for c in get_children():
		if c.has_meta("fit"): KitOutfit.wear(c, c.get_meta("fit"))
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out, 0.9)
	get_tree().quit()
