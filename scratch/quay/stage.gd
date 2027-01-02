extends "res://scripts/towns/quay.gd"
## Small pictures of the Quay, a few at a time (scratch).  tools: scratch/quay/stage.tscn -- --pics=<dir> --only=a,b
## Drawn only for the pictures: needs --fixed-fps.
var _dir := ""
func _snapshot(n: String, frames := 4) -> void:
	RenderingServer.render_loop_enabled = true
	for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_dir + "/" + n + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false
func _look(at: Vector3, to: Vector3, fov := 50.0) -> void:
	bell.film = [Transform3D(Basis.IDENTITY, at).looking_at(to, Vector3.UP), fov]
	_follow(0.016)
	cam.transform = bell.film[0]
func _frames(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	get_viewport().disable_3d = true   # the loading needs drawing going on, if only of nothing
	super()
	while not built: await get_tree().process_frame
	get_viewport().disable_3d = false
	RenderingServer.render_loop_enabled = false
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="): _dir = a.trim_prefix("--pics=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	_auto = true
	folk.heard["qy_arrive"] = 1
	for n in only.split(","):
		await call("p_" + n)
		print("done ", n)
	get_tree().quit()
func p_place() -> void:
	for s: Array in [["a1", Vector2(60, 178), Vector2(1, .3)], ["a2", Vector2(140, 112), Vector2(1, -.3)], ["a3", Vector2(190, 166), Vector2(-.7, -.8)], ["a4", Vector2(215, 181), Vector2(1, -.05)], ["a5", Vector2(244, 166), Vector2(-.3, -1)], ["a6", Vector2(272, 110), Vector2(.1, 1)]]:
		put_pip(s[1]); _yaw = atan2(-s[2].x, -s[2].y); pip.look.rotation.y = _yaw + PI
		pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0); _follow(1.0, true)
		await _frames(3); await _snapshot(s[0])
func p_over() -> void:
	_look(Vector3(290, 60, 250), Vector3(190, 0, 120), 55); await _snapshot("o1")
	_look(Vector3(120, 30, 190), Vector3(170, 8, 110), 55); await _snapshot("o2")
