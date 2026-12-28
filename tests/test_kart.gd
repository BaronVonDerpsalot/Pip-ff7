extends SmokeTest
## The kart test drive (THE-336): a bot gets round both circuits cleanly, boosts and barriers do what they say, and the
## grey-box race runs from the lights to the card and gives the player's run back.


func test_a_bot_gets_round() -> void:
	for id: String in ["grey_lap", "market"]:
		var course := KartCourse.read(id)
		var body := KartBody.new()
		body.course = course
		body.place(course.start)
		var gone := 0.0
		var secs := 0.0
		while gone < course.length * 2.0 and secs < 200.0:
			var hands := body.bot()
			var before := body.s
			body.step(1.0 / 60.0, hands["go"], hands["brake"], hands["steer"], hands["drift"])
			gone += wrapf(body.s - before, -course.length * 0.5, course.length * 0.5)
			secs += 1.0 / 60.0
			if absf(body.u) > course.half_width(body.s):
				check(false, "%s: through the barrier at %d m" % [id, int(body.s)])
				break
		check(gone >= course.length * 2.0, "%s: only %d m in %d s" % [id, int(gone), int(secs)])
		check(body.bumps == 0, "%s: the bot hit %d barriers" % [id, body.bumps])


func test_barriers_never_stick() -> void:
	# full lock into the wall, both ways, with the pedal down: it must keep moving
	for steer: float in [-1.0, 1.0]:
		var body := KartBody.new()
		body.course = KartCourse.read("grey_lap")
		body.place(body.course.start)
		for i in 60 * 6:
			body.step(1.0 / 60.0, 1.0, 0.0, steer, false)
		for i in 60 * 3:
			body.step(1.0 / 60.0, 1.0, 0.0, 0.0, false)
		check(body.speed > 5.0, "stuck on the barrier at %.1f m/s" % body.speed)


func test_drift_fills_the_tank_and_a_fart_spends_it() -> void:
	var body := KartBody.new()
	body.course = KartCourse.read("grey_lap")
	for i in body.course.halves.size():
		body.course.halves[i] = 80.0   # an open field: a full drift turns tighter than the road does
	body.place(body.course.start)
	body.tank = 0.0
	check(not body.fart(), "boosted on an empty tank")
	body.speed = 15.0
	for i in 60 + int(KartBody.HOP_SECONDS * 60.0):   # the jump comes first
		body.step(1.0 / 60.0, 1.0, 0.0, 1.0, true)
	check(body.tank > 0.3, "a second of drifting gave %.2f" % body.tank)
	body.tank = 1.0
	body.place(body.course.start)
	body.speed = KartBody.TOP
	check(body.fart(), "wouldn't boost on a full tank")
	for i in 30:
		body.step(1.0 / 60.0, 1.0, 0.0, 0.0, false)
	check(body.speed > KartBody.TOP + 2.0, "the boost only reached %.1f" % body.speed)


func test_the_race_runs_and_gives_the_run_back() -> void:
	GameState.set_flag("kart_test_mine", 7)
	var folder := SaveGame.folder
	var tree := Engine.get_main_loop() as SceneTree
	var page := (load("res://scenes/kart/kart_test.tscn") as PackedScene).instantiate()
	tree.root.add_child(page)
	page.autopilot = true
	page.drive("grey_lap")
	var game: KartGame = page.game
	check(game != null, "no race")
	if game != null:
		game.set_process(false)
		game._countdown(10.0)
		check(game.state == KartGame.State.RACE, "the lights never went")
		game.frames.append(0.016)
		var steps := 0
		while game.state == KartGame.State.RACE and steps < 60 * 200:
			var hands := game._hands()
			game._steer = hands["steer"]
			game._race(1.0 / 60.0, hands)
			steps += 1
		check(game.lap_times.size() == game.course.laps, "%d laps" % game.lap_times.size())
		check(game._card.visible and game._card_body.text.contains("Frame rate"), "no card")
		GameState.set_flag("kart_test_mine", 1)
		MinigameLink.leave()
	check(page.game == null and page._menu.visible, "didn't come back to the front page")
	check(int(GameState.get_flag("kart_test_mine")) == 7 and SaveGame.folder == folder, "the run wasn't given back")
	page.free()
	GameState.set_flag("kart_test_mine", false)
