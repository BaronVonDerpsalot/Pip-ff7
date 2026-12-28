extends "res://scripts/towns/the_divide.gd"
## Pip on each lookout bench, and the boards to the reed isles.  xvfb-run ... bench.tscn -- --out=<folder>
func _raise() -> void:
	await super()
	_go.call_deferred()


func _shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


func _go() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	RenderingServer.render_loop_enabled = false   # nothing is drawn until the shot (needs --fixed-fps)
	await _settle()
	print("benches ", dressing.benches, " aabb ", _houses.mesh("bench").get_aabb())
	set_tide("low", true)
	await _settle()
	var n := 0
	for b: Vector3 in dressing.benches:
		put_pip(Vector2(b.x + 1.0, b.z + 1.0), b.y + 1.0)
		for i in 30:
			await get_tree().physics_frame
		print("offer ", _bench(), " at ", pip.position)
		_sit()
		for i in 120:
			await get_tree().physics_frame
		await _shot("%s/bench%d.png" % [out, n])
		n += 1
		for i in 1500:
			if not folk.talking:
				break
			await get_tree().physics_frame
			if i % 30 == 0:
				Input.action_press("interact")
			elif i % 30 == 2:
				Input.action_release("interact")
		print("done talking ", not folk.talking, " said ", folk.said)
		if folk.talking:
			break
	n = 0
	folk.view = []
	for spot: Array in [[Vector2(25.0, 149.0), Vector2(21.5, 151.5)], [Vector2(33.0, 191.0), Vector2(29.0, 193.5)]]:
		var at: Vector2 = spot[1]
		var from: Vector2 = spot[0] + ((spot[0] as Vector2) - at) * 0.8
		cam.look_at_from_position(Vector3(from.x, 4.2, from.y), Vector3(at.x, 2.4, at.y))
		set_process(false)
		set_physics_process(false)
		await _shot("%s/sign%d.png" % [out, n])
		n += 1
	get_tree().quit()
