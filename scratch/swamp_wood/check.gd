extends Node
## The Swamp Wood (THE-444): PASS or FAIL lines. With `-- --pics=<dir>` under xvfb, pictures as well.
##   godot --headless --fixed-fps 60 --path . res://scratch/swamp_wood/check.tscn

var _bad := 0
var wild: Node3D
var wood: SwampWood
var _dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			_dir = a.trim_prefix("--pics=")
	GameState.reset()
	SaveGame.autosave_enabled = false
	wild = (load("res://scenes/grey/wilds.tscn") as PackedScene).instantiate()
	add_child(wild)
	while not wild.has_node("SwampWood"):
		await get_tree().process_frame
	wood = wild.get_node("SwampWood")
	wood.quick = true
	wood.hunters = 0   # those among the trees are tried on their own, below
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	if not good:
		_bad += 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		if i % 10 == 0:
			wild.lay_round(Vector2(wild.pip.position.x, wild.pip.position.z), 4)


func _stand(p: Vector2, facing: Vector2) -> void:
	wild.place_pip(wood.ground_at(p), atan2(facing.x, facing.y))
	await _frames(3)
	# the wood notices him in _process, which needn't run between physics ticks unless --fixed-fps is given
	for i in 2:
		await get_tree().process_frame


func _face(way: Vector2) -> void:
	wild.pip.look.rotation.y = atan2(way.x, way.y)


func _here() -> Vector2:
	return Vector2(wild.pip.position.x, wild.pip.position.z)


func _shot(named: String) -> void:
	if _dir == "":
		return
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, named])


func _mid(room: String) -> Vector2:
	var r: Vector3 = SwampWood.ROOMS[room]
	return Vector2(r.x, r.y)


## Which rooms a walker can get to from the way in, over open cells 0.5 m or more inside, with the shut gates as walls.
func _reach(shut: Array) -> Array:
	var start := Vector2i(_mid("gate"))
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var at: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := at + d
			var p := Vector2(n)
			if seen.has(n) or wood.open_by(p) < 0.4:
				continue
			if shut.any(func(g: String) -> bool:
				var gate: Array = SwampWood.GATES[g]
				var off := p - (gate[0] as Vector2)
				var along := (gate[1] as Vector2).normalized()
				return absf(off.dot(along)) < 1.0 and absf(off.dot(along.orthogonal())) < 5.4):
				continue
			seen[n] = true
			todo.append(n)
	return SwampWood.ROOMS.keys().filter(func(r: String) -> bool: return seen.has(Vector2i(_mid(r))))


func _until(way: String, most: int) -> bool:
	for i in most:
		if wood.old_way == way:
			return true
		await _frames(1)
	return false


func _walk(to: Vector2, frames := 240) -> void:
	for i in frames:
		if (to - _here()).length() < 0.6:
			return
		wild.pip.walk(to - _here(), 6.9, 1.0 / 60.0)
		await get_tree().physics_frame


## Firefly's first trick: the roots he can't pass until she is sent to them.
func _shy() -> void:
	var g: Dictionary = wood._gates["shy"]
	await _stand(Vector2(570, 650.5), Vector2(4, 16))
	_ok(GameState.get_flag("wood_told_shy") == true, "Firefly says what the shy roots want")
	await _shot("s1_shy_shut")
	await _walk(Vector2(572.5, 661), 180)
	_ok(_here().y < 655.0, "and he can't get by without her: %s" % _here())
	await _stand(Vector2(570, 651), Vector2(4, 16))
	wood.use()
	await _frames(75)
	_ok(g["up"] >= 1.0 and not g["open"], "sent to them, she makes them curl up")
	await _shot("s2_shy_lit")
	wood.use()
	await _frames(75)
	_ok(g["up"] <= 0.0, "called back before he is through, they come up again")
	wood.use()
	await _frames(75)
	await _walk(Vector2(572.5, 661))
	await _frames(5)
	_ok(g["open"] and _here().y > 657.0, "and with her there he walks through, and they stay down")
	wood.use()
	_ok(wood.sent == Vector2.INF, "Talk calls her back")


