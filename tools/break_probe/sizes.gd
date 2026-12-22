extends Node
## Screen sizes (THE-264): a picture of the title, the pause menu and a minigame at this window size.
##   xvfb-run -a -s "-screen 0 3840x2160x24" godot --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x1024
##     --path . res://tools/break_probe/sizes.tscn -- --bot --out=/tmp/sizes

var out := "user://sizes"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	SaveGame.folder = "user://sizes_probe/"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var size := get_window().size
	get_viewport().get_texture().get_image().save_png("%s/%s_%dx%d.png" % [out, name, size.x, size.y])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for leg: Array in [["title", "res://scenes/title_screen.tscn"], ["menu", "res://scenes/screens/marsh.tscn"],
			["duet", "res://scenes/minigames/frog_duet.tscn"]]:
		get_tree().change_scene_to_file(leg[1])
		await get_tree().create_timer(2.5).timeout
		if leg[0] == "menu":
			for box in get_tree().get_nodes_in_group(&"dialogue_box"):
				box.free()
			PauseMenu.open()
			await get_tree().create_timer(0.5, true).timeout
		await _shot(leg[0])
		PauseMenu.close()
	get_tree().quit()
