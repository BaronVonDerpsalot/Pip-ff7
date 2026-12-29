extends SmokeTest
## The race in The Divide (THE-357): a bot gets round at every tide against the rivals with nobody stuck, the held drift
## pushes and never spins, the water puts a kart back on the road, and the town is given back afterwards.

const DT := 1.0 / 60.0


func test_a_held_drift_pushes_and_never_spins() -> void:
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
		body.step(DT, 1.0, 0.0, 0.0, false)
		check(spun[0] == 0, "%.1f s of drift spun" % secs)
		# the jump takes the first quarter second before there is any drift to charge
		check(pushed[0] == (0 if secs < 0.8 else 1 if secs < 1.45 else 2), "%.1f s of drift gave push %d" % [secs, pushed[0]])


func test_a_drift_jumps_and_the_stick_draws_the_arc() -> void:
	var course := KartCourse.read("grey_lap")
	for i in course.halves.size():
		course.halves[i] = 80.0
	var turned := {}
	for stick: float in [1.0, 0.0, -1.0]:
		var body := KartBody.new()
		body.course = course
		body.place(course.start)
		body.trick = true
		body.speed = 15.0
		body.step(DT, 1.0, 0.0, 1.0, true)
		check(body.hop > 0.0 and body.drift == 0, "no jump before the drift")
		for i in int(KartBody.HOP_SECONDS / DT) + 2:
			body.step(DT, 1.0, 0.0, 1.0, true)
		check(body.drift == 1, "no drift on landing")
		var from := body.heading
		for i in 30:
			body.step(DT, 1.0, 0.0, stick, true)
		turned[stick] = absf(angle_difference(from, body.heading))
	check(turned[1.0] > turned[0.0] and turned[0.0] > turned[-1.0] and turned[-1.0] < turned[1.0] * 0.2, "the stick doesn't draw the arc: %s" % turned)


func test_a_held_line_never_turns_the_other_way() -> void:
	var course := KartCourse.read("grey_lap")
	for i in course.halves.size():
		course.halves[i] = 80.0
	var body := KartBody.new()
	body.course = course
	body.place(course.start)
	body.trick = true
	body.holds_line = true
	body.speed = 15.0
	var hops := [0]
	body.hopped.connect(func() -> void: hops[0] += 1)
	for i in 30:   # hops with the stick straight, and waits for a side
		body.step(DT, 1.0, 0.0, 0.0, true)
	check(body.drift == 0, "a drift with no side picked")
	for i in 5:
		body.step(DT, 1.0, 0.0, 1.0, true)
	check(body.drift == 1, "the queued drift never started")
	for i in 60:
		var was := body.heading
		if i == 20:
			body.airborne = true   # a bump
		if i == 40:
			body.speed = 5.0       # and a wall
		body.step(DT, 1.0, 0.0, -1.0, true)
		check(body.drift == 1 and angle_difference(was, body.heading) <= 0.001, "it turned the other way at step %d" % i)   # full counter-steer is straight on
	body.step(DT, 1.0, 0.0, -1.0, false)
	check(body.drift == 0, "letting go didn't end it")
	check(hops[0] == 1, "one press hopped %d times" % hops[0])


func test_a_held_one_is_a_better_deal_and_costs_the_steering() -> void:
	var course := KartCourse.read("grey_lap")
	for i in course.halves.size():
		course.halves[i] = 200.0
	var per_tank := []
	var turned := []
	for secs: float in [0.05, 2.0]:
		var body := KartBody.new()
		body.course = course
		body.place(course.start)
		body.builds = true
		body.tank = 1.0
		body.speed = 15.0
		var from := body.heading
		for i in int(secs / DT) + 1:
			body.wind(DT, true)
			body.step(DT, 1.0, 0.0, 1.0, false)
		turned.append(absf(angle_difference(from, body.heading)) / ((int(secs / DT) + 1) * DT))
		body.wind(DT, false)
		check(body.boost > 0.0 and not body.winding, "letting go didn't fire")
		per_tank.append(body.boost / (1.0 - body.tank - 0.0))
	check(per_tank[1] > per_tank[0] * 1.3, "the big one isn't the better deal: %s" % [per_tank])
	check(turned[1] < turned[0] * 0.75, "holding it in doesn't cost the steering: %s" % [turned])