## Her second: she holds the one behind him while he has both hands full.
func _heavy() -> void:
	var g: Dictionary = wood._gates["heavy"]
	var t := wood.teacher
	t.at = t.home
	var stand := Vector2(503.3, 640.1)
	var way := Vector2(-10, 11)
	await _stand(stand, way)
	_ok(GameState.get_flag("wood_told_heavy") == true, "Firefly says what the heavy root wants")
	_ok(wood.talk_offer()["id"] == "heave", "Talk offers to heave it up")
	var fought := wood.fights
	wood.use()
	await _frames(150)
	await _shot("h1_coming")
	for i in 300:
		if wood.heaving == "":
			break
		await _frames(1)
	var back := t.at.distance_to(t.home)   # now: left standing there, he is soon come for again
	await _frames(90)
	_ok(not g["open"] and wood.heaving == "" and g["up"] <= 0.0, "alone, he is made to let go and it comes down")
	_ok(wood.fights == fought and back < 4.0, "with no fight, and the lamp goes back where it was")
	await _stand(stand, t.at - stand)
	_ok(wood.talk_offer()["id"] == "send", "facing the lamp, Talk sends her")
	wood.use()
	_ok(wood.sent.distance_to(t.at) < 1.6, "right up to it: %.1f m off" % wood.sent.distance_to(t.at))
	_face(way)
	wood.use()
	_ok(wood.heaving == "heavy", "then he heaves")
	await _frames(200)
	await _shot("h2_held")
	await _frames(200)
	_ok(g["open"] and GameState.get_flag("wood_heavy") == true, "and with her watching, up it goes")
	await _walk(Vector2(497, 647))
	_ok(_here().distance_to(Vector2(497, 647)) < 1.0, "and he walks under it")
	await _shot("h3_up")
	wood.sent = Vector2.INF


