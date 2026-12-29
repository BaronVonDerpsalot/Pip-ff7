extends "res://scripts/towns/the_divide.gd"
## Runs Pip's first morning at Tad's and, under xvfb, takes pictures of it (/tmp/wake).
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	var tad: TadDay = quest.tad
	for id: String in ["dv_tad_flypast", "dv_tad", "dv_tad_measure", "dv_tad_bed"]:
		folk.heard[id] = 1
	tad._comes_home()
	RenderingServer.render_loop_enabled = false
	for i in 10:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("/tmp/wake")
	quest.fade(1.0, 0.1)
	for i in 6:
		await get_tree().process_frame
	tad._morning()
	var done := [false]
	(func() -> void:
		await tad._wakes()
		done[0] = true).call()
	var at := [24, 36, 50, 66, 90, 110]
	for f in 200:
		await get_tree().process_frame
		if f + 1 in at or f == 199:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/wake/%d.jpg" % at.find(f + 1), 0.9)
			RenderingServer.render_loop_enabled = false
			print("WAKE ", f, " ", pip.position, " ", _anim.current_animation)
		if done[0]:
			break
	print("WAKE done ", done[0], " talking ", folk.talking)
	get_tree().quit()
