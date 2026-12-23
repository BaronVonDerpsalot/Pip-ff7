extends "res://tools/quests/market_quests_probe.gd"
## Plays "Hold the other end" (THE-224) in the real 3D Wickwater: the ask, a drop from standing still and one from running, a
## chase after the rope, a clean walk to the stake, the ride back and the count. Then a save and load half way, and the skip.
##   godot --headless --fixed-fps 60 --path . res://tools/quests/rope_probe.tscn -- --rope
## Under a display `--shot=<dir>` saves a picture of each stage; `--walk-only` leaves out everything but the clean walk.

const WAY: Array[Vector2] = [Vector2(5.0, -13.5), Vector2(2.7, -21.0), Vector2(2.4, -26.0), Vector2(-2.6, -29.5), Vector2(-2.5, -33.5),
	Vector2(2.6, -36.5), Vector2(2.5, -45.9)]


func _run_flags(args: PackedStringArray) -> void:
	if args.has("--rope"):
		_rope_probe.call_deferred(args.has("--walk-only"))
	else:
		super(args)


func _rope_probe(short: bool) -> void:
	print("PROBE Hold the other end")
	_where = _story_squares()
	_react.greets = false
	_fresh("wk_murk")
	_talk_is("rope_seller", "lm_rope_murk", "", "no measuring while the murk is here")
	_fresh("wk_arrive")
	_talk_is("rope_seller", "lm_rope_measure_ask", "rope_asked", "first talk")
	await _beat(["rope_seller", "lm_rope_measure_ask", "rope_asked"])
	_check(QuestLog.is_active("hold_the_other_end"), "rope: the ask starts the quest")
	await _frames(3)
	_check(rope.state == RopeWalk.State.HELD and GameState.get_flag("rope_in_hand"), "rope: it is in his paw straight after the talk")
	_marked("hold_the_other_end", "rope_stake")
	for p: Node3D in get_tree().get_nodes_in_group(&"rope_puddles"):
		var sunk := -INF
		for i in 16:
			var by := Vector2.from_angle(TAU * i / 16.0) * float(p.get_meta(&"r"))
			sunk = maxf(sunk, _ground_y(p.global_position.x + by.x, p.global_position.z + by.y) - p.global_position.y)
		print("ROPE puddle at %s, the ground's highest under it %.3f above" % [p.global_position, sunk])
		_check(sunk < -0.1, "rope: the puddle lies on top of the paving")
	print("ROPE a Pip is %.3f m, so the rope is %.1f m" % [rope.pip_length, rope.pip_length * 41])
	_check(absf(rope.pip_length - 1.04) < 0.12, "rope: a Pip comes out about as long as Pip (1.04 m)")
	_auto = true
	if not short:
		# standing still a few metres on: it sags, goes, and he runs after it
		await _walk_rope(WAY.slice(0, 1), false)
		_check(rope.state == RopeWalk.State.HELD and rope.dip < 0.1, "rope: walking keeps it off the ground (sag %.2f)" % rope.dip)
		var t := await _wait_for(func() -> bool: return rope.state == RopeWalk.State.LOOSE, 8.0)
		_check(t > 1.5 and t < 4.0, "rope: standing still loses it in %.1f s" % t)
		_check(not GameState.get_flag("rope_in_hand"), "rope: the map points back at the stall")
		_marked("hold_the_other_end", "rope_seller")
		await _snap("dropped", 25)
		t = await _run_after()
		_check(t < 4.0, "rope: he catches it at a run in %.1f s" % t)
		# run the whole way with it
		_run = true
		t = await _wait_for(func() -> bool:
			_auto_dir = _steer(_at(), (WAY[2] - _at()).normalized()) if _at().distance_to(WAY[2]) > 1.0 else Vector2.ZERO
			return rope.state == RopeWalk.State.LOOSE, 8.0)
		_check(t < 2.5, "rope: running loses it in %.1f s" % t)
		_auto_dir = Vector2.ZERO
		# left alone it gets home, and he takes it up again there
		t = await _wait_for(func() -> bool: return rope._length <= 0.0, 30.0)
		_check(rope.state == RopeWalk.State.LOOSE and t < 14.0, "rope: left alone it is home in %.1f s" % t)
		_reload()
		await _frames(5)
		_check(QuestLog.is_active("hold_the_other_end") and rope.state == RopeWalk.State.LOOSE, "rope: half way through survives save and load")
		await _beat(["rope_seller", "lm_rope_measure_waiting", ""])
		await _frames(3)
		_check(rope.state == RopeWalk.State.HELD, "rope: he has it again at the stall")
		# through a puddle
		await _walk_rope(WAY.slice(0, 2), false)
		var before := rope.dip
		await _walk_rope([Vector2(-1.4, -23.5)] as Array[Vector2], false)
		_check(rope.why == "puddle" and rope.dip > before + 0.2, "rope: a puddle drags it down (%.2f to %.2f)" % [before, rope.dip])
		await _walk_rope(WAY.slice(2, 3), false)
		var from := rope.dip
		let_fart()
		await _frames(2)
		_check(rope.dip > from, "rope: a fart goes down it")
		await _wait_for(func() -> bool: return rope.speaking(), 3.0)
		_check(rope.speaking(), "rope: and the seller feels it")
		await _snap("fart", 1)
		await _wait_for(func() -> bool: return _fart_t <= 0.0, 3.0)
		if rope.state != RopeWalk.State.HELD:
			await _run_after()
		rope._send_home()
		await _beat(["rope_seller", "lm_rope_measure_waiting", ""])
		await _frames(3)
	# the clean walk
	_run = false
	var top := 0.0
	var secs := 0.0
	for i in WAY.size():
		secs += await _walk_rope(WAY.slice(i, i + 1), false, func() -> void: top = maxf(top, rope.dip))
		print("ROPE at %s: %d Pips, %.1f m, sag %.2f, %d corners, %s" % [_at(), rope._count, rope._length, rope.dip, rope._bends.size(), RopeWalk.State.keys()[rope.state]])
		if i in [0, 2, 3, 5]:
			top = maxf(top, rope.dip)
			await _snap("walk_%d" % i, 0)
		if rope.state != RopeWalk.State.HELD:
			break
	_check(rope.state == RopeWalk.State.TAUT and GameState.get_flag("rope_measured"), "rope: a walk round the puddles gets there (%.1f s, most sag %.2f)" % [secs, top])
	_check(top < 0.7, "rope: with room to spare")
	_auto_dir = Vector2.ZERO
	await _snap("tight", 20)
	await _wait_for(func() -> bool: return rope.state == RopeWalk.State.REEL, 4.0)
	var farthest := 0.0
	var was := _at()
	var ride := 0.0
	var blocked := 0
	while rope.state == RopeWalk.State.REEL and ride < 12.0:
		await get_tree().physics_frame
		ride += 1.0 / 60.0
		farthest = maxf(farthest, _at().distance_to(was))
		was = _at()
		var in_way := _fixed_in_way(was)
		if in_way != "":
			blocked += 1
			if blocked % 5 == 1:
				print("ROPE wound in at %s: %s" % [was, in_way])
		if absf(ride - 1.8) < 0.01:
			await _snap("reel", 0)
	_check(ride > 2.0 and ride < 6.0 and farthest < 0.5, "rope: wound in along the ground in %.1f s, never a jump (%.2f m a step)" % [ride, farthest])
	_check(blocked < 6, "rope: past everything, not through it (%d steps in something)" % blocked)
	_check(_story.busy and _story.talking_to == "rope_seller", "rope: the seller has the count at once")
	await _snap("count", 40)
	var pebbles := GameState.pebbles
	while _story.busy:
		await _story_click()
	_check(QuestLog.is_done("hold_the_other_end") and GameState.item_count("one_pip_of_rope") == 1 and GameState.pebbles == pebbles + 10, "rope: done, with one Pip of rope and ten pebbles")
	await _frames(3)
	_check(rope.state == RopeWalk.State.OFF and _free(_at()), "rope: put away, and Pip stands clear")
	_auto = false
	await _beat(["rope_seller", "lm_rope_again", ""])
	_check(GameState.item_count("one_pip_of_rope") == 1, "rope: one, once")
	await _beat(["rope_stake", "lm_rope_stake", ""])
	if not short:
		_fresh("wk_arrive")
		GameState.set_flag("rope_asked")
		await _frames(3)
		rope.skip()
		await _frames(3)
		_check(rope.state == RopeWalk.State.OFF, "rope: skipped, it is put away")
		_marked("hold_the_other_end", "rope_seller")
		await _beat(["rope_seller", "lm_rope_measure_done", "rope_told"])
		_check(QuestLog.is_done("hold_the_other_end"), "rope: the skip still finishes the quest")
	_finish()


