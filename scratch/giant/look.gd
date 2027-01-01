extends Node
## Pictures of the giant (THE-451), from the road up to his chin, and of his face as it moves. Needs a display:
##   xvfb-run -a godot --path . --resolution 1280x720 res://scratch/giant/look.tscn -- --pics=<dir> [--only=road,near]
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
	giant.still = true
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
