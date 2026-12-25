extends Node
## Opens each room on its own, plays it through and (with a display) takes pictures.
## godot --path . res://tools/rooms/room_probe.tscn -- [--shot=<dir>] [--only=<file name>]
## With --portraits=<dir> (needs a display) it only draws the moth's and the hedgehog's pictures for the talk window.

var _dir := ""
var _room: Room3D
var _bad := 0
var _shots_done := {}


func _ready() -> void:
	SaveGame.autosave_enabled = false
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_dir = a.trim_prefix("--shot=")
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		if a.begins_with("--ears="):
			RapEars.pretend = PackedStringArray(a.trim_prefix("--ears=").split(" "))
		if a.begins_with("--portraits="):
			await _portraits(a.trim_prefix("--portraits="))
			get_tree().quit()
			return
	var taken := 0   # after the first room with a lost thing, he has one already: that talk goes another way
	for path: String in RoomHost.ROOMS.values():
		var id := path.get_file().get_basename()
		if only != "" and only != id:
			continue
		GameState.reset()
		GameState.set_flag("stat_farts", 41)
		GameState.set_flag("bins_searched", 6)
		_room = (load(path) as GDScript).new() as Room3D
		add_child(_room)
		await _pass(1.2)
		await _shot(id + "_1")
		if _room.arrival != "":
			await _talk_through()
			await _pass(0.4)
			check(not _room.busy and GameState.get_flag("room_met_" + _room.arrival) == true, id + ": somebody says what this place is")
			await _shot(id + "_1b")
		check(_room.is_free(Vector2(_room.pip.position.x, _room.pip.position.z)), id + ": Pip starts in the open")
		for s in _room.spots:
			check(_reaches(s), "%s: he can walk to '%s'" % [id, s["words"] if s["words"] is String else s["words"].call()])
		var lost := LostThings.in_room(id)
		if lost != "":
			if taken > 0 or only != "":
				for other: String in LostThings.THINGS:
					if other != lost:
						LostThings.find(other)
						break
			taken += 1
			_room._take_lost()
			await _pass(1.5)
			await _shot(id + "_lost")
			await _talk_through()
			check(LostThings.found(lost) and not _room.busy, id + ": the lost %s is his" % lost)
		await call("_" + id)
		_room.queue_free()
		await _pass(0.1)
	print("ROOMS %s (%d wrong)" % ["PASS" if _bad == 0 else "FAIL", _bad])
	get_tree().quit(_bad)


func _portraits(dir: String) -> void:
	var nook := (load("res://scripts/rooms/moth_nook.gd") as GDScript).new() as Room3D
	nook._make_moth()
	nook._moth.get_parent().remove_child(nook._moth)
	nook._moth.position = Vector3.ZERO
	var hedgehog := KitCreature.new()
	hedgehog.creature = "hedgehog"
	hedgehog.action = "idle"
	for who: Array in [["moth", nook._moth, 0.5, 1.4], ["hedgehog", hedgehog, 0.76, 0.62]]:
		var view := SubViewport.new()
		view.size = Vector2i(400, 400)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X
		add_child(view)
		view.add_child(who[1])
		var eye := Camera3D.new()
		eye.projection = Camera3D.PROJECTION_ORTHOGONAL
		eye.size = who[3]
		eye.position = Vector3(0.35, who[2] + 0.1, 3.0)
		view.add_child(eye)
		eye.look_at(Vector3(0, who[2], 0))
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, 30, 0)
		view.add_child(sun)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		we.environment.ambient_light_color = Color(0.6, 0.55, 0.6)
		view.add_child(we)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		eye.make_current()
		await _pass(0.6)
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [dir, who[0]])
	nook.free()


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["PASS" if ok else "FAIL", what])
	_bad += 0 if ok else 1


## Walks a flood of 20 cm steps out from where he starts to the thing.
func _reaches(s: Dictionary) -> bool:
	var from := Vector2(_room.pip.position.x, _room.pip.position.z)
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var at := from + Vector2(c) * 0.2
		if seen.has(c) or not _room.is_free(at):
			continue
		seen[c] = true
		if at.distance_to(Vector2(s["at"].x, s["at"].z)) < float(s["r"]) - 0.1:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			todo.append(c + d)
	return false


