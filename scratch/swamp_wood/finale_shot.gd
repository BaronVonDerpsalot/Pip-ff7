extends "res://scratch/swamp_wood/camp_shot.gd"
## The old one's scenes, played as the player gets them, with pictures on the way and the state checked after.
##   xvfb-run -a godot --path . res://scratch/swamp_wood/finale_shot.tscn -- --pics=<dir> --only=meet|rounds|end|fight|fight_end|skip_meet|skip_end     (headless: no pictures)

const AWAY := Vector2(421, 616.5)


## To the end of it, a picture every `every` frames. Returns the lines there were.
func _watch(every: int) -> int:
	var lines := 0
	for i in 200:
		await _frames(every)
		if not wood._busy:
			break
		await _snap()
		if DialogueBox.is_open(get_tree()) and DialogueBox.on_show.has("box"):
			lines += 1
			var was: Dictionary = DialogueBox.on_show
			await _press("talk")
			if DialogueBox.on_show == was:
				await _press("talk")
	return lines


func _after() -> void:
	_ok(not wood._busy and not wild.held and wild.cam.current and wood._resting() == null and wood.scene_dark < 0.0, "it hands everything back")
	_ok(wild.firefly.watches == Vector3.INF and not wild.firefly.stay and wood.finale._ring.is_empty(), "nothing of it is left")


func _big_one() -> void:
	wood.old_one.down = 0.0
	wood.old_one.at = wood._pip() - wood._ahead() * 3.0
	if wood._last_round():   # which is a fight, and this is how winning it ends
		wood._hurt_old()
		return
	wood._old_goes("open")
	wood.hit(1.5)


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_at = a.trim_prefix("--only=")
	wild.position = Vector3(300, 0, -200)
	var end := _at.ends_with("end")
	if not _at.ends_with("meet"):
		GameState.set_flag("wood_old")
	if end:
		wood.old_hurt = 2
	await _stand(AWAY, Vector2(0, -1))
	if _at.ends_with("meet"):
		_ok(wood._busy, "walking in starts it")
	match _at:
		"meet":
			_ok(await _watch(40) > 4, "they talk")
			_ok(absf(wood.old_one.position.y - wood.ground_at(wood.old_one.at).y) < 0.1, "he stands on the ground")
			await _frames(20)
			_ok(not wood._busy, "and only once")
			await _snap()
		"rounds":
			wild.place_pip(wood.ground_at(Vector2(420, 606)), 0.0)
			await _frames(20)
			await _snap()
			for i in 2:
				_big_one()
				for k in 7:
					await _frames(32)
					await _snap()
				_ok(not wood._busy and not wild.held and wild.cam.current and wood.scene_dark < 0.0, "and it is his again")
			_ok(wood.old_hurt == 2 and wood._dark_now() and not wood._roamers[0]["c"].visible, "two down, and only his lamp is lit")
			wood.old_one.down = 0.0
			await _frames(30)
			wild.place_pip(wood.ground_at(Vector2(420, 606)), PI)
			await _frames(30)
			await _snap()
		"chase":   # for real, on the button: a hold, let go as he grabs
			wild.place_pip(wood.ground_at(Vector2(420, 608)), PI)
			await _frames(60)
			await _snap()
			wild.pip.look.rotation.y = 0.0
			Input.action_press("fart")
			for way: String in ["backs", "comes", "open"]:
				for i in 900:
					if wood.old_way == way:
						break
					await _frames(1)
				await _frames(25 if way != "backs" else 5)
				await _snap()
			Input.action_release("fart")
			await _frames(60)
			_ok(wood.old_hurt == 1, "a real hold let go on the word counts")
			await _frames(240)
			wood.old_hurt = 2
			wood._old_goes("hides")
			wood.old_one.down = 0.0
			wild.place_pip(wood.ground_at(Vector2(420, 610)), PI)
			await _frames(50)
			await _snap()
			wood._busy = true
			await _frames(5)
			wood._busy = false
		"fight", "fight_end":   # a round won by letting him touch Pip, fought for real
			Combat.autopilot = true
			wood.old_one.at = wood._pip() - wood._ahead() * 1.5
			wood._touched(wood.old_one)
			while not get_tree().paused:
				await get_tree().process_frame
			while get_tree().paused:
				await get_tree().process_frame
			if end:
				_ok(await _watch(40) > 4, "the third win plays the end")
			else:
				for k in 8:
					await _frames(32)
					await _snap()
				_ok(wood.old_hurt == 1, "a win counts as a round")
		"end":
			_big_one()
			_ok(await _watch(40) > 4, "they talk")
		"skip_meet", "skip_end":
			if end:
				_big_one()
			await _frames(200)
			await _press("cancel")
			await _frames(120)
	if end:
		_ok(GameState.get_flag("wood_free") == true and not GameState.flags.has("wood_old_hurt"), "they are all free")
		_ok(GameState.has_item("jar_lamp") and PipWear.on("back") == "jar_lamp" and not wood._prize.visible, "the jar is on his back")
		_ok(wood.old_one.scale.x < 0.5 and wood._roamers[0]["c"].freed and wood._roamers[0]["c"].visible, "he is small, and the ones in the trees are free too")
		for i in 3:
			await _frames(50)
			await _snap()
		await _frames(60)
		_ok(wood._dark < 0.01, "and it is day")
		await _snap()
		print("PITCH ", rad_to_deg(wild._pitch), " cam ", wild.cam.global_rotation_degrees, " ", wild.cam.global_position - wild.pip.global_position, " at ", wild.pip.global_position)
		# off he goes with it, and a look at his arm on the stick from in front
		var cam := Camera3D.new()
		cam.fov = 30.0
		add_child(cam)
		for run: bool in [false, true]:
			wild._run = run
			Input.action_press("move_up")
			for k in 3:
				await _frames(13)
				var me: Vector3 = wild.pip.look.global_position
				var ahead: Vector3 = wild.pip.look.global_transform.basis.z.normalized()
				cam.global_position = me + ahead * 4.0 + ahead.cross(Vector3.UP) * (-2.5 if k != 1 else 2.5) + Vector3.UP * 1.4
				cam.look_at(me + Vector3.UP * 0.7)
				cam.make_current()
				await _snap()
				wild.cam.make_current()
			Input.action_release("move_up")
			await _frames(5)
		cam.queue_free()
		await _snap()
	await _after()
	get_tree().quit()