func _at() -> Vector2:
	return Vector2(_pip.position.x, _pip.position.z)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Seconds until `done` says so, `most` at the longest.
func _wait_for(done: Callable, most: float) -> float:
	var t := 0.0
	while t < most and not done.call():
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


## Walks through the points as a player would. Stops where he is if the rope leaves his hands or comes tight.
func _walk_rope(points: Array[Vector2], running: bool, each := Callable()) -> float:
	_run = running
	var t := 0.0
	for p in points:
		while _at().distance_to(p) > 0.5 and t < 40.0 and rope.state == RopeWalk.State.HELD:
			_auto_dir = _steer(_at(), (p - _at()).normalized())
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if each.is_valid():
				each.call()
	_auto_dir = Vector2.ZERO
	return t


func _run_after() -> float:
	_run = true
	var t := await _wait_for(func() -> bool:
		_auto_dir = _steer(_at(), (rope._end - _at()).normalized())
		return rope.state == RopeWalk.State.HELD, 12.0)
	_run = false
	_auto_dir = Vector2.ZERO
	return t


## With `--shot`, a picture from the player's own camera, `after` steps from now, with everything else held still while it is taken.
func _snap(shot: String, after: int) -> void:
	await _frames(after)
	if _shot_dir == "":
		return
	DirAccess.make_dir_recursive_absolute(_shot_dir)
	var dir := _auto_dir
	rope.process_mode = Node.PROCESS_MODE_DISABLED
	_pip_anim.pause()
	set_physics_process(false)
	var from := _at() - rope._bends[0]
	_cam_yaw = atan2(from.x, from.y) + 0.5   # from ahead of him, looking back down the rope
	_cam.position = Vector3.ZERO
	_cam_focus = _pip.position + Vector3(0, 1.0, 0)
	get_viewport().disable_3d = false
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_dir.path_join("rope_%s.png" % shot))
	print("SHOT ", shot)
	get_viewport().disable_3d = true
	set_physics_process(true)
	rope.process_mode = Node.PROCESS_MODE_INHERIT
	_pip_anim.play()
	_auto_dir = dir
