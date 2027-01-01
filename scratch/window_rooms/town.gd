extends "res://scripts/towns/the_divide.gd"
## The rooms behind the windows in The Divide itself, as Pip's own camera has them, and what they cost:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 res://scratch/window_rooms/town.tscn -- --to=<dir>
## Drawing is off between pictures: it needs --fixed-fps.


func _ready() -> void:
	super()
	_auto = true
	RenderingServer.render_loop_enabled = false
	var dir := "/tmp/windows_town"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--to="):
			dir = a.trim_prefix("--to=")
	DirAccess.make_dir_recursive_absolute(dir)
	while folk == null or not folk.settled:
		await get_tree().process_frame
	for i in 60:
		await get_tree().physics_frame
	var rooms := _houses._windows
	print("PANES ", rooms.panes.size(), " people ", rooms.folk.size(), " houses ", _houses.placed.size())
	# windows one can stand in front of, the more windows beside them the better
	var best: Array = []
	for i in rooms.panes.size():
		var t := rooms.global_transform * rooms._place(i)
		var out := t.basis.z.normalized()
		var stand := Vector2(t.origin.x + out.x * 2.6, t.origin.z + out.z * 2.6)
		var g := ground.height(stand)
		if t.origin.y - g < 0.8 or t.origin.y - g > 2.0 or ground.house_at(stand, 0.5) >= 0 or ground.house_at(stand + Vector2(out.x, out.z) * 4.0, 0.3) >= 0:
			continue
		if not ground.can_walk(stand, 0.0) or not ground.can_walk(stand + Vector2(out.x, out.z) * 2.0, 0.0):   # a review item can put him there
			continue
		var near := 0
		for k in rooms.panes.size():
			if k != i and (rooms.global_transform * rooms._place(k)).origin.distance_to(t.origin) < 9.0:
				near += 1
		best.append([near, i])
	best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for b: Array in best.slice(0, 14):
		var t := rooms.global_transform * rooms._place(b[1])
		var out := t.basis.z.normalized()
		print("STAND ", snappedf(t.origin.x + out.x * 2.6, 0.1), ", ", snappedf(t.origin.z + out.z * 2.6, 0.1), " heading ", snappedf(atan2(-out.x, -out.z), 0.01), " windows near ", b[0], " height ", snappedf(t.origin.y, 0.1))
	if OS.get_cmdline_user_args().has("--list"):
		get_tree().quit()
		return
	var dusk := TownDusk.new(self)
	add_child(dusk)
	var picked: Array[Transform3D] = []
	for b: Array in best:
		var t := rooms.global_transform * rooms._place(b[1])
		if picked.size() < 4 and not picked.any(func(o: Transform3D) -> bool: return o.origin.distance_to(t.origin) < 25.0):
			picked.append(t)
			print("AT ", picked.size(), " ", Vector2(t.origin.x, t.origin.z), " out ", t.basis.z.normalized())
			if picked.size() <= 2 and rooms.folk.size() >= picked.size():
				rooms._settle(rooms.folk[picked.size() - 1], b[1])
	for hour: String in TownDusk.LOOKS:
		dusk.turn(hour)
		for k in picked.size():
			var t := picked[k]
			var out := t.basis.z.normalized()
			var right := Vector3.UP.cross(out)
			var feet := t.origin + out * 1.9 + right * 1.0
			put_pip(Vector2(feet.x, feet.z))
			for i in 20:
				await get_tree().physics_frame
			for far: float in [5.2, 11.0]:
				await _picture("%s/%s_%d_%d" % [dir, hour, k, int(far)], t.origin + out * far + right * (1.6 if far < 6 else -3.0) + Vector3.UP * (1.1 if far < 6 else 2.5), t.origin)
				if hour == "day" and far > 6:
					var with := _count()
					rooms.visible = false
					await _picture("", t.origin + out * far + right * -3.0 + Vector3.UP * 2.5, t.origin)
					print("COST draws %d, without %d; triangles %d, without %d" % [with.x, _count().x, with.y, _count().y])
					rooms.visible = true
	get_tree().quit()


func _count() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _picture(path: String, from: Vector3, at: Vector3) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
		cam.global_position = from
		cam.look_at(at)
	await RenderingServer.frame_post_draw
	if path != "":
		get_viewport().get_texture().get_image().save_jpg(path + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false
