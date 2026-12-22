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
		await mode.call("take")
		await _wait(8)
		await _shot("4-caption")
		var album: Node = load("res://scripts/photo/album_panel.gd").call("open", self)
		await _wait(8)
		await _shot("5-album")
		album.call("close")
		mode.call("close")
	await _wait(10)
	_check(not paused and current_scene.get_viewport().get_camera_3d() != null, "the game carries on with its own camera")
	await _shot("6-after")
	quit()
