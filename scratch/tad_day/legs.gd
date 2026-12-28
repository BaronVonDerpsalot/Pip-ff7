extends "res://scripts/towns/the_divide.gd"
## Tries out camera spots for a line, one picture each, and lists the houses on stilts.  -- --out=<dir> ex,ey,ez,lx,ly,lz ...
func _ready() -> void:
	super()
	_auto = true
	var out := "/tmp/legs"
	var shots: Array[PackedStringArray] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		elif a.count(",") == 5: shots.append(a.split(","))
	DirAccess.make_dir_recursive_absolute(out)
	for i in 20: await get_tree().physics_frame
	for p in _houses.placed:   # the ones on stilts, each from the side where the ground is lowest
		var c: Vector2 = p["c"]
		var low := INF
		for k in 8:
			low = minf(low, ground.height(c + Vector2.from_angle(TAU * k / 8.0) * 3.0))
		if p.has("node") or low > TownGround.LAND - 0.3:
			continue
		var best := c
		for k in 16:
			var q := c + Vector2.from_angle(TAU * k / 16.0) * 11.0
			if ground.house_at(q, 2.0) < 0 and (best == c or ground.height(q) < ground.height(best)):
				best = q
		print("HOUSE %d %s %s ground %.1f, seen from %s at %.1f" % [shots.size(), p["model"], c.round(), ground.height(c), best.round(), ground.height(best)])
		shots.append(PackedStringArray([str(best.x), str(maxf(ground.height(best), ground.level) + 1.2), str(best.y), str(c.x), "2.0", str(c.y)]))
	set_process(false); set_physics_process(false)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(640, 360)
	for i in shots.size():
		var s := shots[i]
		cam.position = Vector3(float(s[0]), float(s[1]), float(s[2]))
		cam.look_at(Vector3(float(s[3]), float(s[4]), float(s[5])))
		dressing.tick(4.0)
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%02d.jpg" % [out, i], 0.9)
	get_tree().quit()
