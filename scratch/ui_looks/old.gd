extends Node
## Pictures of the windows that were left in the old look (THE-404): extras, the level picker and its win card, the album,
## the rope and race cards, the murk fight's tune, a name plate, the foe glove. Run as capture.tscn is, with old.tscn.

var dir := "/tmp/ui_old"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(dir)
	_run.call_deferred()


func _snap(named: String) -> void:
	await get_tree().create_timer(1.0).timeout
	RenderingServer.render_loop_enabled = true   # off while waiting: needs --fixed-fps
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(named + ".png"))
	print("SNAP ", named)
	RenderingServer.render_loop_enabled = false


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	SaveGame.folder = ReviewList.SANDBOX
	SaveGame.clear_all()
	SaveGame.new_game()
	GameState.set_flag(FireflyFollower.FLAG, true)
	var tree := get_tree()

	var extras := (load("res://scenes/extras.tscn") as PackedScene).instantiate() as ExtrasMenu
	add_child(extras)
	await _snap("extras")
	extras.free()

	var game := (load("res://scenes/minigames/pip_platformer.tscn") as PackedScene).instantiate()
	game.set("show_picker", false)
	add_child(game)
	await tree.process_frame
	game.call("_open_picker")
	await _snap("picker")
	game.get("_picker").visible = false
	game.get("_hud").visible = true
	game.set("state", 3)   # State.WON
	game.call("_refresh_card")
	await _snap("platform_card")
	game.free()

	var album := AlbumPanel.open(tree)
	await _snap("album")
	album.free()
	tree.paused = false

	var layer := CanvasLayer.new()
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color("7fa06a")
	back.size = Vector2(1920, 1080)
	layer.add_child(back)
	var rope := RopePanel.new()
	rope.position = Vector2(40, 96)
	layer.add_child(rope)
	rope.tell(3, 5, 0.5, "stop")
	var race := LanternBits.card()
	race.position = Vector2(900, 96)
	var words := UIStyle.label("2nd of 4     1:23\nNext: The old mill", 30, "gold")
	race.add_child(words)
	layer.add_child(race)
	var ask := BattleWindow.make(Vector2(500, 500), Vector2(900, 230))
	layer.add_child(ask)
	await _snap("cards")
	layer.free()

	var box := DialogueBox.open(tree, "tad_drive_offer") if not DialogueBox.load_conversation("tad_drive_offer").is_empty() else null
	if box == null:
		var lines := FileAccess.get_file_as_string(DialogueBox.LINES_FILE).split("\n")
		for l in lines:
			if l.begins_with("=="):
				box = DialogueBox.open(tree, l.trim_prefix("==").strip_edges())
				if box != null and box.speaker_at(0) != "":
					break
	await get_tree().create_timer(3.0).timeout
	await _snap("talk")
	tree.quit()
