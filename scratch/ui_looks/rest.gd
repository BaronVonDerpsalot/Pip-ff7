extends Node
## Pictures of the windows the menu probe and capture.tscn don't open: the shop, Tad's garage, the minigame help, the quest
## log, the fight notes, the battle lab and a fight's lists. Run as capture.tscn is, with rest.tscn.

var dir := "/tmp/ui_rest"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(dir)
	_run.call_deferred()


func _snap(named: String) -> void:
	await get_tree().create_timer(1.2).timeout
	RenderingServer.render_loop_enabled = true   # off while waiting: needs --fixed-fps
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(named + ".png"))
	print("SNAP ", named)
	RenderingServer.render_loop_enabled = false


func _run() -> void:
	var only := OS.get_cmdline_user_args().has("--fight")
	RenderingServer.render_loop_enabled = false
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.pebbles = 42
	GameState.set_flag(FireflyFollower.FLAG, true)
	var tree := get_tree()
	if not only:
		await _menus(tree)
	var told := {}
	for s: Dictionary in BattleData.statuses():
		told[s["id"]] = true
	GameState.set_flag("battle_told", told)
	for it: Dictionary in BattleData.items():
		Combat.add_item(it["id"], 2)
	Combat.group = "road_blob_and_pups"
	var fight := (load(Combat.TURN_SCENE) as PackedScene).instantiate() as TurnFight
	add_child(fight)
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	fight.menu = TurnFight.Menu.FARTS
	fight._show_menus()
	await _snap("fight_farts")
	fight.menu = TurnFight.Menu.ITEMS
	fight._show_menus()
	await _snap("fight_items")
	fight.menu = TurnFight.Menu.TARGET
	fight._show_menus()
	await _snap("fight_target")
	tree.quit()


func _menus(tree: SceneTree) -> void:
	var shop := ShopView.new("posy")
	add_child(shop)
	await _snap("shop")
	shop.free()
	for f: String in [KartGarage.MET, KartGarage.SHOWN_ROUND, KartGarage.SEAT, KartGarage.HOLD_TOLD, KartGarage.LAMPS, KartGarage.NAMED]:
		GameState.set_flag(f)
	var garage := KartGarage.new()
	add_child(garage)
	await _snap("garage")
	garage.free()
	var help := MinigameAssist.open(tree, "Slippery rope?", "Try again", "Skip this bit", func() -> void: pass)
	await _snap("assist")
	help.free()
	tree.paused = false
	var log_ := QuestLogPanel.open(tree)
	await _snap("quests")
	log_.free()
	tree.paused = false
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(BattleNotes.new({}, []))
	await _snap("notes")
	layer.free()
	var lab: Node = load("res://scenes/combat/battle_lab.tscn").instantiate()
	add_child(lab)
	await _snap("lab")
	lab.free()
