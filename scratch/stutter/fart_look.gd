extends Node3D
## LPR-22: the fart cloud on its own: two in a row, pictures along the way, and how long the frame it starts in takes.
## xvfb-run -a godot --path . --resolution 480x360 --fixed-fps 30 res://scratch/stutter/fart_look.tscn -- --no-crash-log --out=<folder>

func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var cam := Camera3D.new()
	cam.position = Vector3(3.0, 3.2, 6.0)
	add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.4)
	add_child(env)
	var cloud := FluidFartCloud.new()
	add_child(cloud)
	for i in 30:
		await get_tree().process_frame
	var sheet := Image.create(480 * 4, 360 * 2, false, Image.FORMAT_RGB8)
	for go in 2:
		await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec()
		cloud.let_go(Vector3.ZERO, Vector3(1, 0, 0))
		print("LET GO %d: call %.2f ms" % [go, (Time.get_ticks_usec() - t) / 1000.0])
		var usual := 0.0
		for f in 100:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var took := (Time.get_ticks_usec() - t) / 1000.0
			t = Time.get_ticks_usec()
			if f == 0:
				print("  first frame %.1f ms" % took)
			elif f < 10:
				usual += took / 9.0
			elif f == 10:
				print("  the next ones %.1f ms" % usual)
			if f in [4, 18, 45, 85]:
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				img.resize(480, 360)
				sheet.blit_rect(img, Rect2i(0, 0, 480, 360), Vector2i([4, 18, 45, 85].find(f) * 480, go * 360))
				t = Time.get_ticks_usec()
	sheet.save_png(out + "/fart_look.png")
	get_tree().quit()
