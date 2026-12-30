extends "res://scratch/road_fights/in3d.gd"
## Toot's show on the real road, start to end (TurnFight._toot): checks, and pictures with `--pics=`. `--tap=perfect` (or good, miss, off) times it.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 60 res://scratch/road_fights/toot.tscn -- --only=1 --tap=perfect --pics=/tmp/toot


func _run() -> void:
	var only := 0
	var tap := "perfect"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			dir = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(dir)
		elif a.begins_with("--only="):
			only = int(a.trim_prefix("--only="))
		elif a.begins_with("--tap="):
			tap = a.trim_prefix("--tap=")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	var j: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/review/road_fights.json")) as Dictionary)["jump"]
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
	var f: Dictionary = road.foes[only]
	road.town.call("put_pip", (f["at"] as Vector2) + Vector2(1.0, 0.4))
	var told := {}
	for s: Dictionary in BattleData.statuses():
		if s["id"] != "tap":   # so the card that explains it comes up the first time, and only then
			told[s["id"]] = true
	GameSettings.ensure()
	var cards_before := GameSettings.fight_cards.duplicate()
	GameSettings.fight_cards.erase("tap")
	GameState.set_flag("battle_told", told)
	var tap_before := GameSettings.fart_tap
	GameSettings.fart_tap = 2 if tap == "off" else 0
	road._touched(f, f["at"])
	var fight: TurnFight = null
	while fight == null or ScreenChanger.busy or fight._busy:
		await tree.process_frame
		var found := tree.root.find_children("*", "TurnFight", true, false)
		fight = found[0] if not found.is_empty() else null
	held = fight
	while fight.menu != TurnFight.Menu.COMMANDS:
		await tree.process_frame
	for g in fight.foes:   # enough to live through two
		g.max_hp = 90
		g.hp = 90
	RenderingServer.render_loop_enabled = dir != ""   # the cloud warms up in drawn frames, as it does in the game
	for n in 12:
		await tree.process_frame
	var foe := fight._alive()[fight._alive().size() - 1]
	var i := 0
	while String(fight.farts[i]["id"]) != "toot":
		i += 1
	var worth := {"perfect": 1.4, "good": 1.0, "miss": 0.5, "off": 1.0}
	for round_no in 2:
		var hp := foe.hp
		fight._busy = true
		fight.menu = TurnFight.Menu.NONE
		fight._show_menus()
		RenderingServer.render_loop_enabled = dir != ""
		var over := [false]
		var go := func() -> void:
			await fight._pip_fart(i, foe)
			over[0] = true
		go.call()
		var n := 0
		var frame := 0
		var cards := 0
		while not over[0]:
			await tree.process_frame
			frame += 1
			if fight._waiting_for_a:
				if dir != "":
					await snap("card")
				cards += 1
				fight._waiting_for_a = false
				fight._confirmed.emit()
			var ring := fight._ring
			if is_instance_valid(ring) and not ring.closing() and tap != "off":
				ring.press(ring.steps[ring.at_step])
			if is_instance_valid(ring) and ring.grade == "" and ring._t >= {"perfect": 0.75, "good": 0.62, "miss": 0.3, "off": 9.0}[tap]:
				var press := InputEventAction.new()
				press.action = "talk"
				press.pressed = true
				Input.parse_input_event(press)
			if dir != "" and frame % 8 == 0:
				var img := get_viewport().get_texture().get_image()
				img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
				img.save_png(dir.path_join("%d_%03d.png" % [round_no, n]))
				n += 1
		ok(cards == (1 if round_no == 0 and tap != "off" else 0), "cards to read first: %d" % cards)
		var lost := hp - foe.hp
		ok(lost >= 20.0 * worth[tap] - 1 and lost <= 26.0 * worth[tap] + 1, "a %s Toot takes %d" % [tap, lost])
		await wait(1.2)
		ok(fight._pip_sprite.position.distance_to(TurnFight.PIP_AT) < 1.0 and is_zero_approx(fight._stage._lifts[fight._pip_sprite]) and fight._pip_gait == "idle"
				and fight._stage.push < 0.03 and fight._pip_live.turn_speed < 20.0, "and he is back in his place, on the ground")
		ok(foe.sprite.self_modulate != Color.WHITE and foe.sick > 0.1, "the foe is greener: %s" % foe.sprite.self_modulate)
		fight._busy = false
		held._queue.clear()
	RenderingServer.render_loop_enabled = dir != ""
	fight._busy = true
	fight._sicken(foe, 200)
	for n in 14:
		for k in 6:
			await tree.process_frame
		if dir != "":
			var img := get_viewport().get_texture().get_image()
			img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir.path_join("2_%03d.png" % n))
	for n in 200:   # hit stop runs on the real clock, so give it time
		if foe.sprite.visible:
			await tree.create_timer(0.02, true, false, true).timeout
	ok(not foe.sprite.visible, "beaten by it, it goes off")
	# Closing the game in the middle of a road fight aborts as it exits, farts or no farts, so win it first.
	Combat.autopilot = true
	for g in fight._alive():
		fight._sicken(g, 200)
	fight._busy = false
	held = null
	while tree.paused or ScreenChanger.busy or is_instance_valid(fight):
		await tree.process_frame
	SaveGame.clear_all()
	GameSettings.fart_tap = tap_before
	GameSettings.fight_cards = cards_before
	GameSettings.save()
	RenderingServer.render_loop_enabled = true
	await tree.process_frame
	print("PASS all" if bad == 0 else "FAIL %d" % bad)
	await stop(bad)
