extends Node
## Pictures of the giant (THE-451), from the road up to his chin, and of his face as it moves. Needs a display:
##   xvfb-run -a godot --path . --resolution 1280x720 res://scratch/giant/look.tscn -- --pics=<dir> [--only=road,near]
## `--only=check` needs none (--headless). `asleep_far`, `asleep_near`, `asleep_front` and `wake` are him before and as he wakes.
## `road`, `walk`, `near` and `chin` are what Pip's own camera sees. The rest are a free camera's.

var _dir := "/tmp/giant/pics"
var _only: PackedStringArray = []
var wild: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			_dir = a.trim_prefix("--pics=")
		elif a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(_dir)
	GameState.reset()
	SaveGame.autosave_enabled = false
	RenderingServer.render_loop_enabled = false
	wild = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(wild)
	while not wild.has_node("Giant") or not wild.built:
		await get_tree().process_frame
	print("  built %.0f s" % (Time.get_ticks_msec() / 1000.0))
	_run.call_deferred()


func _spot(x: float, z: float) -> Vector2:
	return Vector2(x, z) - (wild.ground as WildGround).origin


func _shot(named: String, cam: Camera3D = null) -> void:
	if cam != null:
		cam.make_current()
	for i in 4:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])
	RenderingServer.render_loop_enabled = false
	print("  %s %.0f s" % [named, Time.get_ticks_msec() / 1000.0])


func _run() -> void:
	var giant: Giant = wild.giant
	if _only.has("check"):
		await _check(giant)
		get_tree().quit()
		return
	if _only.has("cost"):
		await _cost(giant)
		get_tree().quit()
		return
	giant.still = true
	for pic in ["asleep_far", "asleep_near", "asleep_front"]:
		if _only.is_empty() or _only.has(pic):
			await _asleep(giant, pic)
	if _only.has("wake"):
		await _wake(giant)
	giant.be_awake()
	var eyes := giant.transform * Vector3(0.0, giant._eye_height(), 0.0)
	# where Pip walks up: [name, x, z] on the one map
	for s: Array in [["far", 262.0, 36.0], ["road", 312.0, -4.0], ["walk", 338.0, -22.0], ["near", 353.0, -37.0], ["chin", 362.0, -46.0], ["side", 346.0, -72.0]]:
		if not _only.is_empty() and not _only.has(s[0]):
			continue
		var at := _spot(s[1], s[2])
		wild.put_pip(at)
		var to := Vector2(eyes.x, eyes.z) - at
		wild.pip.look.rotation.y = atan2(to.x, to.y)
		wild._yaw = atan2(-to.x, -to.y)
		wild._pitch = deg_to_rad(12.0)
		for i in 30:
			wild.lay_round(at, 4)
			await get_tree().physics_frame
		wild._pitch = deg_to_rad(18.0)
		giant._tilt = 0.0
		giant._heads_up(60.0)
		wild._follow(0.0, true)
		await _shot(s[0])
	var cam := Camera3D.new()
	cam.fov = 46.0
	cam.far = 2000.0
	wild.add_child(cam)
	# free views, in his own frame: where from, what at
	var free := {"front": [Vector3(6, 24, 48), Vector3(0, 30, 0)], "left": [Vector3(38, 26, 26), Vector3(0, 28, 0)], "above": [Vector3(-30, 62, 46), Vector3(0, 26, -4)],
			"seam": [Vector3(13, 24, 22), Vector3(8, 25, 2)], "behind": [Vector3(30, 50, -70), Vector3(0, 30, 0)], "shut": [Vector3(0, 30, 30), Vector3(0, 31, 0)], "aside": [Vector3(0, 30, 30), Vector3(0, 31, 0)]}
	for id: String in free:
		if not _only.is_empty() and not _only.has(id):
			continue
		giant.shut = 1.0 if id == "shut" else Giant.DOZY
		giant.gaze = Vector2(0.9, -0.1) if id == "aside" else Vector2.ZERO
		cam.position = giant.transform * (free[id][0] as Vector3)
		cam.look_at(giant.transform * (free[id][1] as Vector3))
		await _shot(id, cam)
	# watching Pip: where Pip stands in his own frame. `w_` is what Pip's side sees, `f_` his face, from straight in front
	for s: Array in [["middle", 0.0, 36.0], ["left", 30.0, 30.0], ["right", -24.0, 24.0], ["under", 3.0, 17.0], ["gone", 0.0, 95.0]]:
		if not _only.is_empty() and not _only.has(s[0]):
			continue
		var at := giant.transform * Vector3(s[1], 0.0, s[2])
		wild.put_pip(Vector2(at.x, at.z))
		for i in 30:
			wild.lay_round(Vector2(at.x, at.z), 4)
			await get_tree().physics_frame
		giant.still = false
		for i in 900:
			giant._look_about(1.0 / 60.0)
		giant.shut = giant._at_rest()
		giant.still = true
		print("  %s: watching %s, head %s, eyes %s, glad %.2f" % [s[0], giant.watching, giant.turn, giant.gaze, giant.glad])
		cam.position = giant.transform * Vector3(0.0, 27.0, 30.0)
		cam.look_at(giant.transform * Vector3(0.0, 31.0, 0.0))
		await _shot("f_" + str(s[0]), cam)
	if _only.has("film"):
		await _film(giant, cam)
	get_tree().quit()