func _run() -> void:
	var all := SwampWood.ROOMS.size()
	_ok(_reach([]).size() == all, "every clearing can be walked to with the gates open: %s" % [_reach([])])
	var east := _reach(["shy"])
	_ok(east.has("first") and not east.has("stump"), "the shy roots hold him: %s" % [east])
	var camp := _reach(["heavy"])
	_ok(camp.has("camp1") and not camp.has("posts"), "the first heavy root holds him: %s" % [camp])
	var bog := _reach(["bog"])
	_ok(bog.has("bog") and bog.has("secret") and not bog.has("camp2"), "the bog's heavy root holds him: %s" % [bog])
	var first := _reach(["stump", "posts"])
	_ok(first.has("stump") and not first.has("camp1"), "the roots at the stump hold him: %s" % [first])
	var second := _reach(["posts"])
	_ok(second.has("posts") and not second.has("bog") and not second.has("old"), "the roots by the posts hold him: %s" % [second])
	var high := []
	for r: String in SwampWood.ROOMS:
		high.append(snappedf(wild.ground.height(_mid(r)), 0.1))
	print("      clearing heights %s, trunks' squares %d" % [high, wood.find_children("*", "MultiMeshInstance3D", false, false).size()])

	await _stand(_mid("gate") + Vector2(20, 0), Vector2(-1, 0))
	_ok(not wood.inside, "outside, it leaves him alone")
	await _shot("0_outside")
	# walk the first two ways on foot, through the walls' gaps
	await _stand(Vector2(626, 660), Vector2(-1, 0))
	_ok(wood.inside, "in at the gate")
	await _shy()
	await _stand(Vector2(626, 660), Vector2(-1, 0))
	var stuck := ""
	for w in 2:
		for p: Vector2 in SwampWood.WAYS[w]:
			for i in 600:
				var to := p - _here()
				if to.length() < 1.0:
					break
				wild.pip.walk(to, 6.9, 1.0 / 60.0)
				await get_tree().physics_frame
			if (p - _here()).length() >= 1.0 and p != Vector2(556, 668):
				stuck = "at %s making for %s" % [_here(), p]
		wood.carriers[0].at = wood.carriers[0].home
	_ok(stuck == "", "he can walk from the gate to the stump %s" % stuck)
	var before := _here()
	for i in 240:   # into the wall of the wood
		wild.pip.walk(Vector2(0, -1), 6.9, 1.0 / 60.0)
		await get_tree().physics_frame
	_ok(wood.open_by(_here()) > -2.0, "the trees keep him in: went %.1f m, ended %.1f inside" % [before.distance_to(_here()), wood.open_by(_here())])

	# the first of them
	var c := wood.carriers[0]
	await _stand(_mid("first") + Vector2(6, 2), Vector2(-1, -0.6))
	var was := c.at
	await _frames(90)
	_ok(c.at == was, "it stands while he looks at it")
	await _shot("1_first_seen")
	_face(Vector2(1, 0.5))
	await _frames(240)
	_ok(c.at.distance_to(was) > 2.0, "it comes while his back is turned: %.1f m in 4 s" % c.at.distance_to(was))
	await _shot("2_first_coming")
	c.at = _here() + Vector2(-2.6, -0.2)
	_face(Vector2(1, 0))
	wood.hit(1.0)
	_ok(c.down > 20.0, "a tap from 2.6 m lays it out for a while")
	await _frames(30)
	await _shot("3_farted")
	c.down = 0.0
	c.at = _here() + Vector2(-0.7, 0.0)
	await _frames(3)
	_ok(wood.fights == 1 and c.down > 80.0, "a touch is a fight, and winning only puts it down for %.0f s" % c.down)

	# one from among the trees: it comes out through them, and stops in the open when looked at
	var r: Dictionary = wood._roamers.filter(func(one: Dictionary) -> bool: return wood.open_by((one["c"] as LampCarrier).home) > -4.5)[0]
	var g: LampCarrier = r["c"]
	var best := Vector2.ZERO   # open ground nearest to it
	for k in 64:
		for far in [6.0, 7.0, 8.0, 9.0, 10.0]:
			var q: Vector2 = g.home + Vector2.from_angle(TAU * k / 64.0) * far
			if wood.open_by(q) > 2.2 and (best == Vector2.ZERO or q.distance_to(g.home) < best.distance_to(g.home)):
				best = q
	await _stand(best, g.at - best)
	wood.hunters = 16
	var from := g.at
	var earlier := wood.fights
	await _frames(600)
	_ok(g.at.distance_to(from) > 1.5 and wood.open_by(g.at) >= 0.4 and g.at.distance_to(_here()) > 1.0, "looked at, one in the trees comes out and stands: %.1f m, now %.1f inside" % [from.distance_to(g.at), wood.open_by(g.at)])
	_ok(wood.fights == earlier, "and doesn't touch him while he looks")
	var had_fights := wood.fights
	_face(_here() - g.at)
	await _frames(600)
	_ok(wood.fights > had_fights, "and with his back to it, it reaches him")
	wood.hunters = 0
	for one in wood._roamers:
		(one["c"] as LampCarrier).at = (one["c"] as LampCarrier).home

	# the stump
	for n in 4:
		if GameState.get_flag("wood_stump"):
			break
		await _stand(SwampWood.STUMP_EXITS[wood.stump_lamp], Vector2(0, 1))
		await _frames(20)
	_ok(GameState.get_flag("wood_stump") == true, "three right ways open the stump's roots")
	await _stand(_mid("stump") + Vector2(6, -3), Vector2(-1, 0.1))
	await _shot("4_stump")

	await _stand(_mid("stump") + Vector2(2.2, 0), Vector2(-1, 0))
	_ok(wood.talk_offer()["id"] != "scratches", "the stump has nothing more to say once it's done")
	await _stand(SwampWood.NOTE_AT + Vector2(1.5, 0), Vector2(-1, 0))
	_ok(wood.open_by(SwampWood.NOTE_AT) > 0.5 and wood.talk_offer()["id"] == "note", "the note about the posts can be read")
	wood.use()
	_ok(wild._said.text.begins_with("A note"), "and says how")
	await _shot("4b_note")

	await _heavy()
	_ok(wood.lit_posts.count(true) == 0, "no post has lit itself while he was elsewhere")
	# the posts: lead one past a post and hold it there
	await _stand(_mid("posts"), Vector2(1, 0))
	for i in 3:
		wood.carriers[1].at = SwampWood.POSTS[i] + Vector2(1.0, 0)
		_face(wood.carriers[1].at - _here())
		await _frames(3)
	_ok(GameState.get_flag("wood_posts") == true, "three posts lit open the way to the bog")
	await _stand(_mid("posts") + Vector2(0, 6), Vector2(0, -1))
	await _shot("5_posts")

	# Firefly
	await _stand(_mid("bog"), Vector2(-1, -0.4))
	wood.use()
	_ok(wood.sent != Vector2.INF and wood.sent.distance_to(_here()) > 4.0, "Talk sends her ahead, to %s" % wood.sent)
	var b := wood.carriers[3]
	b.at = wood.sent
	_face(Vector2(1, 0.4))
	was = b.at
	await _frames(60)
	_ok(b.at == was, "her light holds one he isn't looking at")
	await _shot("6_firefly_out")
	wood.use()
	_ok(wood.sent == Vector2.INF, "Talk calls her back")
	var had := wood.strength
	await _frames(120)
	_ok(wood.strength < had, "she burns down in here: %.3f" % wood.strength)
	await _stand(_mid("camp1") + Vector2(1.5, 0), Vector2(-1, 0))
	_ok(wood.talk_offer()["id"] == "camp", "a camp offers itself")
	wood.use()
	await _frames(10)
	_ok(wood.strength > 0.99, "and rests her: %.3f" % wood.strength)
	await _shot("7_camp")

	# her real light: how much she has left can be read off it, a fart sends it up, and a trunk stops it
	await _stand(Vector2(573, 658), Vector2(-0.3, -1))
	await _frames(60)
	var lamp := wood.her_lamp._light
	var bright := lamp.omni_range
	_ok(lamp.visible and wild.firefly.lamp < 0.1 and lamp.position.distance_to(wood.to_local(wild.firefly.global_position)) < 0.3, "her light is where she is, %.1f m of it" % bright)
	wood.strength = 0.1
	await _frames(5)
	var low := lamp.omni_range
	_ok(low < bright * 0.5 and lamp.light_color.b < 0.2, "nearly out, it is down to %.1f m and ember red" % low)
	wood.hit(1.0)
	await _frames(3)
	_ok(lamp.omni_range > low + 3.0, "a fart sends it up to %.1f m" % lamp.omni_range)
	wood.strength = 1.0
	await _frames(120)
	var cut := 0
	for far in wood.her_lamp._seen:
		cut += int(far < 100.0)
	_ok(cut > 40 and cut < 250, "trunks stand in its way in %d of 256 directions" % cut)
	var start := Time.get_ticks_usec()
	for i in 100:
		wood.her_lamp._look_round(Vector2(573, 658), FireflyLight.FULL)
	print("      looking round takes %.2f ms here" % ((Time.get_ticks_usec() - start) / 100000.0))

	# the bog's own heavy root, with nobody saying what to do
	await _stand(Vector2(461.2, 615.1), Vector2(-14, -11))
	for other in wood.carriers:
		other.down = 90.0
	wood.use()
	await _frames(400)
	_ok(GameState.get_flag("wood_bog") == true, "the bog's root heaves up too")
	for other in wood.carriers:
		other.down = 0.0

	# the old one
	var o := wood.old_one
	await _stand(SwampWood.OUT[0] + Vector2(6, 1), SwampWood.OUT[1] - SwampWood.OUT[0])
	await _walk(SwampWood.OUT[2], 200)
	_ok(_here().x > 400.0, "there is no way out past the old one yet: %s" % _here())
	await _stand(_mid("old") + Vector2(2, 8), Vector2(-0.2, -1))
	await _shot("8_old_one")
	var hid := o.at
	await _frames(60)
	_ok(wood.old_way == "hides" and o.at == hid and wild._said.text.contains("Turn Pip's back"), "looked at, he hides and stays put, and the words say to turn round")
	o.at = _here() + Vector2(0, -3.0)   # right behind him, and not yet chasing
	_face(Vector2(0, 1))
	wood.hit(2.2)
	_ok(wood.old_hurt == 0, "a big one at him while he hides does nothing")
	await _frames(100)
	for i in 2:
		_ok(await _until("comes", 400), "round %d: with Pip's back to him he takes a run-up and comes" % (i + 1))
		_ok(wood._his_ring.visible and wood._reach_ring.visible, "and the rings show it")
		wood.hit(1.5)
		_ok(wood.old_hurt == i and wood.old_way == "shuts", "let go too soon, he shuts his jar")
		_ok(await _until("open", 900), "he comes again and opens it")
		if i == 0:
			wood.hit(1.0)
			_ok(wood.old_hurt == 0, "a tap does nothing to him")
			_ok(await _until("open", 900), "and he has another go")
		await _shot("8_open_%d" % i)
		var open_for := 0
		var fought := wood.fights
		if i == 1:   # not let go at all: how long there was
			while wood.fights == fought and open_for < 300:
				await _frames(1)
				open_for += 1
			_ok(wood.fights > fought and open_for > 40 and open_for < 80, "left too long he has Pip: %.2f s to let go in" % (open_for / 60.0))
		else:
			wood.hit(1.5)
			_ok(GameState.get_flag("wood_old_hurt") == 1 and wood.hint().contains("2 to go"), "let go as he grabs, it counts, is remembered, and it says two to go")
	_ok(wood.old_hurt == 2, "a fight won counts as a round")
	_face(o.at - _here())
	var fights_then := wood.fights
	_ok(await _until("rages", 500), "two rounds down he comes whether he is looked at or not")
	wood.hit(2.2)
	_ok(wood.old_hurt == 2, "and no fart stops him")
	for i in 400:
		if wood.fights > fights_then:
			break
		_face(o.at - _here())
		await _frames(1)
	_ok(wood.fights == fights_then + 1, "so the last round is always a fight")
	await _frames(3)
	_ok(GameState.get_flag("wood_free") == true, "and winning it frees them all")
	await _stand(SwampWood.PRIZE_AT + Vector2(0, 4), Vector2(0, -1))
	await _shot("9_prize")
	await _stand(SwampWood.PRIZE_AT, Vector2(0, 1))
	await _frames(10)
	_ok(GameState.has_item("jar_lamp") and PipWear.on("back") == "jar_lamp", "the jar lamp is his and on his back")
	await _frames(100)
	_face(Vector2(0.5, -1))
	await _shot("10_wearing")
	if _dir != "":
		var cam := Camera3D.new()
		cam.fov = 35.0
		add_child(cam)
		for k in 2:
			var me: Vector3 = wild.pip.look.global_position
			var ahead: Vector3 = wild.pip.look.global_transform.basis.z.normalized()
			var side := ahead.cross(Vector3.UP).normalized()
			cam.global_position = me + (side if k == 0 else -ahead) * 5.0 + Vector3.UP * 1.6
			cam.look_at(me + Vector3.UP * 0.9)
			cam.make_current()
			await _shot("10_close_%d" % k)
		cam.queue_free()
		wild.cam.make_current()
	await _stand(SwampWood.OUT[0] + Vector2(6, 1), SwampWood.OUT[1] - SwampWood.OUT[0])
	await _walk(SwampWood.OUT[2], 420)
	_ok(_here().distance_to(SwampWood.OUT[2]) < 1.0 and not wood.inside and GameState.get_flag("wood_out") == true, "he walks out between the trees, and it's remembered: %s" % _here())
	await _stand(SwampWood.CHEST_AT, Vector2(0, 1))
	await _frames(5)
	_ok(GameState.get_flag("wood_chest") == true and GameState.item_count("pond_mint") >= 3, "the hidden chest pays")
	await _stand(_mid("gate") + Vector2(20, 0), Vector2(1, 0))
	await _frames(10)
	_ok(not lamp.visible and wild.firefly.lamp == 1.0, "outside, she has her own small light back")
	print("PASS all" if _bad == 0 else "FAIL %d" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)
