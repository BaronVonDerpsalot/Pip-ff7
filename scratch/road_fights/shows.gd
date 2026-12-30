extends "res://scratch/road_fights/hitch.gd"
## Every fart's show on the real road (FartShows): checks, and a sheet of pictures of each with `--pics=`. `--show=stink,squeak` picks some;
## `--short=1` plays the short ones instead (farts only). `--compost=box` has that scene of Compost cloud's (CompostShows.ALL).
## `feed`, `limit`, `bonk`, `blow`, `start` and `last` are the rest of the fight's shots. `--tap=perfect` (or good, miss) times them. `--only=0` is the lone blob, 1 the three bloblings.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 --resolution 640x360 res://scratch/road_fights/shows.tscn -- --show=stink --tap=perfect --pics=/tmp/shows

const EVERY := 6   ## frames between pictures

var fight: TurnFight
var tap := "good"
var taking := false


func _args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var pair := a.trim_prefix("--").split("=")
		if pair.size() == 2:
			out[pair[0]] = pair[1]
	return out


func _run() -> void:
	var args := _args()
	dir = args.get("pics", "")
	tap = args.get("tap", "good")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	var j: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json")) as Dictionary)["jump"]
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	GameState.set_flag("firefly_joined", true)
	SaveGame.place_at(j["scene"], Vector3(j["at"][0], 0.0, j["at"][1]), j["heading"])
	tree.change_scene_to_file(j["scene"])
	RenderingServer.render_loop_enabled = false
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	GameState.set_flag("firefly_joined", true)
	var f: Dictionary = road.foes[int(args.get("only", "1"))]
	road.town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	for flag: String in _flags():
		GameState.set_flag(flag, true)
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	road._touched(f, f["at"])
	RenderingServer.render_loop_enabled = dir != ""
	while fight == null:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	var list: PackedStringArray = String(args.get("show", "toot")).split(",")
	while not fight.fit_to_see:
		await tree.process_frame
	if "start" in list:
		await film("start", func() -> void:
			while fight._busy:
				await tree.process_frame)
	RenderingServer.render_loop_enabled = false
	while ScreenChanger.busy or fight._busy:
		await tree.process_frame
	if args.has("compost"):
		CompostShows.bag = [args["compost"]] as Array[String]
	held = fight
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	await _played()
	fight._busy = true
	fight.menu = TurnFight.Menu.NONE
	fight._show_menus()
	var stage := fight._stage
	ok(stage.film == 0.0, "the opening shot is over before he can choose")
	for id in list:
		if id == "start":
			continue
		for g in fight.foes:
			g.max_hp = 400
			g.hp = 400
		var foe := fight._alive()[fight._alive().size() - 1]
		var fp := fight.pip_fp
		var act: Callable
		match id:
			"feed":
				fight.light = 5
				act = fight._pip_feed
			"limit":
				act = fight._pip_limit.bind(foe)
			"bonk":
				act = fight._pip_bonk.bind(foe)
			"blow":
				var blow: Dictionary = {"name": "A blow", "kind": "lunge", "dmg": [1, 2], "hit": 1.0, "sure": true}
				act = fight._foe_move.bind(foe, blow)
			"last":
				act = func() -> void:
					for g in fight._alive():
						if g != foe:
							g.hp = 0
							g.sprite.visible = false
					foe.sick = 0.6
					fight._sicken(foe, 999)
					while fight._bursting > 0:
						await tree.process_frame
			_:
				act = fight._make_happen.bind(TurnFight.SHOW + id)
				if args.get("short", "") != "":   # as it is from the second time in a fight
					fight.farts = BattleData.farts().filter(func(g: Dictionary) -> bool: return g["id"] == id)
					fight.pip_fp = 30
					fp = 30 - int(fight.farts[0]["cost"])
					fight._shows.seen[id] = true
					act = fight._pip_fart.bind(0, foe)
		var seconds := await film(id, act)
		await wait(0.7)
		while Engine.time_scale < 1.0:   # slow motion runs on the real clock
			await tree.process_frame
		print("SHOW %s took %.1f s to watch" % [id, seconds])
		if args.get("short", "") != "" and id != "compost":   # which has none
			ok(seconds < 3.2, "%s: the short one is short" % id)
		if id == "last":
			continue
		if id == "limit":
			ok(foe.hp <= 400 - 60 and foe.hp >= 400 - 72, "the Limit takes %d" % (400 - foe.hp))
		ok(fight._pip_sprite.position.distance_to(TurnFight.PIP_AT) < 1.0 and is_zero_approx(float(stage._lifts.get(fight._pip_sprite, 0.0)))
				and is_zero_approx(float(stage._turns.get(fight._pip_sprite, 0.0))) and fight._pip_gait == "idle" and fight._pip_live.fight_pose().hold == &""
				and fight._pip_live.rest == PipLive3D.Rest.STAND and fight._pip_live.turn_speed < 20.0, "%s: he is back in his place, right way up" % id)
		ok(is_zero_approx(stage.film) and stage.push < 0.03 and fight._foe_win.modulate.a > 0.99 and fight._lens.visible and fight._ff_sprite.visible and not stage.book.visible
				and is_equal_approx(Engine.time_scale, 1.0), "%s: and so are the camera, the windows and the clock" % id)
		ok(fight.foes.all(func(g: BattleFoe) -> bool: return g.sprite.position.distance_to(g.at) < 1.0 and is_zero_approx(float(stage._lifts.get(g.sprite, 0.0)))), "%s: and the foes" % id)
		if id != "feed" and id not in ["bonk", "blow", "limit"]:
			ok(fight.pip_fp == fp, "%s: looking costs nothing" % id)
	held = null
	Combat.autopilot = true
	for g in fight._alive():
		fight._sicken(g, 999)
	fight._busy = false
	while tree.paused or ScreenChanger.busy or is_instance_valid(fight):
		await tree.process_frame
	SaveGame.clear_all()
	RenderingServer.render_loop_enabled = true
	await tree.process_frame
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await stop(bad)


## More flags for the fight to start with.
func _flags() -> Array:
	return []


## For reel.gd: the fight is his now.
func _played() -> void:
	pass


## Runs `act`, tapping when it is time, and takes a picture every EVERY frames. Gives back the game seconds it took.
func film(named: String, act: Callable) -> float:
	var over := [false]
	var go := func() -> void:
		await act.call()
		over[0] = true
	go.call()
	var n := 0
	var frame := 0
	var spent := 0.0
	while not over[0]:
		# The cloud's own steps need every frame drawn, the world only the ones there is a picture of.
		RenderingServer.render_loop_enabled = dir != ""
		get_tree().root.disable_3d = (frame + 1) % EVERY != 0
		await get_tree().process_frame
		frame += 1
		spent += Feel.real(get_process_delta_time())   # as long as it takes to watch
		if fight._waiting_for_a:
			fight._waiting_for_a = false
			fight._confirmed.emit()
		var ring := fight._ring
		if is_instance_valid(ring) and not ring.closing() and frame % 4 == 0:
			ring.press(ring.steps[ring.at_step])
		if is_instance_valid(ring) and ring.grade == "" and ring._t >= {"perfect": 0.75, "good": 0.62, "miss": 0.3}[tap]:
			ring.tap()
		if dir != "" and frame % EVERY == 0:
			var img := get_viewport().get_texture().get_image()
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir.path_join("%s_%03d.png" % [named, n]))
			n += 1
	RenderingServer.render_loop_enabled = false
	get_tree().root.disable_3d = false
	return spent
