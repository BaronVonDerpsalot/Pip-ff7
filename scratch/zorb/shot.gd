extends Node
## xvfb-run -a godot --path . --resolution 1280x720 res://scratch/zorb/shot.tscn -- <out dir> [--bot]
var arena: MinigameArena

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp/zorb"
	DirAccess.make_dir_recursive_absolute(out)
	arena = (load("res://scenes/minigames/zorbing.tscn") as PackedScene).instantiate()
	add_child(arena)
	var game := arena.game
	if OS.get_cmdline_user_args().has("--bot"):
		# The whole run in big steps, no pictures: does it finish, and how long does it take?
		for hands in ["steers", "brakes hard", "easy, hands off"]:
			GameSettings.ensure()
			GameSettings.easy_minigames = hands.begins_with("easy")
			MinigameAssist.apply(game)
			game.start_run()
			game.state = "run"
			game.vs = 6.0
			var t := 0.0
			var prev_falls := 0
			while game.s < ZorbCourse.LENGTH and t < 200.0:
				var lean: Vector2 = game._steer_self() if not hands.begins_with("easy") else Vector2.ZERO
				if hands == "brakes hard":
					lean.y = 1.0
				game.step(1.0 / 60.0, lean)
				game.time += 1.0 / 60.0
				t += 1.0 / 60.0
				if game.falls != prev_falls:
					prev_falls = game.falls
					print("  fell at s=%.0f u=%.1f y-ground=%.1f" % [game.s, game.u, game.y - ZorbCourse.ground(game.s)])
			print("%s: s=%.0f time=%.1f falls=%d beans=%d/%d" % [hands, game.s, game.time, game.falls, game.got, game._beans.size()])
		get_tree().quit()
		return
	await _wait(2.5)
	await _shot(out, "0_title")
	game.autopilot = true
	game.start_run()
	await _wait(1.0)
	await _shot(out, "1_count")
	var marks := [20.0, 62.0, 122.0, 163.0, 225.0, 330.0, 409.0]
	for m: float in marks:
		while game.s < m and game.state != "done":
			await get_tree().process_frame
		await _shot(out, "2_s%03d" % int(m))
	game.puff()
	await _wait(0.3)
	await _shot(out, "3_puff")
	while game.state != "done":
		await get_tree().process_frame
	await _wait(2.5)
	await _shot(out, "4_done")
	get_tree().quit()

func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)

func _shot(out: String, shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot_name])
