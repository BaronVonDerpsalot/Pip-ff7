extends Node
## Runs whole races in The Divide by bot, as fast as it can, and says how they went:
##   godot --headless --path . res://scratch/kart/race.tscn -- [plan=turn|low|high] [cut=always|never] [n=3] [trick=0|1] [pace=1.0] [side=duchess] [build=bathtub,mangle,teapot,rod,teal] [farts=0 [drift=0]]
## Under xvfb-run, `shot=<dir>` takes pictures on the way round the first race instead, `at=` picking metres round.

const DT := 1.0 / 60.0
var town: Node3D
var opt := {"plan": "turn", "cut": "never", "n": "3", "trick": "1", "pace": "1.0"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	GameState.towns.erase(KartMemory.KEY)
	town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	town.race.memory.trick = opt["trick"] == "1"
	town.race.memory.side = opt.get("side", "archduke")
	if opt.has("champion"):
		town.race.memory.champion = opt["champion"]
		town.race.memory.flags = opt["side"]
		town.race._fly_flags()
	GameState.set_flag(KartGarage.SEAT, opt.get("farts", "1") == "1")
	GameState.set_flag(KartGarage.DRIFT, opt.get("drift", "1") == "1")
	var build := {}
	for i in String(opt.get("build", "")).split(",", false).size():
		build[["body", "wheels", "exhaust", "top", "colour"][i]] = String(opt["build"]).split(",")[i]
	await town.race.race({"build": KartParts.RED.merged(build, true) if not build.is_empty() else {}, "plan": opt["plan"], "autopilot": true, "auto_who": {"pace": 1.0, "cut": opt["cut"], "effort": float(opt["pace"]), "drifts": opt["trick"] == "1", "boost": opt.get("boost", "small")}})
	var game: KartRace = town.race.game
	print("lap %.0f m, cut %.0f m from %.0f for %.0f; put away %d, pulled %d" % [game.course.length, game.course.cut.length, game.course.cut.leaves, game.course.cut.spans, town.race.put_away, town.race.pulled])
	if opt.has("shot"):
		await _pictures(game)
		get_tree().quit()
		return
	for i in int(opt["n"]):
		if i > 0:
			game.begin()
		_run(game)
	MinigameLink.leave()
	await get_tree().process_frame
	print("back in town: ", not town.held, ", Pip shown: ", town.pip.visible)
	get_tree().quit()


func _run(game: KartRace) -> void:
	var stuck := {}
	var most := {}
	var spins := {}
	var gaps := PackedFloat32Array()
	var shifts := 0
	var last := 0
	var used := {}
	var blown: Array[float] = []
	var boosted := 0
	var tally := func(size: float) -> void: blown.append(size)
	game.body.blown.connect(tally)
	var us := Time.get_ticks_usec()
	game._countdown(20.0)
	var where := {}
	for r in game.racers:
		if not r.body.bumped.is_connected(_bump.bind(r)):
			r.body.bumped.connect(_bump.bind(r))
	_bumps = where
	var step := 0
	while game.state == KartGame.State.RACE and step < 60 * 260:
		_step(game)
		step += 1
		boosted += int(game.body.boost > 0.0)
		for r in game.racers:
			if absf(r.body.speed) < 1.5 and r.washing <= 0.0 and game.time > 4.0:
				stuck[r.id] = int(stuck.get(r.id, 0)) + 1
			if r.body.spinning > 0.98:
				spins[r.id] = int(spins.get(r.id, 0)) + 1
			if r.body.course.main != null and absf(r.body.s - 60.0) < 0.2:
				used[r.id] = int(used.get(r.id, 0)) + 1
			most[r.id] = maxf(most.get(r.id, 0.0), absf(r.body.u) - r.body.course.half_width(r.body.s))
		if step % 30 == 0:
			var g: Array = game.racers.map(func(r: KartRace.Racer) -> float: return r.gone)
			gaps.append(g.max() - g.min())
		if game.racers[0].place != last:
			shifts += 1
			last = game.racers[0].place
	game.body.blown.disconnect(tally)
	print("  blew %d, mean size %.2f, boosting %.1f s" % [blown.size(), blown.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(blown.size(), 1), boosted * DT])
	var sum := 0.0
	for g in gaps:
		sum += g
	print("%s in %.1f s; laps %s; Pip %s; spread %.0f m on average; his place changed %d times" % ["finished" if game.state == KartGame.State.DONE else "NEVER FINISHED", game.time,
			game.lap_times.map(func(t: float) -> String: return "%.1f" % t), BarrowRace.ordinal(game.racers[0].place), sum / maxf(gaps.size(), 1), shifts])
	for r in game.racers:
		print("  %-7s place %d gone %.0f bumps %d stuck %d spins %d cut %d over the edge %.2f hits %s" % [r.id, r.place, r.gone, r.body.bumps, stuck.get(r.id, 0), spins.get(r.id, 0), used.get(r.id, 0), most[r.id], game._hits.get(r.id, 0)])
	print("  bumps ", _bumps)
	print("  washed %d, tide %.2f, %.3f ms a step" % [game.washed, game.level, (Time.get_ticks_usec() - us) / 1000.0 / step])


var _bumps := {}


func _bump(_hard: float, r: KartRace.Racer) -> void:
	var k := "%s %s %d" % [r.id, "cut" if r.body.course.main != null else "lap", int(r.body.s / 15.0) * 15]
	_bumps[k] = int(_bumps.get(k, 0)) + 1


func _step(game: KartRace) -> void:
	var h := game._hands()
	if h["fart"]:
		game._fart()
	game._steer = move_toward(game._steer, h["steer"], DT * 7.0)
	game._race(DT, h)


func _pictures(game: KartRace) -> void:
	var dir: String = opt["shot"]
	DirAccess.make_dir_recursive_absolute(dir)
	await _snap(dir, "grid")
	game.set_process(false)
	game._countdown(20.0)
	RenderingServer.render_loop_enabled = false   # draw only what is looked at (needs --fixed-fps; drop it if the town gets GPU particles)
	for at: String in String(opt.get("at", "40,90,190,260,330,400,470,540")).split(","):
		while game._gone < float(at) and game.state == KartGame.State.RACE:
			_step(game)
			game._film(DT)
		RenderingServer.render_loop_enabled = true
		game.set_process(true)
		for i in 3:
			await get_tree().process_frame
		await _snap(dir, "at_" + at)
		RenderingServer.render_loop_enabled = false
		game.set_process(false)
	RenderingServer.render_loop_enabled = true
	if opt.has("card"):
		while game.state == KartGame.State.RACE:
			_step(game)
			game._film(DT)
		game.set_process(true)
		await get_tree().create_timer(1.0).timeout
		await _snap(dir, "card")
		MinigameLink.leave()
		town.put_pip(Vector2(68, 192))
		town._yaw = 2.0
		await get_tree().create_timer(0.5).timeout
		await _snap(dir, "after")
		town.race.ask()
		await get_tree().process_frame
		await _snap(dir, "ask")


func _snap(dir: String, called: String) -> void:
	await RenderingServer.frame_post_draw
	print(called, " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_viewport().get_texture().get_image().save_jpg(dir.path_join(called + ".jpg"), 0.9)
