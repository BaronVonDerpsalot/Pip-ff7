extends Node
## Pictures of the title over any save (THE-296). Its own save folder. Needs a screen to draw on:
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-method forward_plus --resolution 1280x720 --path . \
##       res://tools/title/shot.tscn -- --out=<folder> --name=town [--screen=wickwater_3d --at=x,y,z --head=1.2] [--ago=60]
##       [--chapter=wk_festival] [--waits=1,6]
## No --screen is a first launch. --at takes x,y (painting pixels) on a marsh screen. --ago: seconds since the save.
## It prints how long the place took and saves <name>_<n>.jpg after each of --waits (seconds of game time).

const TITLE := "res://scenes/title_screen.tscn"


func _arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return fallback


func _ready() -> void:
	SaveGame.folder = "user://title_shot_%s/" % _arg("name", "x")
	SaveGame.clear_all()
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null  # the title takes that place; this stays to take the pictures
	if _arg("screen") != "":
		_make_save()
	TitleWorld.enabled = _arg("plain") == ""
	var since := Time.get_ticks_msec()
	get_tree().change_scene_to_file(TITLE)
	await get_tree().scene_changed
	var title := get_tree().current_scene
	for i in 4:
		await get_tree().process_frame
	var world: TitleWorld = title.get("world")
	if world == null:  # --plain=1: the menu with nothing behind it, to compare with
		await get_tree().create_timer(1.5).timeout
		await _press()
		get_tree().quit()
		return
	RenderingServer.render_loop_enabled = false
	while not world.is_ready and Time.get_ticks_msec() - since < 80000:
		await get_tree().process_frame
	print("TITLE %s: %s, asleep %s, shown after %.1f s" % [_arg("name"), world.kind, world.asleep, (Time.get_ticks_msec() - since) / 1000.0])
	var t := 0.0
	var n := 0
	for w in _arg("waits", "2.5").split(","):
		await get_tree().create_timer(maxf(float(w) - t, 0.05)).timeout
		t = float(w)
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		img.save_jpg("%s/%s_%d.jpg" % [_arg("out", "/tmp"), _arg("name", "x"), n], 0.9)
		n += 1
	if _arg("press") != "":
		await _press()
	SaveGame.clear_all()
	get_tree().quit()


## --press=20: choose the first line of the menu (Continue) and take one more picture that many seconds later. Add --bot
## for the cover a player sees while the streets build (FirstSight).
func _press() -> void:
	var since := Time.get_ticks_msec()
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var until := since + int(float(_arg("press")) * 1000.0)
	var worst := 0
	var frames := 0
	while Time.get_ticks_msec() < until:
		var t0 := Time.get_ticks_msec()
		await get_tree().process_frame
		frames += 1
		worst = maxi(worst, Time.get_ticks_msec() - t0)
	print("TITLE %d frames, the longest %d ms" % [frames, worst])
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_after.jpg" % [_arg("out", "/tmp"), _arg("name", "x")], 0.9)
	var now := get_tree().current_scene
	print("TITLE pressed: %.1f s since, now in %s, Pip at %s" % [(Time.get_ticks_msec() - since) / 1000.0, now.scene_file_path if now != null else "nothing", SaveGame.spot_of(now).get("position", "?")])


func _make_save() -> void:
	GameState.reset()
	if _arg("chapter") != "":
		StorySpine.jump(_arg("chapter"))
	DirAccess.make_dir_recursive_absolute(SaveGame.folder)
	var screen := _arg("screen")
	var path := "res://scenes/%s.tscn" % screen
	if not ResourceLoader.exists(path):
		path = "res://scenes/screens/%s.tscn" % screen
	var n := _arg("at", "0,0,0").split(",")
	var run := GameState.to_dict()
	var cfg := ConfigFile.new()
	cfg.set_value("save", "screen", path)
	cfg.set_value("save", "unix", Time.get_unix_time_from_system() - float(_arg("ago", "9999")))
	cfg.set_value("save", "run_keys", run.size())
	var flat := n.size() == 2
	cfg.set_value("pip", "position", Vector2(float(n[0]), float(n[1])) if flat else Vector3(float(n[0]), float(n[1]), float(n[2])))
	cfg.set_value("pip", "heading", Vector2.DOWN if flat else float(_arg("head", "0")))
	for key: String in run:
		cfg.set_value("run", key, run[key])
	cfg.save(SaveGame.path(1))
	GameState.reset()
