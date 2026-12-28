extends "res://scratch/tad_day/scenes.gd"
## The way in as a player meets it: he walks down the causeway and the scenes start by themselves. Part: walkin.
func walkin() -> void:
	folk._arrived = false
	folk.heard.erase("dv_tolliver_bribe")
	every = 70
	_start_pip(); _follow(1.0, true); await _wait_frames(10)
	print("START ", pip.position)
	for to: Vector2 in [folk.ARRIVE, Vector2(folk._counter.x, folk._counter.z) + Vector2(folk._counter_way.x, folk._counter_way.z) * 2.0]:
		var i := 0
		while i < 1500 and not folk.heard.has("dv_tolliver_gate"):
			i += 1
			if folk.talking:
				print("SCENE at ", pip.position, " ", quest.next_step())
				await _roll("in_%d" % folk.heard.size(), 999)
				print("STRIP ", quest.next_step())
			var way := to - Vector2(pip.position.x, pip.position.z)
			if way.length() < 1.0: break
			pip.walk(way.normalized(), 5.0, 1.0 / 60.0)
			await get_tree().physics_frame
	print("END ", pip.position, folk.heard.keys())
	for who_: String in ["archduke", "duchess"]:   # and each cousin's side of the shouting
		folk.heard.erase("dv_row_west"); folk.heard.erase("dv_row_east")
		var n: Dictionary = folk.who(who_)
		put_pip(Vector2(n["pos"].x, n["pos"].z) + Vector2(-4, 3)); _follow(1.0, true); await _wait_frames(20)
		await _roll("row_" + who_, 999)
	for who_: String in ["tansley", "pobble"]:
		var n: Dictionary = folk.who(who_)
		put_pip(Vector2(n["pos"].x, n["pos"].z) - folk.DOWN_THE_ROAD * 1.6); _follow(1.0, true); await _wait_frames(20)
		folk.talk(n)
		await _roll("talk_" + who_, 999)
