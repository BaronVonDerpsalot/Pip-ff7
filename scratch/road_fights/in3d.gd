extends Node
## A fight standing on the real Strand road (BattleStage): checks and pictures of its moments. `--only=1` picks the clearing;
## `--end=ran` or `--end=lost` leaves the fight that way instead of winning it.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/in3d.tscn -- --only=1 --pics=/tmp/in3d

var dir := ""
var bad := 0
var held: TurnFight = null   ## nobody in this one takes a turn by himself


func _process(_delta: float) -> void:
	if held != null and is_instance_valid(held):
		held._queue.clear()
		held.ff_atb = 0.0
		for f in held.foes:
			f.atb = 0.0



func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func snap(named: String) -> void:
	if dir == "":
		return
	# Drawing is off between pictures (it is most of the time a run takes here); it needs --fixed-fps.
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(dir.path_join(named + ".png"))


## Several pictures of one move, `gap` seconds apart.
func strip(named: String, count: int, gap: float) -> void:
	for i in count:
		await snap("%s_%d" % [named, i])
		await wait(gap)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var pics := ""
	var only := 1
	var how := "won"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
		elif a.begins_with("--only="):
			only = int(a.trim_prefix("--only="))
		elif a.begins_with("--end="):
			how = a.trim_prefix("--end=")
	process_mode = Node.PROCESS_MODE_ALWAYS
	dir = pics
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	var item: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json"))
	var j: Dictionary = item["jump"]
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	load("res://scripts/towns/tidesend.gd").set("start_district", j["district"])
	SaveGame.place_at(j["scene"], Vector3(j["at"][0], 0.0, j["at"][1]), j["heading"])
	tree.change_scene_to_file(j["scene"])
	RenderingServer.render_loop_enabled = false
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	var town: Node3D = road.town
	var f: Dictionary = road.foes[only]
	var town_cam := town.get("cam") as Camera3D
	town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	town.call("_follow", 1.0, true)
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	road._touched(f, f["at"])
	var fight: TurnFight = null
	while fight == null or ScreenChanger.busy or fight._busy:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	ok(fight._stage != null and fight._stage.cam.current and not tree.root.disable_3d, "the fight stands on the road, seen by its own camera")
	ok(not (town.get("pip") as Node3D).visible and not (f["body"] as Node3D).visible, "the town's own Pip and foes are out of the way")
	for g in fight.foes:
		var feet := fight._stage.cam.unproject_position(fight._stage.on_ground(g.at))
		ok(feet.distance_to(g.at) < 2.0, "%s stands where the fight thinks it does (%.1f px off)" % [g.name, feet.distance_to(g.at)])
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	if how != "won":
		await _leave(fight, how, road, f, town_cam)
		return
	await snap("1_choosing")
	fight._choose_command("Bonk")
	await snap("2_target")
	fight._choose()
	await wait(0.1)
	held = fight
	await wait(0.2)
	await strip("3_bonk", 6, 0.1)
	await wait(2.0)
	ok(fight._stage.push < 0.03, "the camera is back where it was after his bonk")
	ok(fight._pip_sprite.position.distance_to(TurnFight.PIP_AT) < 1.0, "and so is he")
	fight._busy = true
	fight.menu = TurnFight.Menu.NONE
	fight._show_menus()
	fight._fart_at(true, Color(0.6, 0.85, 0.3, 0.8))
	await wait(1.0)
	await snap("4_fart")
	await wait(1.0)
	var foe: BattleFoe = fight._alive()[0]
	var blow: Dictionary = {}
	for m: Dictionary in foe.data["moves"]:
		if String(m.get("kind", "lunge")) == "lunge" and BattleData.range_of(m["dmg"]).y > 0 and blow.is_empty():
			blow = m.duplicate()
	for lands: bool in [true, false]:
		blow["hit"] = 1.0 if lands else 0.0
		fight.light = 0   # so it goes for Pip
		fight._queue.clear()
		fight._busy = true
		fight.menu = TurnFight.Menu.NONE
		fight._show_menus()
		var hp := fight.pip_hp
		fight._foe_move(foe, blow)
		while foe.sprite.position.distance_to(foe.at) < 50.0:
			await get_tree().process_frame
		await strip("5_hit" if lands else "5_miss", 9, 0.06)
		await wait(2.0)
		ok((fight.pip_hp < hp) == lands, "a blow that %s" % ("lands hurts" if lands else "misses does not"))
		ok(foe.sprite.position.distance_to(foe.at) < 1.0 and fight._pip_sprite.position.distance_to(TurnFight.PIP_AT) < 1.0
				and fight._stage.push < 0.03, "and everybody, the camera too, is back in place")
	fight.light = 5
	fight.defending = true
	await wait(0.4)
	await snap("5_braced")
	fight.defending = false
	fight._apply_to_pip("murky")
	await wait(1.0)
	await snap("6_murky")
	await wait(1.0)
	fight._end_announce()
	for g in fight._alive():
		g.hp = 1
		fight._hurt_foe(g, 5)
	await strip("7_burst", 6, 0.12)
	fight._busy = false
	held = null
	while not fight._waiting_for_a:
		await tree.process_frame
	await strip("8_victory", 4, 0.7)
	Combat.autopilot = true
	while tree.paused or ScreenChanger.busy:
		await tree.process_frame
	ok(town_cam.current and (town.get("pip") as Node3D).visible and f["state"] == RoadFoes.State.GONE, "back in the town: its camera, its Pip, and the foes gone")
	await snap("9_back")
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await stop(bad)


func _leave(fight: TurnFight, how: String, road: RoadFoes, f: Dictionary, town_cam: Camera3D) -> void:
	var tree := get_tree()
	var town := road.town
	var town_scene := tree.current_scene
	if how == "ran":
		fight._busy = true
		fight.menu = TurnFight.Menu.NONE
		fight._show_menus()
		_running(fight)
		while not fight.ran:
			await tree.process_frame
	else:
		fight.pip_hp = 1
		fight._hurt_pip(99)
	await wait(0.35 if how == "ran" else 0.6)
	await snap(how)
	if how == "lost":
		Combat.autopilot = true   # presses A on the game over card
		fight._finish()           # Firefly could still bring him round, so say it's over
	if how == "ran":
		while tree.paused or ScreenChanger.busy:
			await tree.process_frame
		ok(town_cam.current and (town.get("pip") as Node3D).visible and (f["body"] as Node3D).visible, "he ran: back in the town, and the foes are still there")
	else:
		while is_instance_valid(town_scene) or tree.current_scene == null or ScreenChanger.busy:
			await tree.process_frame
		ok(not tree.paused and not tree.root.disable_3d and Combat.place.is_empty(), "he lost: the game goes on from the last save")
	await wait(0.5)
	await snap(how + "_after")
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await stop(bad)


func _running(fight: TurnFight) -> void:
	while not fight.ran:
		await fight._pip_run()
	fight._finish()


## The next district goes up again once the fight is over, and Godot crashes on its way out if it is stopped in the middle of that.
static func stop(code: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var until := Time.get_ticks_msec() + 20000
	for foes in tree.root.find_children("RoadFoes", "", true, false):
		foes.process_mode = Node.PROCESS_MODE_DISABLED   # or whoever he ran from starts another fight
	while tree.current_scene != null and tree.current_scene.get("next") != null and not bool(tree.current_scene.get("ready_next")) and Time.get_ticks_msec() < until:
		await tree.process_frame
	tree.quit(code)
