extends SceneTree
## Looks at photo mode, the album, the stats page and the pond count in the real Wickwater, and saves pictures.
## Needs a display: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-method gl_compatibility \
##   --rendering-driver opengl3 --resolution 1920x1080 --path . -s res://tools/photo_probe/probe.gd -- <out dir>

var out := "/tmp/shots"


func _initialize() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		out = OS.get_cmdline_user_args()[0]
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(640, 360)
	image.save_png(out + "/" + name + ".png")


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)


func _run() -> void:
	await _wait(2)
	var album_script: GDScript = load("res://scripts/photo/photo_album.gd")
	var stats: GDScript = load("res://scripts/stats/play_stats.gd")
	album_script.set("folder", "user://probe_photos/")
	load("res://scripts/save_game.gd").set("autosave_enabled", false)
	change_scene_to_file("res://scenes/wickwater_3d.tscn")
	await _wait(150)
	var scene := current_scene
	var menu := root.get_node("PauseMenu")
	var pip: Node3D = scene.get("_pip")
	var story: Object = scene.get("_story")
	for i in 40:  # skip whatever greets him
		if story != null and story.get("busy"):
			Input.action_press("talk")
			await _wait(3)
			Input.action_release("talk")
			await _wait(10)

	var before: int = stats.call("count", "stat_farts")
	scene.call("let_fart")
	await _wait(60)
	_check(stats.call("count", "stat_farts") == before + 1, "a real 3D fart is counted")

	var terrain: Object = scene.get("_terrain")
	var lake: Dictionary = scene.get("lakes")[0]
	var centre: Vector2 = lake["c"]
	var home := pip.position
	var shore: Vector2 = lake["shore"]
	var wet := Vector2.INF
	for i in 400:
		var p := shore.move_toward(centre, i * 0.1)
		if terrain.call("height", p) < -0.6:
			wet = p
			break
	_check(wet != Vector2.INF, "the lake has water to wade into past the shore")
	var ponds: int = stats.call("count", "stat_ponds")
	if wet != Vector2.INF:
		pip.position = Vector3(wet.x, terrain.call("height", wet), wet.y)
		await _wait(10)
		_check(stats.call("count", "stat_ponds") == ponds + 1, "wading into the lake is counted once")
	pip.position = home
	await _wait(30)

	menu.call("open")
	await _wait(20)
	await _shot("1-menu")
	menu.call("_show", 10)  # GameMenu.Page.STATS
	await _wait(20)
	await _shot("2-stats")
	menu.call("_open_camera")
	await _wait(10)
	Input.action_press("move_right")
	await _wait(12)
	Input.action_release("move_right")
	await _wait(3)
	await _shot("3-photo-mode")
	var mode: Object = load("res://scripts/photo/photo_mode.gd").get("current")
	_check(mode != null and paused, "photo mode is open and the game holds still")
	if mode != null:
		await _camera_stays_out_of_things(mode, scene)
		await _poses(mode)
		await _two_quick_photos(mode)
		await _wait(8)
		await _shot("4-caption")
		var album: Node = load("res://scripts/photo/album_panel.gd").call("open", self)
		await _wait(8)
		await _shot("5-album")
		album.call("pick")
		await _wait(3)
		await _shot("5b-album-big")
		album.call("ask")
		await _wait(3)
		await _shot("5c-album-ask")
		album.call("close")
		mode.call("close")
	await _wait(10)
	_check(not paused and current_scene.get_viewport().get_camera_3d() != null, "the game carries on with its own camera")
	await _shot("6-after")
	quit()


## A photo straight after another used to have the first one's white flash in it.
func _two_quick_photos(mode: Object) -> void:
	var light: Array[float] = []
	Engine.time_scale = 0.02   # drawing is slow here: hold the flash back so that it is still on
	for i in 2:
		var photo: Dictionary = await mode.call("take")
		var image := Image.load_from_file(String(photo["file"]))
		image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		light.append(image.get_pixel(0, 0).get_luminance())
	Engine.time_scale = 1.0
	_check(absf(light[0] - light[1]) < 0.05, "the flash isn't in the next photo (%.2f, %.2f)" % [light[0], light[1]])


## Drives both cameras hard at the ground and the houses (LPR-37: it fell through the floor).
func _camera_stays_out_of_things(mode: Object, scene: Node) -> void:
	var cam: Camera3D = mode.get("_cam")
	var low := INF
	mode.set("_pitch", -0.15)
	for i in 60:
		mode.set("_dist", 1.6 + i * 0.48)
		mode.set("_yaw", i * 0.7)
		mode.call("_place_camera")
		var p := cam.global_position
		low = minf(low, p.y - float(scene.call("_ground_y", p.x, p.z)))
	_check(low >= 0.29, "circling, the camera stays above the ground (lowest %.2f m)" % low)
	mode.set("_dist", 6.0)
	mode.set("_pitch", 0.3)
	mode.call("_place_camera")
	mode.call("_swap_mode")
	_check(mode.get("_free") == true, "Y swaps to free roam")
	low = INF
	var far := 0.0
	var inside := 0
	var target: Vector3 = mode.get("_target")
	for k in 16:
		for i in 80:
			mode.call("_roam", Vector3(cos(k * TAU / 16.0), -0.4 if k % 2 == 0 else 0.02, sin(k * TAU / 16.0)) * 0.4)
			var p := cam.global_position
			low = minf(low, p.y - float(scene.call("_ground_y", p.x, p.z)))
			far = maxf(far, Vector2(p.x - target.x, p.z - target.z).length())
			inside += 1 if mode.call("_in_house", p) else 0
		mode.set("_at", target + Vector3(0, 1.5, 0))
	_check(low >= 0.29, "roaming, the camera stays above the ground (lowest %.2f m)" % low)
	_check(far < 14.1 and far > 5.0, "it can go %.1f m from Pip and no further" % far)
	_check(inside == 0, "it never ends up inside a house (%d)" % inside)
	mode.set("_at", target + Vector3(3, 1.0, 4))
	mode.call("_roam", Vector3.ZERO)
	await _wait(4)
	await _shot("3b-free-roam")
	mode.call("_swap_mode")
	await _wait(3)


## Each of his poses, from in front and a little above.
func _poses(mode: Object) -> void:
	mode.set("_dist", 3.4)
	mode.set("_pitch", 0.2)
	var pose: Object = mode.get("_pose")
	_check(pose != null, "Pip poses")
	if pose == null:
		return
	for i in 7:
		mode.set("_yaw", float(mode.get("_yaw")) + 0.5)
		await _wait(25)
		await _shot("7-pose-%s" % pose.get("pose"))
		await mode.call("take")  # fills the album too
		pose.call("next")
