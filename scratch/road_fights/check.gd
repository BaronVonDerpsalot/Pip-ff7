extends Node3D
## Road foes in the grey Strand, which has all a road's script has and no foes of its own (docs/recipes/road-fights.md).
##   godot --headless --fixed-fps 60 --path . res://scratch/road_fights/check.tscn          PASS or FAIL
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
##     res://scratch/road_fights/check.tscn -- --pics=/tmp/road      pictures

var town: Node3D
var road: RoadFoes
var spots: Array = []
var bad := 0
var shots := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			shots = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(shots)
	_run.call_deferred()


func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func put(at: Vector2) -> void:
	town.call("put_pip", at)
	town.call("_follow", 1.0, true)


func snap(named: String) -> void:
	if shots == "":
		return
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540)
	img.save_png(shots.path_join(named + ".png"))


func _run() -> void:
	SaveGame.folder = "user://saves_road_check/"
	SaveGame.new_game()
	town = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	var from := Vector2(60, 72)   # along Lace Backs, which is open all the way
	var way := (Vector2(155, 79) - from).normalized()
	for i in 3:
		spots.append({"at": from + way * (22.0 + 30.0 * i), "radius": 14.0})
	road = RoadFoes.new(town, spots)
	town.add_child(road)
	await steps(30)
	ok(road.foes.size() == 3, "three foes on the road")
	ok(GameState.get_flag(Combat.FIREFLY_FLAG) == true and not GameState.flags.has("battle_hp"), "stepping on: Firefly with him, full health")
	var lone: Dictionary = road.foes[0]
	var sleeper: Dictionary = road.foes[1]
	put((spots[1]["at"] as Vector2) - way * 11.0)
	await steps(10)
	await snap("1_on_the_road")
	ok(sleeper["state"] == RoadFoes.State.IDLE, "the dozing group sleeps on with him standing 11 m off")
	# creeping by
	var side := way.orthogonal()
	put((sleeper["at"] as Vector2) + side * 4.5 - way * 8.0)
	town.set("_run", false)
	for i in 280:
		town.call("step", way, 1.0 / 60.0)
		await get_tree().physics_frame
	ok(sleeper["state"] == RoadFoes.State.IDLE, "walking past 4.5 m from the sleepers leaves them asleep")
	put((sleeper["at"] as Vector2) + side * 4.5 - way * 8.0)
	town.set("_run", true)
	for i in 70:
		town.call("step", way, 1.0 / 60.0)
		await get_tree().physics_frame
	ok(sleeper["state"] != RoadFoes.State.IDLE, "running past wakes them")
	await snap("2_woken")
	put(sleeper["home"] + way * 40.0)
	await steps(60)
	ok(sleeper["state"] == RoadFoes.State.IDLE and (sleeper["at"] as Vector2).distance_to(sleeper["home"]) <= 14.0, "far off, they give up and stay in their clearing")
	# first strikes
	sleeper["state"] = RoadFoes.State.IDLE
	ok(road.first_strike(sleeper, sleeper["at"]) == "", "no fart, nothing special")
	Input.action_press("fart")
	await steps(2)
	Input.action_release("fart")
	await snap("3_fart")
	ok(road.first_strike(sleeper, sleeper["at"]) == "pip", "a fart as they touch gives Pip the first turn")
	await steps(90)
	var walker: TownWalker = town.get("pip")
	walker.look.rotation.y = atan2(-way.x, -way.y)
	sleeper["state"] = RoadFoes.State.CHASE
	sleeper["at"] = Vector2(walker.position.x, walker.position.z) + way
	ok(road.first_strike(sleeper, Vector2(walker.position.x, walker.position.z)) == "foes", "caught from behind gives it to them")
	road.after_fight(sleeper, "ran")
	# the lone one comes to him, and the fight opens on top
	Combat.autopilot = true
	Engine.time_scale = 4.0
	var before: Node = get_tree().current_scene
	put((lone["home"] as Vector2) - way * 9.0)
	var t := 0
	while get_node_or_null("/root/RoadFight") == null and get_tree().root.find_children("*", "RoadFight", false, false).is_empty() and t < 900:
		await steps(1)
		t += 1
	var spot := (town.get("pip") as Node3D).position
	ok(t < 900, "the lone blob notices him and reaches him")
	while not get_tree().paused:
		await get_tree().process_frame
	ok(not get_tree().root.disable_3d, "the town is stopped, and the fight stands in it")
	if shots != "":
		Engine.time_scale = 1.0
		await get_tree().create_timer(3.0).timeout
		await snap("4_fight")
		Engine.time_scale = 4.0
	while get_tree().paused:
		await get_tree().process_frame
	while ScreenChanger.busy:
		await get_tree().process_frame
	await steps(5)
	ok(get_tree().current_scene == before and not get_tree().root.disable_3d, "it closes back to the town without loading")
	ok((town.get("pip") as Node3D).position.distance_to(spot) < 0.2, "Pip is on the same step")
	var hp := int(GameState.get_flag("battle_hp", -1))
	ok(lone["state"] == RoadFoes.State.GONE and hp > 0 and Combat.exp_total() > 0, "won: the blob is gone, %d of %d health carried, %d EXP" % [hp, Combat.max_hp(), Combat.exp_total()])
	await snap("5_after")
	ok(not SaveGame.autosave_enabled, "no autosaves on the road")
	town.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	ok(SaveGame.autosave_enabled, "autosaves are back once he is off it")
	Engine.time_scale = 1.0
	await _journeys()
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(1 if bad > 0 else 0)


## The three fights one after another with the damage carried, by the autopilot, which never runs or uses a treat well.
func _journeys() -> void:
	var tries := 0 if shots != "" else 10
	var won := [0, 0, 0]
	var left := []
	Engine.time_scale = 12.0
	for n in tries:
		SaveGame.new_game()
		GameState.set_flag(Combat.FIREFLY_FLAG, true)
		GameState.set_flag("battle_level", 3)   # about where Pip is when he gets to the road (Levels)
		for i in 3:
			var result: String = await RoadFight.open(get_tree(), RoadFoes.GROUPS[i]["group"], "")
			if result != "won":
				break
			won[i] += 1
		if won[2] > left.size():
			left.append(int(GameState.get_flag("battle_hp", 0)))
	if tries > 0:
		print("  of %d crossings, won the 1st %d, 2nd %d, 3rd %d; health left after all three %s" % [tries, won[0], won[1], won[2], str(left)])
	Engine.time_scale = 1.0
