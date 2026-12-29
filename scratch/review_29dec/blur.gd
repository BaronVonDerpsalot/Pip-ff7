extends "res://scripts/towns/the_divide.gd"
## A look across the town with the tilt-shift on: -- --out=<dir>; says how many pieces of writing were kept sharp.
func _raise() -> void:
	await super()
	_go.call_deferred()


func _go() -> void:
	await _settle()
	ViewPrefs.set_tilt_shift(true)
	Quality.ensure()
	Quality.tier = Quality.Tier.MAX
	for t: TiltShift3D in get_tree().get_nodes_in_group(TiltShift3D.GROUP):
		t.refresh()
	put_pip(Vector2(30, 224))
	for i in 40:
		await get_tree().process_frame
	var blur := find_child("TiltShift", true, false) as TiltShift3D
	set_process(false)
	set_physics_process(false)
	cam.look_at_from_position(Vector3(20, 9, 250), Vector3(34, 2, 218))
	blur.strength = 1.0
	blur.refresh()
	for i in 3:
		await get_tree().process_frame
	print("BLUR kept ", blur.keep_rects(cam, get_viewport().get_visible_rect().size).size(), " of ", blur._words.size(), " layer ", blur.layer, " shown ", blur.visible, " pref ", ViewPrefs.tilt_shift(), " tier ", Quality.tilt_shift(), " ", Quality.tier, " strength ", blur.strength, " asleep ", get("asleep"), " parent ", blur.get_parent().name)
	if DisplayServer.get_name() != "headless":
		# a much stronger blur than the game's, so that what is left sharp stands out
		blur.set_process(false)
		var rects := blur.keep_rects(cam, get_viewport().get_visible_rect().size)
		rects.resize(TiltShift3D.KEEP_MAX)
		blur._mat.set_shader_parameter("keep", rects)
		blur._mat.set_shader_parameter("kept", mini(blur.keep_rects(cam, get_viewport().get_visible_rect().size).size(), TiltShift3D.KEEP_MAX))
		blur._mat.set_shader_parameter("max_blur", 14.0)
		blur._mat.set_shader_parameter("band", 0.0)
		blur._mat.set_shader_parameter("ramp", 0.01)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("/tmp/blur")
		get_viewport().get_texture().get_image().save_jpg("/tmp/blur/on.jpg", 0.95)
		blur._mat.set_shader_parameter("kept", 0)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/blur/old.jpg", 0.95)
	get_tree().quit()
