extends SceneTree
## Cloud probe: opens each screen named after `--` and saves a screenshot of it to the out folder, plus a log
## line with Pip's start, the walk area test at his feet and each exit's target. Run (recipes/release.md):
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 \
##     --path <copy of repo> -s tools/prologue/probe_shots.gd -- <out dir> <screen id> [<screen id> ...]

var _out := ""
var _ids: Array[String] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	for i in range(1, args.size()):
		_ids.append(args[i])
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	# No class names from the game in this file: it compiles before the autoloads exist (recipes/godot.md).
	(load("res://scripts/save_game.gd") as GDScript).set("autosave_enabled", false)
	for id in _ids:
		var path := "res://scenes/screens/%s.tscn" % id
		if not ResourceLoader.exists(path):
			print("PROBE %s: missing" % id)
			continue
		change_scene_to_file(path)
		await scene_changed
		for i in 25:
			await process_frame
		var s := current_scene
		var info := "PROBE %s" % id
		if s.has_method("is_walkable"):
			var pip: Node2D = s.get("pip")
			info += " pip=%s walkable=%s" % [pip.position, s.call("is_walkable", pip.position)]
			for e: Node in s.get("exits"):
				info += " exit[%s->%s]" % [e.name, str(e.get("to_screen")).get_file().get_basename()]
		print(info)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(960, 540)
		img.save_png("%s/%s.png" % [_out, id])
	quit()
