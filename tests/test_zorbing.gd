extends SmokeTest
## Pip goes zorbing (THE-288): the hill can be got down, on the easy setting with no hands at all, and normally by
## something that steers; nothing stands in a stream; and Pip's title-card outfit is built.


func test_course_is_sound() -> void:
	for list: Array in [ZorbCourse.SHEEP, ZorbCourse.MUSHROOMS]:
		for p: Array in list:
			check(not ZorbCourse.in_gap(p[0]) and absf(p[1]) < ZorbCourse.half_width(p[0]), "something stands off the run at %s" % [p])
	for c: float in ZorbCourse.CHECKPOINTS:
		check(not ZorbCourse.in_gap(c + 2.0) and not ZorbCourse.on_ramp(c + 2.0), "checkpoint %d is on a stream" % int(c))


func test_the_hill_can_be_got_down() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var arena := (load("res://scenes/minigames/zorbing.tscn") as PackedScene).instantiate() as MinigameArena
	tree.root.add_child(arena)
	var game := arena.game
	game.set_process(false)
	var was := GameSettings.easy_minigames
	for easy: bool in [true, false]:
		GameSettings.easy_minigames = easy
		MinigameAssist.apply(game)
		game.start_run()
		game.state = "run"
		game.vs = 6.0
		var steps := 0
		while game.s < ZorbCourse.LENGTH and steps < 120 * 60:
			game.step(1.0 / 60.0, Vector2.ZERO if easy else game._steer_self())
			steps += 1
		check(game.s >= ZorbCourse.LENGTH, "%s: stopped at %d m" % ["easy" if easy else "steered", int(game.s)])
	GameSettings.easy_minigames = was
	check(game._pip._outfit.size() >= 2, "no jacket or no shades")
	arena.free()
