extends Node
## A fight standing on the real Strand road (BattleStage): checks and pictures of its moments. `--only=1` picks the clearing;
## `--end=ran` or `--end=lost` leaves the fight that way instead of winning it.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/in3d.tscn -- --only=1 --pics=/tmp/in3d

var dir := ""
var bad := 0


func ok(good: bool, what: String) -> void:
	print(("PASS " if good else "FAIL ") + what)
	bad += 0 if good else 1


func snap(named: String) -> void:
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(dir.path_join(named + ".png"))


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
	await wait(0.55)
	await snap("3_bonk")
	await wait(2.0)
	fight._busy = true
	fight.menu = TurnFight.Menu.NONE
	fight._show_menus()
	fight._fart_at(true, Color(0.6, 0.85, 0.3, 0.8))
	await wait(1.0)
	await snap("4_fart")
	await wait(1.0)
	var foe: BattleFoe = fight._alive()[0]
	fight._foe_turn(foe)
	await wait(0.75)
	await snap("5_foe_turn")
	await wait(2.5)
	fight._apply_to_pip("murky")
	await wait(1.0)
	await snap("6_murky")
	await wait(1.0)
	fight._end_announce()
	for g in fight._alive():
		g.hp = 1
		fight._hurt_foe(g, 5)
	await wait(0.45)
	await snap("7_faint")
	fight._busy = false
	while not fight._waiting_for_a:
		await tree.process_frame
	await snap("8_victory")
	Combat.autopilot = true
	while tree.paused or ScreenChanger.busy:
		await tree.process_frame
	ok(town_cam.current and (town.get("pip") as Node3D).visible and f["state"] == RoadFoes.State.GONE, "back in the town: its camera, its Pip, and the foes gone")
	await snap("9_back")
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	tree.quit(bad)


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
	tree.quit(bad)


func _running(fight: TurnFight) -> void:
	while not fight.ran:
		await fight._pip_run()
	fight._finish()