func p_ride() -> void:
	set_tide("high", true)
	pip.put(bell.at + Vector3(2, 20.1, 3.3)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	bell.ride(); _auto = false
	await _frames(200)
	_auto = true
	var at := pip.position; cam.transform = Transform3D(Basis.IDENTITY, at + Vector3(3, 1.5, -3)).looking_at(at + Vector3.UP * 1.0); cam.fov = 46
	await RenderingServer.frame_post_draw if false else get_tree().process_frame
	_look(pip.position + Vector3(2.5, 1.5, -2.5), pip.position + Vector3.UP * 1.2); await _snapshot("r1", 1)
	while bell.riding: await get_tree().process_frame
func p_climb() -> void:
	_auto = false
	put_pip(Vector2(TOWER.x + .5, TOWER.y + 5.2)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	for i in 110: step(Vector2(0.1, -1), 1.0 / 60.0); await get_tree().process_frame
	await _snapshot("c1", 2)
	climb.on = 1; climb._u = .4; climb._v = 2.4
	for i in 70: step(Vector2(-.3, 0), 1.0 / 60.0); await get_tree().process_frame
	await _snapshot("c2", 2); climb.let_go()
func p_bell() -> void:
	set_tide("high", true)
	pip.put(bell.at + Vector3(-1.9, 20.1, 1.2)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_yaw = -2.0; _follow(1.0, true); _auto = false; await _frames(5); await _snapshot("b1", 2)
	bell.headbutt(true)
	await _frames(24); await _snapshot("b2", 2); await _frames(75); await _snapshot("b3", 2); await _frames(110); await _snapshot("b4", 2); await _frames(140); await _snapshot("b5", 2)
	while bell.busy: await get_tree().process_frame
func p_sit() -> void:
	pip.put(bell.at + Vector3(3.2, 20.1, .8)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_auto = false; _sit()
	await _frames(120); await _snapshot("s1", 2)
	await _press(func() -> bool: return not get_tree().root.find_children("*", "DialogueBox", true, false).any(func(b: Node) -> bool: return not b.is_queued_for_deletion()), 60)
	for i in 5: await _frames(200); await _snapshot("s%d" % (i + 2), 2)
	while at_leisure: await get_tree().process_frame
func p_night() -> void:
	quest.rung = 3; quest.freed = [0, 1, 2, 3]; quest.done = true; quest._show()
	set_tide("low", true); hour = "night"; TownDusk.of(self).turn("night"); glow.night = 1.0
	put_pip(Vector2(232, 152)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0); _yaw = .2; _auto = false
	for i in 120: step(Vector2(-.2, -1).normalized(), 1.0 / 60.0); await get_tree().process_frame
	await _snapshot("n1", 6)
	_look(Vector3(262, 14, 172), Vector3(226, 0, 128), 50); await _snapshot("n2", 6)
	_look(Vector3(230, 6, 188.3), Vector3(196, 3.6, 168), 54); await _snapshot("n3", 6)
	_houses._hang_rooms(); await _frames(30); await _snapshot("n4", 6)
	straighten(0.0); await _frames(30); await _snapshot("n5", 6)
	bell.film = []
func _closeup(who: Node3D, n: String, back := 4.0) -> void:
	var f := Vector3(sin(who.rotation.y + .4), 0, cos(who.rotation.y + .4))
	_look(who.position + f * back + Vector3.UP * 1.5, who.position + Vector3.UP * 0.7, 45); await _snapshot(n, 6)
func p_folk() -> void:
	set_tide("low", true); quest.rung = 5; quest._show()
	for id in ["peel", "plumb", "keel", "hesper"]:
		await _closeup(folk.who(id)["body"], "f_" + id)
	_look(Vector3(152.5, 9.2, 104.5), Vector3(144.5, 7.2, 100), 50)
	var y := ground.stand(Vector2(145, 100)); _look(Vector3(152, y + 2.4, 103), Vector3(144.8, y + .7, 99.8), 48); await _snapshot("g_frogs", 6)
func p_low() -> void:
	quest.rung = 3; quest._left = 9999.0; quest._show(); set_tide("low", true)
	var s: Dictionary = stilts[0]; put_pip(Vector2(s["at"].x - 5, s["at"].y + 6)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_auto = false; quest._process(0.0); _auto = true; _look(Vector3(s["at"].x - 9, 1.6, s["at"].y + 9), Vector3(s["at"].x, 1.6, s["at"].y), 48); await _snapshot("l1", 6); _look((quest._suckers[0]["node"] as Node3D).global_position + Vector3(2.5, 1, 4), (quest._suckers[0]["node"] as Node3D).global_position, 48); await _snapshot("l1b", 6)
	_look(Vector3(221, 4, 145), Vector3(213, 2.4, 133), 50); await _snapshot("l2", 6)
	for i in 30: climb.tick(Vector2.ZERO, 1.0 / 60.0) if climb.has_method("tick") else null
	var t := bell.at; _look(t + Vector3(9, 9, 4), t + Vector3(3.6, 7.5, 0), 45); await _snapshot("l3", 6)
	quest.freed = [0, 1, 2, 3]; quest._show()
	_look(Vector3(262, 3.4, 199), Vector3(268, 1.0, 205), 46); await _snapshot("l4", 6)
func p_end() -> void:
	set_tide("high", true); quest.rung = 3; quest.freed = [0, 1, 2, 3]; quest._show(); _auto = false
	quest.finish()
	await _frames(40); await _snapshot("e0", 1)
	for i in 8: await _frames(38); await _snapshot("e%d" % (i + 1), 1)
## The quest as somebody plays it: every talk in its box (pressed through), both fights opened and called won, the finale film.
func _press(until: Callable, secs := 60.0) -> bool:
	var t := 0
	while not until.call() and t < secs * 60:
		t += 1
		if t % 12 == 0:
			for down in [true, false]:
				var e := InputEventAction.new(); e.action = &"talk"; e.pressed = down; Input.parse_input_event(e)
		await get_tree().process_frame
	return until.call()
func p_real() -> void:
	folk.heard["qy_arrive"] = 1; _auto = false
	pip.put(bell.at + Vector3(-1.9, 20.1, 1.2)); pip.walk(Vector2.ZERO, 0.0, 1.0 / 60.0)
	_use()
	print("RING ", await _press(func() -> bool: return folk.heard.has("qy_hesper") and not folk.talking and not quest.busy and not bell.busy), " tide ", ground.tide, " ", quest.tide(), " left ", quest._left)
	await _closeup(folk.who("hesper")["body"], "r0"); bell.film = []
	await _press(func() -> bool: return ground.tide == "low", 15)
	var at: Vector2 = stilts[0]["at"]; put_pip(at + Vector2(-3, 7)); await _frames(20); await _snapshot("r1", 3)
	print("SEA ", await _press(func() -> bool: return folk.heard.has("qy_sea_gone") and not folk.talking, 20))
	for h in 4:
		quest.off_with(range(h * 2, h * 2 + 2))
		print("HOUSE ", h, " ", await _press(func() -> bool: return quest.freed.size() == h + 1 and (folk.heard.has("qy_house_%d" % (h + 1)) or folk.heard.has("qy_all_up")) and not folk.talking and not quest.busy, 30))
	var p := ground.pin("p6"); put_pip(p + Vector2(-6, -6)); await _frames(5)
	quest.watch(pip.position)
	for f in 2:
		print("FIGHT ", await _press(func() -> bool: return is_instance_valid(RoadFight._current) and RoadFight._current.battle != null and RoadFight._current.battle.fit_to_see, 40))
		await _frames(90); await _snapshot("r%d" % (2 + f), 3)
		var was := RoadFight._current; was.battle.fight_over.emit("won")
		while is_instance_valid(was): await get_tree().process_frame
	var ended := await _press(func() -> bool: return quest.done and not quest.busy and not folk.talking, 90)
	print("END ", ended, " said ", folk.said.slice(-8)); await _snapshot("r4", 3)
	_strip_text()
func _strip_text() -> void:
	print("PAUSED ", get_tree().paused, " at_leisure ", at_leisure, " next '", quest.next_step(), "'")