func test_race_for_fun_puts_no_flag_up() -> void:
	GameState.towns.erase(KartMemory.KEY)
	var tree := Engine.get_main_loop() as SceneTree
	var town := (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	tree.root.add_child(town)
	var host: KartTown = town.race
	var had := [GameState.get_flag(KartGarage.SHOWN_ROUND), GameState.get_flag(KartGarage.SEAT), GameState.get_flag(KartGarage.DRIFT)]
	GameState.set_flag(KartGarage.DRIFT, false)
	GameState.set_flag(KartGarage.SHOWN_ROUND, false)
	GameState.set_flag(KartGarage.SEAT, false)
	check(not host.farts_fitted() and not KartTown.garage_known(), "Tad's work is in before he has done it")
	check(not host.drift_taught(), "he drifts before anybody has taught him")
	host.ask()
	for b in host._ask.find_children("*", "Button", true, false):
		check(not (b as Button).text.begins_with("Held drift"), "the menu gives the drift away")
		check((b as Button).text != "Tad's garage", "the menu gives the garage away")
	var buttons := host._ask.find_children("*", "Button", true, false)
	check((buttons[0] as Button).text == "Race for fun", "no race for fun")
	if not host.knows_sides():
		check((buttons[1] as Button).disabled and (buttons[2] as Button).disabled, "he can take a side he knows nothing of")
	await tree.process_frame
	await tree.process_frame
	var press := InputEventAction.new()
	press.action = "talk"
	press.pressed = true
	host._unhandled_input(press)   # Talk on the menu, as from a pad
	for i in 600:
		if host.game != null:
			break
		await tree.process_frame
	var game := host.game
	check(game != null, "Talk didn't start the race")
	if game != null:
		game.set_process(false)
		game.autopilot = true
		game.auto_who = {"pace": 1.0, "cut": "always", "effort": 1.0, "drifts": true}
		game.plan = "low"
		game.begin()
		check(game.racers[0].side == "", "Pip was given a side")
		check(not game.farts, "the kart farts before Tad has fitted it")
		var hops := [0]
		game.body.hopped.connect(func() -> void: hops[0] += 1)
		game.body.speed = 15.0
		game.body.step(DT, 1.0, 0.0, 1.0, true)
		check(hops[0] == 0 and game.body.drift == 0 and not game.drifts, "he hops before the lesson")
		game.begin()
		game.body.tank = 1.0
		game._fart()
		check(game.body.boost <= 0.0, "it boosted anyway")
		game._toot()
		check(not game._toots.is_empty() and game.body.boost <= 0.0, "no little one for the hop, or it pushed")
		for r in game.racers:
			check(not KartRace.mates(r.side, ""), "somebody is on his side")
		_drive(game, "low")
		check(host.memory.races == 1 and host.memory.side == "" and host.memory.flags == "", "a race for fun moved the story")
		MinigameLink.leave()
	check(host.game == null and not town.held, "the town wasn't given back")
	town.free()
	GameState.set_flag(KartGarage.SHOWN_ROUND, had[0] == true)
	GameState.set_flag(KartGarage.SEAT, had[1] == true)
	GameState.set_flag(KartGarage.DRIFT, had[2] == true)
	GameState.towns.erase(KartMemory.KEY)


func test_the_race_in_the_divide() -> void:
	GameState.towns.erase(KartMemory.KEY)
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
	var loft: Node3D = town._way_nodes["try1"]
	check(loft.position.y < -100.0, "the Loft Walk is still across the road")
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
	check(host._sunk.is_empty() and is_zero_approx(loft.position.y), "the Loft Walk didn't come back")
	town.free()
	GameState.towns.erase(KartMemory.KEY)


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
