extends "res://scratch/swamp_wood/teach_shot.gd"
## The camps' scenes, played as the player gets them, with pictures on the way and the state checked after.
##   xvfb-run -a godot --path . res://scratch/swamp_wood/camp_shot.tscn -- --pics=<dir> --only=first|horse|again|skip|skip_horse     (headless: no pictures)

var _at := ""
var _n := 0
var _sat := false


func _snap() -> void:
	_n += 1
	if DisplayServer.get_name() != "headless":
		await _shot("%s_%02d" % [_at, _n])


func _begin(camp: String) -> void:
	var r: Vector3 = SwampWood.ROOMS[camp]
	await _stand(Vector2(r.x + 2.0, r.y), Vector2(-1, 0))
	wood._dark = 0.99
	wood.strength = 0.2
	GameState.set_flag("battle_hp", 3)
	await _press("talk")


func _ok(good: bool, what: String) -> void:
	print("%s  %s: %s" % ["PASS" if good else "FAIL", _at, what])


## Plays to the end, a picture every `every` frames, pressing Talk when a line has been up that long. Returns its lines.
func _play(camp: String, every: int) -> int:
	await _begin(camp)
	var lines := 0
	for i in 400:
		await _frames(every)
		if not wood._busy:
			break
		await _snap()
		var camp_now := wood._resting() as WoodCamp
		if camp_now != null and not _sat and wood.to_local(wild.firefly.global_position).distance_to(camp_now._her_seat()) < 0.2:
			_sat = true
		if DialogueBox.is_open(get_tree()) and DialogueBox.on_show.has("box"):
			lines += 1
			var was: Dictionary = DialogueBox.on_show
			await _press("talk")
			if DialogueBox.on_show == was:
				await _press("talk")
	_ok(_sat, "Firefly sits on the log")
	return lines


func _after() -> void:
	_ok(not wood._busy and not wild.held and wild.pip.visible and wild.cam.current, "it hands everything back")
	_ok(wood.strength > 0.97 and not GameState.flags.has("battle_hp"), "she is bright and he is well: %.2f" % wood.strength)
	_ok(wood._resting() == null and wild.firefly.watches == Vector3.INF and not wild.firefly.stay, "nothing of it is left")


func _run() -> void:
	var only := "first"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	_at = only
	wild.position = Vector3(300, 0, -200)   # Tidesend doesn't stand it at the world's middle either
	await _stand(Vector2(530, 651), Vector2(-1, 0))
	match only:
		"first":
			_ok(await _play("camp1", 45) > 4 and GameState.get_flag("wood_camp1") == true, "the first rest talks")
			_ok(wood._camp_scene("camp1") == "" and wood._camp_scene("camp2") == "wood_camp2", "and only once")
		"horse":
			GameState.set_flag("wood_camp1")
			_ok(await _play("camp2", 45) > 4 and GameState.get_flag("wood_camp2") == true, "the last rest talks")
		"again":
			GameState.set_flag("wood_camp1")
			_ok(await _play("camp1", 40) == 0, "the next has no words")
		"skip":
			await _begin("camp1")
			await _frames(200)
			_ok(DialogueBox.is_open(get_tree()), "they are talking")
			await _press("cancel")
			await _frames(90)
			_ok(not DialogueBox.is_open(get_tree()) and GameState.get_flag("wood_camp1") == true, "Cancel ends it, and it counts")
		"skip_horse":   # in the middle of it, where the most is moving
			GameState.set_flag("wood_camp1")
			await _begin("camp2")
			for i in 200:
				await _frames(5)
				if wood.camps["camp2"]._mist != null:
					break
				if DialogueBox.is_open(get_tree()):
					await _press("talk")
			await _frames(10)
			_ok(wood.camps["camp2"]._mist != null, "the horse has begun")
			await _press("cancel")
			await _frames(120)
			_ok(is_equal_approx(wood.camps["camp2"]._fire.position.y, 0.75) and wood.camps["camp2"]._mist == null, "the fire is as it was")
	await _after()
	get_tree().quit()