## With no display: he sleeps while Pip is on the road, wakes once when Pip comes near, and stays awake when Pip has gone.
func _check(giant: Giant) -> void:
	var good := true
	for s: Array in [["on the road", 88.0, 2.0, false], ["near", 40.0, 12.0, true], ["gone again", 88.0, 9.0, true]]:
		var at := giant.transform * Vector3(0.0, 0.0, s[1])
		wild.put_pip(Vector2(at.x, at.z))
		var t := 0.0
		while t < float(s[2]):
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		var awake := giant.woke >= Giant.UP
		good = good and awake == s[3] and (giant.back == Vector3.ZERO) == s[3]
		print("  %s: woke %.1f, back %s, shut %.2f, glad %.2f" % [s[0], giant.woke, giant.back, giant.shut, giant.glad])
	print("GIANT CHECK %s" % ("PASS" if good else "FAIL"))


## What he costs, by leaving parts of him out: milliseconds to draw one picture from where he wakes, here with no graphics card, so only the
## shares mean anything; the triangles sent, shadows and all; and the milliseconds a step of the physics takes as Pip runs about before him.
func _cost(giant: Giant) -> void:
	giant.set_process(false)
	await _stand_at(giant, giant.transform * Vector3(0.0, 0.0, 36.0))
	var parts := {"everything": [], "no giant at all": [giant]}
	for kid in giant.get_children():
		if kid is VisualInstance3D:
			var called := str(kid.name).rstrip("0123456789@").trim_prefix("@")
			if kid is MultiMeshInstance3D:
				called = "grass" if (kid as MultiMeshInstance3D).multimesh.instance_count > 34 else "plants"
			(parts.get_or_add("without " + called, []) as Array).append(kid)
			if kid is MeshInstance3D and (kid as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				parts["without %s's shadow" % called] = [kid]
	for named: String in parts:
		for kid: Node3D in parts[named]:
			if named.ends_with("shadow"):
				(kid as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:
				kid.visible = false
		await get_tree().process_frame
		RenderingServer.force_draw(true)
		var took: Array[float] = []
		for i in 4:
			var from := Time.get_ticks_usec()
			RenderingServer.force_draw(true)
			get_viewport().get_texture().get_image()
			took.append((Time.get_ticks_usec() - from) / 1000.0)
		took.sort()
		print("COST %-28s %6.0f ms %8d triangles %5d calls" % [named, took[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for kid: Node3D in parts[named]:
			kid.visible = true
			if named.ends_with("shadow"):
				(kid as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for far: float in [88.0, 20.0]:
		var at := giant.transform * Vector3(0.0, 0.0, far)
		wild.put_pip(Vector2(at.x, at.z))
		Input.action_press("move_left")
		var all := 0.0
		for i in 120:
			await get_tree().physics_frame
			all += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		Input.action_release("move_left")
		print("COST physics, Pip %.0f m off: %.2f ms" % [far, all / 120.0 * 1000.0])


## Before he wakes: from the road and from where he stirs, as Pip sees it, and from straight in front.
func _asleep(giant: Giant, pic: String) -> void:
	if pic == "asleep_front":
		var cam := Camera3D.new()
		cam.fov = 46.0
		cam.far = 2000.0
		wild.add_child(cam)
		cam.position = giant.transform * Vector3(6, 24, 48)
		cam.look_at(giant.transform * Vector3(0, 30, 0))
		await _shot(pic, cam)
		cam.queue_free()
		return
	await _stand_at(giant, giant.transform * (Vector3(0, 0, 88) if pic == "asleep_far" else Vector3(0, 0, 44)))
	await _shot(pic)


func _stand_at(giant: Giant, at: Vector3) -> void:
	wild.put_pip(Vector2(at.x, at.z))
	var to := giant.position - at
	wild.pip.look.rotation.y = atan2(to.x, to.z)
	wild._yaw = atan2(-to.x, -to.z)
	for i in 30:
		wild.lay_round(Vector2(at.x, at.z), 4)
		await get_tree().physics_frame
	wild._pitch = deg_to_rad(18.0)
	giant._tilt = 0.0
	giant._heads_up(60.0)
	wild._follow(0.0, true)


## Pip walks up until he wakes, as Pip's own camera sees it, `--rate=` pictures a second (12; 1 for a contact sheet), or only `--times=3.5,6` seconds in: wake_%03d.png.
## `--part=0/3` draws every third of them, so that three can run side by side.
func _wake(giant: Giant) -> void:
	var rate := 12
	var times: PackedFloat64Array = []
	var part := PackedStringArray(["0", "1"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rate="):
			rate = int(a.trim_prefix("--rate="))
		elif a.begins_with("--times="):
			times = a.trim_prefix("--times=").split_floats(",")
		elif a.begins_with("--part="):
			part = a.trim_prefix("--part=").split("/")
	giant.still = false
	giant.set_process(false)
	await _stand_at(giant, giant.transform * Vector3(-2.0, 0.0, 52.0))
	wild.pip.set_physics_process(false)
	var steps := 60 / rate
	for f in 15 * rate:
		var t := f / float(rate)
		# he stops dead when it starts, and has a few steps back in him
		var z := 52.0 - 5.5 * minf(t, 1.9) + 1.6 * smoothstep(3.0, 3.8, t)
		var at := giant.transform * Vector3(-2.0, 0.0, z)
		wild.put_pip(Vector2(at.x, at.z))
		for k in steps:
			giant._process(1.0 / 60.0)
			wild._follow(1.0 / 60.0, true)
		if not times.is_empty() and not times.has(t) or f % int(part[1]) != int(part[0]):
			continue
		await get_tree().process_frame
		RenderingServer.force_draw(true, 1.0 / rate)     # once, where the loop would draw two or three
		get_viewport().get_texture().get_image().save_png("%s/wake_%03d.png" % [_dir, f])
		print("  %d at %.1f s" % [f, Time.get_ticks_msec() / 1000.0])
	print("  wake %.0f s" % (Time.get_ticks_msec() / 1000.0))


## Ten pictures a second of Pip walking up, across and off again, with the giant's face following: ffmpeg -framerate 10 -i film_%03d.png.
## His clock is run by hand, so what it shows is what happens in the game however slow the pictures are.
func _film(giant: Giant, cam: Camera3D) -> void:
	giant.set_process(false)
	giant.still = false
	giant.glad = 0.0
	giant.turn = Vector2.ZERO
	giant.gaze = Vector2.ZERO
	giant._turning = Vector2.ZERO
	giant.watching = false
	cam.position = giant.transform * Vector3(0.0, 19.5, 47.0)
	cam.look_at(giant.transform * Vector3(0.0, 27.0, 0.0))
	cam.make_current()
	var path := PackedVector2Array([Vector2(-3, 44), Vector2(0, 33), Vector2(13, 27), Vector2(13, 27), Vector2(-13, 27), Vector2(-13, 27)])
	wild.pip.set_physics_process(false)
	for f in 100:
		var t := f / 99.0 * (path.size() - 1)
		var i := mini(int(t), path.size() - 2)
		var on := path[i].lerp(path[i + 1], t - i)
		var at := giant.transform * Vector3(on.x, 0.0, on.y)
		var was: Vector3 = wild.pip.position
		wild.put_pip(Vector2(at.x, at.z))
		if f % 8 == 0:
			wild.lay_round(Vector2(at.x, at.z), 4)
		var step: Vector3 = wild.pip.position - was
		if Vector2(step.x, step.z).length() > 0.01:
			wild.pip.look.rotation.y = atan2(step.x, step.z)
		for k in 6:
			giant._process(1.0 / 60.0)
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/film_%03d.png" % [_dir, f])
		RenderingServer.render_loop_enabled = false
	print("  film %.0f s" % (Time.get_ticks_msec() / 1000.0))
