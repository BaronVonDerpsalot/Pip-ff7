extends "res://scratch/road_fights/in3d.gd"
## The swing (or with `--bonk` the one-foe blow), frame by frame, and the dance after with nothing in his hand. The command is at the top of in3d.gd; the scene is swing.tscn, `--with=<item>`.

func _run() -> void:
	var with := "wooden_sword"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
		if a.begins_with("--with="):
			with = a.trim_prefix("--with=")
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(dir)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.add_item(with)
	PipWear.put_on(with)
	GameState.set_flag(Combat.FIREFLY_FLAG, true)
	load("res://scripts/towns/tidesend.gd").set("start_district", "strand_road")
	SaveGame.place_at("res://scenes/grey/tidesend.tscn", Vector3(56, 0, 38), 1.91)
	tree.change_scene_to_file("res://scenes/grey/tidesend.tscn")
	RenderingServer.render_loop_enabled = false   # drawn only for the pictures; needs --fixed-fps
	var road: RoadFoes = null
	while road == null or road.foes.is_empty() or not road._on:
		await tree.process_frame
		var here: Variant = tree.current_scene.get("here") if tree.current_scene != null else null
		if here != null:
			road = (here as Node).get_node_or_null("RoadFoes") as RoadFoes
	var f: Dictionary = road.foes[1]
	road.town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	road.town.call("_follow", 1.0, true)
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	road._touched(f, f["at"])
	var fight: TurnFight = null
	while fight == null or ScreenChanger.busy or fight._busy or fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	ok(fight.commands.has("Swing"), "there is a swing with a %s: %s" % [with, fight.commands])
	fight.cursor = 1
	fight._show_menus()
	await snap("0_menu")
	held = fight
	var hp := fight.foes.map(func(g: BattleFoe) -> int: return g.hp)
	fight.menu = TurnFight.Menu.NONE
	fight._show_menus()
	fight._busy = true
	seed(4)
	fight._pip_go((fight._pip_bonk if "--bonk" in OS.get_cmdline_user_args() else fight._pip_swing).bind(fight.foes[0]))
	await wait(0.42)
	await strip("1_swing", 8, 0.07)
	await wait(1.6)
	ok(fight._pip_sprite.position.distance_to(TurnFight.PIP_AT) < 1.0, "he is back where he stands")
	print("hp before ", hp, " after ", fight.foes.map(func(g: BattleFoe) -> int: return g.hp))
	ok(PipWear.armed == 1, "it is in his hand during the fight")
	for g in fight._alive():
		g.hp = 1
		fight._hurt_foe(g, 5)
	fight._busy = false
	held = null
	while not fight._waiting_for_a:
		await tree.process_frame
	ok(PipWear.armed == 0, "and put away for the dance")
	await strip("2_dance", 3, 0.6)
	Combat.autopilot = true
	while tree.paused or ScreenChanger.busy:
		await tree.process_frame
	ok(PipWear.armed == 0, "and still away afterwards")
	SaveGame.clear_all()
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await stop(bad)
