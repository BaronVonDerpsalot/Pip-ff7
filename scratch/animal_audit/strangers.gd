extends "res://scripts/towns/the_divide.gd"
## Who the strangers of The Divide are, counted, and a few of them close up.  --fixed-fps 60 ... strangers.tscn -- --out=<dir>
func _ready() -> void:
	super()
	var out := "/tmp/str"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps
	while folk == null or not folk.settled: await get_tree().process_frame
	folk.hurry(); folk._arrived = true
	var n := {}
	var total := 0
	var mimes := 0
	var cam := Camera3D.new()
	add_child(cam)
	var shot := {}
	for f: Dictionary in folk.folk:
		if f.get("named", false): continue
		total += 1
		mimes += int(f.has("mime"))
		var body: KitCreature = f["body"]
		n[body.creature] = n.get(body.creature, 0) + 1
		if (body.creature.contains("bat_") or body.creature.contains("frog_") or body.creature.contains("toad_") or body.creature.contains("_child_")) and not shot.has(body.creature):
			shot[body.creature] = body
	print("STRANGERS ", total, " mimes ", mimes, " ", n)
	for c: String in shot:
		var body: KitCreature = shot[c]
		pip.put(body.global_position + body.global_basis.z.normalized() * 6.0 + Vector3(0, 0.3, 0))
		for i in 20: await get_tree().physics_frame
		cam.look_at_from_position(body.global_position + body.global_basis.z.normalized().rotated(Vector3.UP, 0.5) * 3.4 + Vector3(0, 1.6, 0), body.global_position + Vector3(0, 0.7, 0))
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for j in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, c])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
