extends SmokeTest
## The race in The Divide (THE-357): a bot gets round at every tide against the rivals with nobody stuck, the held drift
## pushes and spins, the water puts a kart back on the road, and the town is given back afterwards.

const DT := 1.0 / 60.0


func test_a_held_drift_pushes_and_too_long_spins() -> void:
	var course := KartCourse.read("grey_lap")
	for i in course.halves.size():
		course.halves[i] = 80.0   # an open field: no wall to end a long drift
	for secs: float in [0.3, 0.9, 1.6, 3.0]:
		var body := KartBody.new()
		body.course = course
		body.place(course.start)
		body.trick = true
		body.speed = 15.0
		var spun := [0]
		var pushed := [0]
		body.spun.connect(func() -> void: spun[0] += 1)
		body.let_go.connect(func(push: int) -> void: pushed[0] = push)
		for i in int(secs / DT):
			body.step(DT, 1.0, 0.0, 1.0, true)
		if body.spinning <= 0.0:
			body.step(DT, 1.0, 0.0, 0.0, false)
		if secs > KartBody.SPIN_AT:
			check(spun[0] >= 1, "%.1f s of drift never spun" % secs)
		else:
			check(spun[0] == 0, "%.1f s of drift spun" % secs)
			check(pushed[0] == (0 if secs < 0.6 else 1 if secs < 1.25 else 2), "%.1f s of drift gave push %d" % [secs, pushed[0]])


func test_the_race_in_the_divide() -> void:
	var kept := KartMemory.path
	KartMemory.path = "user://kart_race_test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KartMemory.path))
	var tree := Engine.get_main_loop() as SceneTree
	var town := (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	tree.root.add_child(town)
	for side: String in ["archduke", "duchess"]:   # the last one races
		town.race.memory.side = side
		await town.race.race()
		var four: Array = town.race.game.racers.map(func(r: KartRace.Racer) -> String: return r.side)
		check(town.race.game._talk.text.contains("wrong hat"), "Morris didn't explain himself")
		check(four.count("archduke") == 2 and four.count("duchess") == 2 and four[0] == side, "sides for %s: %s" % [side, four])
		MinigameLink.leave()
	var stood: Vector3 = town.pip.position
	var host: KartTown = town.race
	await host.race({"plan": "low", "autopilot": true, "auto_who": {"pace": 1.0, "cut": "always", "effort": 1.0, "drifts": true}})
	var game := host.game
	check(game != null and game.racers.size() == 4, "no race")
	var folk: DivideFolk = town.folk
	check(folk.away and not folk.is_visible_in_tree(), "somebody is out on race day")
	if game != null:
		game.set_process(false)
		for plan: String in ["low", "high", "turn"]:
			if plan != "low":
				game.plan = plan
				game.begin()
			_drive(game, plan)
		_wash_one(game)
		check(host.memory.champion != "" and host.memory.races == 3, "nobody remembers the races")
		check(host.memory.flags in ["archduke", "duchess"], "no side won")
		check(host._flags != null, "no flags for the winner")
		MinigameLink.leave()
	check(host.game == null and not town.held and town.pip.visible, "the town wasn't given back")
	check(town.ground.tide == ("high" if host.memory.flags == "archduke" else "low"), "the winners don't have their tide")
	check(Vector2(town.pip.position.x - stood.x, town.pip.position.z - stood.z).length() < 0.5, "Pip isn't where he was")
	check(not folk.away and folk.is_visible_in_tree() and not town.ground.freed, "the people or the gate aren't as they were")
	check(host._hidden.is_empty() and host._combed.is_empty(), "something is still put away")
	town.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KartMemory.path))
	KartMemory.path = kept


func _drive(game: KartRace, plan: String) -> void:
	game._countdown(20.0)
	var still := {}
	var steps := 0
	while game.state == KartGame.State.RACE and steps < 60 * 200:
		var h := game._hands()
		if h["fart"]:
			game._fart()
		game._steer = move_toward(game._steer, h["steer"], DT * 7.0)
		game._race(DT, h)
		steps += 1
		for r in game.racers:
			still[r.id] = int(still.get(r.id, 0)) + 1 if absf(r.body.speed) < 1.5 and r.washing <= 0.0 and game.time > 4.0 else 0
			if still[r.id] == 180:
				check(false, "%s tide: %s stuck at %d m" % [plan, r.id, int(r.body.s)])
			if absf(r.body.u) > r.body.course.half_width(r.body.s) + 0.3:
				check(false, "%s tide: %s over the barrier at %d m" % [plan, r.id, int(r.body.s)])
				return
	check(game.lap_times.size() == game.course.laps, "%s tide: %d laps" % [plan, game.lap_times.size()])
	check(game.rung == (plan == "turn"), "%s tide: the bell was wrong" % plan)
	check(game._card.visible, "%s tide: no card" % plan)


## A kart on the harbour floor with the tide in is carried back to the road, no laps lost or gained.
func _wash_one(game: KartRace) -> void:
	game.plan = "high"
	game.begin()
	game._countdown(20.0)
	var me := game.racers[0]
	me.body.course = game.course.cut
	me.body.place(game.course.cut.length * 0.55)
	me.gone = wrapf(me.body.course.round_at(me.body.s) - game.course.start, 0.0, game.course.length)
	game._gone = me.gone
	var before := me.gone
	game._race(DT, game._hands())
	check(me.washing > 0.0, "the tide didn't take a kart in deep water")
	for i in int(KartRace.WASH / DT) + 2:
		game._race(DT, game._hands())
	check(me.washing <= 0.0 and me.body.course == game.course, "never put back on the road")
	check(absf(me.gone - before) < 60.0, "washing moved it %.0f m round" % (me.gone - before))
