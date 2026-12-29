extends "res://scripts/towns/the_divide.gd"
## A picture of every angle of the bench talk, on one sheet.  xvfb-run ... talk.tscn -- --out=<folder>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false   # nothing is drawn until a shot (needs --fixed-fps)
	await _settle()
	var b: Vector3 = dressing.benches[0]
	put_pip(Vector2(b.x + 1.0, b.z + 1.0), b.y + 1.0)
	for i in 30:
		await get_tree().physics_frame
	for talk in ["dv_bench", "dv_bench_again"]:
		_sit()
		for line in BENCH_SHOTS[talk].size():
			for i in 90:
				await get_tree().physics_frame
			RenderingServer.render_loop_enabled = true
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, talk, line])
			RenderingServer.render_loop_enabled = false
			for k in 2:   # one press to finish the typing, one to go on
				for down: bool in [true, false]:
					var press := InputEventAction.new()
					press.action = &"talk"
					press.pressed = down
					Input.parse_input_event(press)
					await get_tree().process_frame
				for i in 10:
					await get_tree().process_frame
		for i in 120:
			await get_tree().physics_frame
		print(talk, " over: ", not folk.talking, " said ", folk.said)
	get_tree().quit()
