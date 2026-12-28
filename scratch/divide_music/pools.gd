extends Node
## Which songs play where in Tidesend: walks the banks, Tad's evening, the road, a fight on it and a race, and says PASS or FAIL.
## It needs a local_music/ (any tracks will do, under the ids in screen_music.json); with `-- --none` it checks that without one nothing starts,
## and with `-- --evening` only that review item 252 opens in Tad's evening.
##   godot --headless --path . --audio-driver Dummy res://scratch/divide_music/pools.tscn

var _bad := 0
var _was := ""


func _ready() -> void:
	_run.call_deferred()


func _process(_delta: float) -> void:
	if _playing() != _was:
		_was = _playing()
		print("  now: ", _was)


func _ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	_bad += 0 if good else 1


func _playing() -> String:
	var m := Music.current()
	return "nothing" if m == null else m.track_path.get_base_dir().get_file()


func _in(pool: String) -> bool:
	return Music.current() != null and Music.current().track_path in ScreenMusic.here(pool)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _stand(town: Node3D, at: Vector2) -> void:
	town.call("put_pip", at)
	await _wait(0.5)


func _done() -> void:
	SaveGame.clear_all()
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _run() -> void:
	var tree := get_tree()
	var none := OS.get_cmdline_user_args().has("--none")
	get_parent().remove_child(self)
	tree.root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.towns["divide"] = {"heard": {"dv_arrive_sight": 1, "dv_arrive": 1, "dv_arrive_quarrel": 1, "dv_arrive_after": 1, "dv_tolliver_gate": 1, "dv_tad_flypast": 1}}
	var evening := OS.get_cmdline_user_args().has("--evening")
	if evening:
		ReviewList._set_up((JSON.parse_string(FileAccess.get_file_as_string("res://data/review/evening_music.json")) as Dictionary)["jump"])
	load("res://scripts/towns/tidesend.gd").set("start_district", "divide")
	tree.change_scene_to_file("res://scenes/grey/tidesend.tscn")
	while tree.current_scene == null or not (tree.current_scene.get("here") is Node3D) or not bool((tree.current_scene.get("here") as Node).get("built")):
		await tree.process_frame
	var place := tree.current_scene
	var divide: Node3D = place.get("here")
	await _stand(divide, Vector2(60, 185))
	if evening:
		var tads: TadDay = (divide.get("quest") as DivideQuest).tad
		_ok(tads.evening() and tads.dusk.look == "dusk", "the item opens in Tad's evening")
		_ok(_in(DivideMusic.EVENING), "with its songs")
		_done()
		return
	if none:
		_ok(Music.current() == null, "no music on the Archduke's bank")
		await _stand(divide, Vector2(160, 170))
		_ok(Music.current() == null, "nor on the Duchess's")
	else:
		_ok(_in(DivideMusic.WEST), "the Archduke's bank has its own songs")
		await _wait(3.0)
		var at := Music.current()._player.get_playback_position()
		await _stand(divide, Vector2(160, 170))
		_ok(_in(DivideMusic.EAST), "the Duchess's bank has hers")
		await _stand(divide, Vector2(60, 185))
		var now := Music.current()._player.get_playback_position()
		_ok(_in(DivideMusic.WEST) and now > at and now < at + 2.0, "and going back picks his up where it was (%.1f s, then %.1f)" % [at, now])
		var tad: TadDay = (divide.get("quest") as DivideQuest).tad
		tad.dusk.turn("dusk")
		await _wait(0.5)
		_ok(_in(DivideMusic.EVENING), "Tad's evening has songs for the dark")
		tad.dusk.turn("day")
		await _wait(0.5)
		_ok(_in(DivideMusic.WEST), "and the morning gives the bank its own back")
		var host: KartTown = divide.get("race")
		host.race({"autopilot": true, "auto_who": {"pace": 1.0, "cut": "never", "effort": 1.0, "drifts": true}})
		await _wait(6.0)
		_ok(_playing() == "vespa", "a race has its own song")
		MinigameLink.leave()
		await _wait(4.0)
		_ok(_in(DivideMusic.WEST) or _in(DivideMusic.EAST), "and gives the bank's back")
	# over to the road
	var g: TownGround = divide.get("ground")
	await _stand(divide, g.join("xStrand")["at"])
	var before := _playing()
	while not bool(place.get("ready_next")):
		await tree.process_frame
	_ok(_playing() == before, "the road being built next door changes nothing")
	await place.call("_run", place.call("_path_to_seam"), 20.0)
	await _wait(0.5)
	_ok(place.get("here_id") == "strand_road", "he is on the road")
	_ok(Music.current() == null if none else _in("uppbeat_road"), "with the road's songs" if not none else "with no music")
	var road: Node3D = place.get("here")
	road.call("put_pip", Vector2(60, 36))
	await _wait(1.0)
	var fought := {}
	for i in 2:
		RoadFight.open(tree, "murk_blob", "", RoadFight.here(place))
		await _wait(5.0)
		fought[_playing()] = true
		var fight := tree.root.find_children("*", "TurnFight", true, false)[0] as TurnFight
		if none:
			_ok(Music.current().track_path == FightMusic.STAND_IN, "a fight has the stand-in")
		else:
			_ok(_in(FightMusic.ROAD), "a fight on the road has its own songs")
			for state: Array in [["badly", 0.2, 1.0], ["wire", 0.2, 0.2], ["well", 1.0, 0.2]]:
				fight.set_process(false)
				for k in 200:
					fight._fight_music.follow(state[1], state[2])
					await tree.process_frame
				var m := Music.current()
				print("  %s: share %.2f, cutoff %d Hz" % [state[0], m._shares()[0], m._low_pass.cutoff_hz if m._low_pass != null else 20000])
				_ok(fight._fight_music.state == state[0], "it follows a fight going " + state[0])
		fight.fight_over.emit("ran")
		await _wait(3.0)
		_ok(Music.current() == null if none else _in("uppbeat_road"), "afterwards the road is as it was")
	_ok(none or fought.size() == 2, "two fights running have different songs: %s" % [fought.keys()])
	road.call("put_pip", (road.get("ground") as TownGround).join("xDivide")["at"])
	while not bool(place.get("ready_next")):
		await tree.process_frame
	await _wait(0.5)
	_ok(none or _in("uppbeat_road"), "The Divide standing next door leaves the road's songs on")
	await place.call("_run", place.call("_path_to_seam"), 20.0)
	await _wait(0.5)
	_ok(place.get("here_id") == "divide" and (Music.current() == null if none else _in(DivideMusic.EAST)), "back in The Divide, on the Duchess's bank")
	_done()
