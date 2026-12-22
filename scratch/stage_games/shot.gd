extends Node
## Pictures of a music minigame in its arena, played by its autopilot:
##   xvfb-run -a godot --path . --fixed-fps 30 res://scratch/stage_games/shot.tscn -- <scene> <out dir> <seconds,...>
## (Without --fixed-fps for the games on the beat: the song runs in real time.)
## Prints how the set stands at each picture. Nothing is drawn in between, so it is quick without a graphics card.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var arena := (load(args[0]) as PackedScene).instantiate() as MinigameArena
	add_child(arena)
	var game := arena.game
	DirAccess.make_dir_recursive_absolute(args[1])
	var t := 0.0
	RenderingServer.render_loop_enabled = false
	for stop in args[2].split(","):
		while t < float(stop):
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 2.0 and game.get("_state") == "idle":
				game.set("autopilot", true)
				game.call("_talk")
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_jpg("%s/%s_%s.jpg" % [args[1], args[0].get_file().get_basename(), stop], 0.88)
		RenderingServer.render_loop_enabled = false
		print("SHOT %s: %s crowd %s gas %s awake %s" % [stop, game.get("_state"), game.get("_crowd"),
				(game.get("_meter") as GasMeter).gas if game.get("_meter") != null else "-", game.get("awake")])
	get_tree().quit()
