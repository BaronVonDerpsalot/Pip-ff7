extends Node
## Pictures of the phone's buttons (THE-389): walking in Wickwater, then the piano's long push.
## xvfb-run -a godot --path . --resolution 1920x1080 res://scratch/touch_buttons/shots.tscn -- --out=/tmp/shots

var out := "/tmp/shots"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.reset()
	for f: String in ["heard_prologue", "seen_intro", "arrived"]:
		GameState.set_flag(f)
	get_tree().set_deferred("current_scene", null)
	await _secs(1.0)
	get_tree().change_scene_to_file("res://scenes/wickwater_3d.tscn")
	RenderingServer.render_loop_enabled = false   # nothing drawn while it waits
	await _secs(12.0)
	for t: TouchControls in get_tree().root.find_children("*", "TouchControls", true, false):
		t.visible = true
	await _secs(2.0)
	await _save("walk")
	var scene := get_tree().current_scene
	_press(Vector2(120, 110))
	await _secs(1.0)
	await _save("menu")
	_press(Vector2(1500, 670))
	await _secs(1.0)
	MurkBand.rehearsal = {"off": true}
	var murk := MurkWall.new()
	scene.add_child(murk)
	var night := NightPiano.bring(scene, scene.call("pip_node").global_position, 60.0, 0.0, murk)
	await _secs(2.0)
	night.play()
	await _secs(9.0)

	await _save("piano")
	get_tree().quit()

func _press(at: Vector2) -> void:
	for down: bool in [true, false]:
		for t: TouchControls in get_tree().root.find_children("*", "TouchControls", true, false):
			var e := InputEventScreenTouch.new()
			e.position = at
			e.pressed = down
			t._input(e)
		await get_tree().process_frame
		await get_tree().process_frame

func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout

func _save(name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))
	RenderingServer.render_loop_enabled = false