func _pass(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(called: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(_dir + "/" + called + ".jpg", 0.88)


## Presses talk through whatever is being said.
func _talk_through(most := 14) -> void:
	for i in most * 2:
		await _pass(0.12)
		var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
		if box == null:
			return
		var e := InputEventAction.new()
		e.action = &"talk"
		e.pressed = true
		box._unhandled_input(e)
	await _pass(0.4)


func _use(words: String) -> void:
	for s in _room.spots:
		var w: String = s["words"].call() if s["words"] is Callable else s["words"]
		if w == words:
			(s["call"] as Callable).call()
			return
	check(false, "there is '%s'" % words)


func _visitors_room() -> void:
	_use("climb on the bed")
	await _pass(1.0)
	await _talk_through()
	await _pass(1.4)
	await _shot("visitors_room_2")
	_room._press(&"talk")
	await _pass(5.0)
	await _shot("visitors_room_3")
	await _pass(5.0)
	await _talk_through()
	check(GameState.get_flag("room_visitor_rested") == true, "he says he's only resting his eyes")
	# the bouncing is stepped by hand at 60 a second, so the timing is the same on a slow machine
	_room.set_process(false)
	_room._press(&"move_up")
	_room._place_camera(1.0)
	var best := 0
	var top := 0.0
	var shown := false
	for i in 1500:
		if _room._bonks > 0:
			break
		_room.clock += 1.0 / 60.0
		_room._bounce(1.0 / 60.0)
		best = maxi(best, _room._power)
		top = maxf(top, _room.pip.position.y)
		if _room._rise < 0.0 and _room._asked < 0.0 and _room.pip.position.y - 0.52 < -_room._rise * 0.12:
			_room._press(&"talk")   # just before he lands, as somebody good at it would
		if _room._power == 4 and not shown and absf(_room._rise) < 0.8:
			shown = true
			await _shot("visitors_room_5")
	check(best >= 4 and _room._bonks == 1, "well-timed bounces reach the beam (%d good ones, %.2f m up)" % [best, top])
	await _shot("visitors_room_6")
	for i in 120:
		if _room._bouncing:
			_room.clock += 1.0 / 60.0
			_room._bounce(1.0 / 60.0)
	_room.set_process(true)
	await _pass(0.5)
	await _talk_through()
	check(GameState.get_flag("room_visitor_bonked") == true and not _room._bouncing, "he has something to say about the beam")
	_room.set_process(false)
	_room._press(&"move_up")
	var mashed := 0
	for i in 600:   # hammering the button isn't timing
		_room.clock += 1.0 / 60.0
		_room._bounce(1.0 / 60.0)
		_room._press(&"talk")
		mashed = maxi(mashed, _room._power)
	check(mashed <= 1 and _room._bonks == 1, "hammering the button gets him nowhere (%d)" % mashed)
	_room._press(&"fart")
	check(_room._rise >= 2.6, "a fart in the air lifts him")
	_room.set_process(true)
	_room._press(&"cancel")
	check(not _room._bouncing and _room.captive, "he can lie back down")
	_room._press(&"cancel")
	check(not _room.captive, "he can get up again")
	await _pass(1.0)
	await _shot("visitors_room_4")


func _boiler_room() -> void:
	await _read_book("boiler_room", "read the soggy notebook")
	_room.put(Vector3(2.2, 0, 0.0), PI)
	for i in 3:
		_room.let_fart()
		await _pass(2.6)
		if i == 2:
			await _shot("boiler_room_2")
		await _talk_through()
		await _pass(0.8)
	check(GameState.get_flag("room_boiler_lit") == true, "three farts light the boiler")
	await _pass(2.0)
	_use("get in")
	await _pass(1.6)
	await _talk_through()
	await _pass(0.8)
	await _shot("boiler_room_3")
	_room._press(&"talk")
	check(not _room.captive, "he can get out of the bath")


func _backstage_tent() -> void:
	_use("get on the decks")
	await _talk_through()
	for a: StringName in [&"move_left", &"move_up", &"move_right"]:
		_room._press(a)
		await _pass(0.9)
	await _shot("backstage_tent_2")
	_room._press(&"fart")
	await _pass(4.6)
	check(_room._on.count(true) == 4, "the drop brings everybody in")
	await _shot("backstage_tent_3")
	_room._press(&"talk")
	await _rap()


## Pip's freestyle (docs/recipes/rap.md). On its own it picks from the cards and he does one of his own; with --ears=<command> it
## runs that as the listening program and says the words to it instead.
func _rap() -> void:
	var rap := _room._rap as RapSet
	for i in 100:
		if rap.ears.usable or RapEars.pretend.is_empty():
			break
		await _pass(0.1)
	var listening := rap.ears.usable
	_use("take the microphone")
	await _talk_through()
	await _pass(2.6)
	await _shot("rap_1")
	var from := Time.get_ticks_msec()
	var shot := 0
	while rap.on and not rap._rapping and Time.get_ticks_msec() - from < 90000:
		if not listening or rap._big.text == rap._big.text.to_upper() and rap._small.text == "" and rap._big.text != "":
			_room._press(&"talk")
			shot += 1
			if shot == 1:
				await _shot("rap_2")
		await _pass(0.3)
	check(rap._rapping, "he starts rapping")
	var seen: Array[String] = []
	var bars := 0
	while rap._rapping and Time.get_ticks_msec() - from < 300000:
		var line := " ".join(rap._show._line)
		if line != "" and (seen.is_empty() or seen[-1] != line):
			seen.append(line)
			print("    %3d bpm  %s" % [_room.tempo(), line])
			bars += 1
			if bars in [5, 37]:   # one of hers, on the screen
				while rap._rapping and (rap._show._at < 0 or not RapWords.hers(rap._show._line[rap._show._at])):
					await get_tree().process_frame
				await _shot("rap_%d" % (3 if bars == 5 else 4))
		await _pass(0.1)
	check(listening or seen.size() == RapBook.LONG, "the whole rap (%d lines)" % seen.size())
	check(_room.tempo() == _room.SPEEDS[-1], "the band ends flat out")
	var farts := _room.farts
	await _pass(3.0)
	check(_room.farts > farts, "it ends with a fart")
	while rap._performing and Time.get_ticks_msec() - from < 300000:
		await _pass(0.2)
	await _pass(0.3)
	await _talk_through()
	_room._press(&"cancel")
	await _pass(0.3)
	check(not _room.captive and not rap.on, "he can put the microphone down")
	check(not rap._outfit[0].visible, "the jacket comes off")
	if listening:
		return
	_use("take the microphone")
	from = Time.get_ticks_msec()
	while not rap._rapping and Time.get_ticks_msec() - from < 90000:
		_room._press(&"talk")
		await _pass(0.3)
	await _pass(2.0)
	_room._press(&"cancel")
	await _pass(0.5)
	check(not _room.captive and not rap.on and not rap._rapping and _room._verse == -1, "he can walk off in the middle of a rap")


func _store_room() -> void:
	_use("have a rummage")
	await _pass(0.7)
	await _shot("store_room_2")
	await _pass(2.6)
	await _shot("store_room_3")
	await _talk_through()
	await _pass(0.8)
	check(_room.rummaged() == 1 and not _room.busy and not _room.captive, "a rummage finds one thing and gives him back")
	GameState.set_flag("room_heap", 9)
	_use("have a rummage")
	await _pass(3.2)
	await _talk_through()
	await _pass(0.8)
	check(_room.is_free(Vector2(2.35, -1.45)), "under the heap is the floor")
	_use("talk to the newt")
	await _talk_through()
	await _pass(0.3)
	await _talk_through()
	for id: String in LostThings.THINGS:
		LostThings.find(id)
	_room._at_desk()
	for i in LostThings.THINGS.size() + 2:
		await _pass(1.0)
		await _talk_through()
	check(LostThings.count_home() == LostThings.THINGS.size(), "everything he has goes on its peg")
	_use("open the last box")
	await _pass(3.6)
	await _shot("store_room_4")
	await _talk_through()
	await _pass(2.0)
	await _talk_through()
	check(GameState.get_flag("room_box_open") == true and not _room.busy, "the last box opens")
	await _pass(1.0)
	await _shot("store_room_5")


func _minutes_room() -> void:
	await _read_book("minutes_room", "read the very fat book")
	await _pass(1.5)
	_room.let_fart()
	await _pass(1.6)
	Input.action_press("move_left")
	await _pass(2.4)
	Input.action_release("move_left")
	Input.action_press("move_right")
	await _pass(3.2)
	Input.action_release("move_right")
	await _pass(6.0)
	print("    ", "\n    ".join(_room._written))
	check(_room._number >= 4, "what he does is minuted (%d)" % _room._number)
	await _shot("minutes_room_2")
	_use("talk to the owl")
	await _talk_through()
	_room._number = 12
	_use("hear the motion")
	await _talk_through()
	await _pass(0.6)
	_room._press(&"fart")
	await _pass(1.6)
	await _shot("minutes_room_3")
	await _pass(2.0)
	await _talk_through()
	await _pass(0.4)
	check(int(GameState.get_flag("room_motions", 0)) == 1 and not _room.captive, "a fart carries the motion")


func _counting_house() -> void:
	_use("sit down and be quiet")
	await _talk_through()
	await _pass(3.0)
	check(_room._state == 4 and _room._wind < 0.6, "the first one waits for him")
	await _shot("counting_house_1c")
	_room._press(&"talk")
	await _pass(0.9)
	await _talk_through()
	check(_room._state == 1, "then she starts to count")
	await _pass(2.0)
	await _shot("counting_house_2")
	_room._wind = 1.0
	await _pass(2.2)
	await _talk_through()
	await _pass(0.5)
	check(_room._at < 7984 and _room._tries == 1, "letting go loses the count")
	var most := Time.get_ticks_msec() + 60000
	while _room._state != 3 and Time.get_ticks_msec() < most:
		if _room._wind > 0.6:
			_room._press(&"talk")
		if _room._at == 7992 and _room._next > 0.7:
			await _shot("counting_house_3")
		await get_tree().process_frame
	check(_room._state == 3, "clenching in time gets her to the end")
	await _pass(1.4)
	await _talk_through()
	await _pass(2.6)
	await _shot("counting_house_4")
	await _pass(3.6)
	await _talk_through()
	await _pass(0.8)
	check(GameState.get_flag("room_count_done") == true and not _room.captive, "and he can let go")
	await _shot("counting_house_5")


func _moth_nook() -> void:
	_use("have your fortune told")
	await _pass(2.0)
	await _shot("moth_nook_2")
	var box := get_tree().get_first_node_in_group(&"dialogue_box") as DialogueBox
	check(box != null and box.line_with("41 times") >= 0, "she knows how often he has farted")
	await _talk_through(20)
	check(not _room.busy, "the fortune comes to an end")
	await _pass(11.0)
	await _shot("moth_nook_3")


func _sweet_shop() -> void:
	_use("ask for an ice cream")
	await _talk_through()
	for i in 7:
		await _pass(0.3)
		_room._next_x = 0.03 * (i % 3)
		_room._press(&"talk")
		await _pass(0.6)
	check(_room._scoops.size() >= 6, "well-dropped scoops stay up (%d)" % _room._scoops.size())
	await _pass(0.8)
	await _shot("sweet_shop_2")
	for i in 12:   # off to one side until it goes over: how many that takes depends on the sway
		if _room._state in [_room.TOPPLE, _room.OVER]:
			break
		_room._next_x = (_room._xs[-1] if not _room._xs.is_empty() else 0.0) + 0.24
		_room._press(&"talk")
		await _pass(0.6)
	await _shot("sweet_shop_3")
	await _pass(2.0)
	await _talk_through()
	check(int(GameState.get_flag("room_scoops_best", 0)) >= 6, "the best tower is remembered")
	_room._press(&"cancel")
	check(not _room.captive, "he can leave it at that")


func _lantern_workshop() -> void:
	_use("make a lantern")
	await _talk_through()
	await _pass(0.6)
	await _shot("lantern_workshop_2")
	for i in 13:
		_room._press(&"move_right")
		if i % 2 == 0:
			_room._press(&"move_down")
		await _pass(0.1)
		if i == 7:
			await _shot("lantern_workshop_3")
		_room._press(&"fart" if i == 4 else &"talk")
		await _pass(3.4)
		await _talk_through()
		if i == 11:
			await _pass(3.4)
			await _shot("lantern_workshop_4")
			await _talk_through()
			check(not _room.captive and GameState.get_flag("room_lantern_all") == true, "twelve light the room")
			await _pass(1.2)
			await _shot("lantern_workshop_5")
			_use("make a lantern")
			await _pass(0.3)
	await _pass(1.5)
	await _talk_through()
	await _pass(0.3)
	check(_room._hung.size() == 12 and _room.lit().length() == 24, "the thirteenth is made room for (%d, %s)" % [_room._hung.size(), _room.lit()])
	check(_room.lit().contains("5"), "wind lights one green")
	_room._press(&"cancel")
	check(not _room.captive, "he can leave the bench")


func _guest_corridor() -> void:
	# door by door: the goose turns up at the second and fourth after hers, then behind him
	var i := 0
	for d: int in [0, 0, 1, 2, 3, 4, 4, 0, 0, 1, 4, 4, 2]:
		i += 1
		var x: float = _room.DOORS_X[d]
		_room.put(Vector3(x, 0, -1.6), PI)
		_room.nearest_spot()["call"].call()
		await _pass(1.9)
		await _shot("guest_corridor_%02d" % (i + 1))
		await _talk_through()
		if d == 1 and _room.captive:
			await _pass(0.4)
			_room._press(&"cancel" if i < 5 else &"fart")
			await _pass(0.8)
			if i > 5:
				await _shot("guest_corridor_pop")
			await _pass(1.2)
			await _talk_through()
		await _pass(1.8)
		await _talk_through()
		await _pass(0.8)
		check(not _room.busy and not _room.captive, "door %d, knock %d, shuts again" % [d + 1, i])
	check(_room._goose_seen >= 3, "the goose gets about (%d)" % _room._goose_seen)
	if not GameState.get_flag("room_ox_loose"):
		_room.put(Vector3(_room.DOORS_X[1], 0, -1.6), PI)
		_room.nearest_spot()["call"].call()
		await _pass(1.9)
		await _talk_through()
		await _pass(0.4)
		_room._press(&"fart")
		await _pass(0.75)
		await _shot("guest_corridor_pop")
		await _pass(1.6)
		await _talk_through()
		await _pass(0.8)
	check(GameState.get_flag("room_ox_loose") == true and not _room.busy, "a strong wind lets the ox loose")
	_room.put(Vector3(_room.DOORS_X[5], 0, -1.6), PI)
	_room.nearest_spot()["call"].call()
	await _pass(1.9)
	await _shot("guest_corridor_small_0")
	await _talk_through()
	await _pass(1.0)
	await _shot("guest_corridor_small_1")
	check(_room._open == 5 and not _room.busy, "door 6 stays open")
	_room.let_fart()
	await _pass(3.4)
	await _shot("guest_corridor_small_2")
	await _pass(1.8)
	await _talk_through()
	check(_room._above and not _room.busy, "somebody upstairs does what he does")
	_room.put(Vector3(-1.0, 0, 0.5), 0.0)
	await _pass(1.2)
	check(_room._open == -1, "and it shuts when he wanders off")
	LostThings.hand_in("knob")
	_room.put(Vector3(_room.DOORS_X[3], 0, -1.6), PI)
	_room.nearest_spot()["call"].call()
	await _pass(1.9)
	await _shot("guest_corridor_snail")
	await _talk_through()
	await _pass(0.8)
	check(GameState.get_flag("room_snail_out") == true and not _room.busy, "handing in the knob lets the snail out")


func _beached_cabin() -> void:
	var most := 0.0
	var held := 0.0
	_room.put(Vector3(3.0, 0, 0.2), 0.0)
	await _pass(1.6)
	await _shot("beached_cabin_2")
	await _pass(6.0)
	check(not _room._going and not _room._afloat, "standing at one end doesn't tip her")
	var side := -1.0
	var from := Time.get_ticks_msec()
	while not _room._going and Time.get_ticks_msec() - from < 60000:   # as a player would: wall to wall, a moment at each
		var dt := minf(get_process_delta_time(), 0.05)
		held = maxf(held - dt, 0.0)
		if held > 0.0:
			await get_tree().process_frame
			continue
		_room.pip.position.x = clampf(_room.pip.position.x + side * _room.RUN * dt, -3.1, 3.1)
		if absf(_room.pip.position.x) > 3.09:
			side = -side
			held = 0.3
		most = maxf(most, absf(_room._tilt))
		if most > 0.2 and most - absf(_room._tilt) < 0.001 and not _shots_done.has("tip"):
			_shots_done["tip"] = true
			await _shot("beached_cabin_3")
		await get_tree().process_frame
	check(_room._going, "running from side to side does, in %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	await _pass(1.4)
	await _shot("beached_cabin_4")
	await _pass(3.4)
	await _shot("beached_cabin_5")
	await _talk_through()
	await _pass(3.0)
	check(_room._afloat and GameState.get_flag("room_cabin_afloat") == true and not _room.busy, "and she floats")
	await _shot("beached_cabin_6")


## Reads the book in the room (Room3D.book), with a picture of it.
func _read_book(id: String, prompt: String) -> void:
	var s: Dictionary = _room.spots.filter(func(x: Dictionary) -> bool: return x["words"] is String and x["words"] == prompt)[0]
	_room.put(s["at"], PI)
	await _pass(0.5)
	s["call"].call()
	await _pass(0.6)
	await _shot(id + "_book")
	await _talk_through()
	check(not _room.busy, id + ": the book lets go of him")
