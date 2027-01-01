extends SmokeTest
## Pip on the phone (THE-447): what the phone feels, and the two ends finding and understanding each other.

var _game: PhoneLink
var _phone: PocketLink


func test_lean_is_the_same_however_it_is_held() -> void:
	# In gravity's own direction: x to the phone's right, y to its top, z out of the glass.
	for held: Array in [
			["flat", Vector3(0, 0, -1), Vector3(0.3, 0, -1), Vector3(0, 0.3, -1)],
			["upright", Vector3(0, -1, 0), Vector3(0.3, -1, 0), Vector3(0, -1, -0.3)],
			["on its left side", Vector3(-1, 0, 0), Vector3(-1, -0.3, 0), Vector3(-1, 0, -0.3)],
			["on its right side", Vector3(1, 0, 0), Vector3(1, 0.3, 0), Vector3(1, 0, -0.3)]]:
		check(PocketSenses.lean(held[1], held[1]).length() < 0.001, "%s: level is nothing" % held[0])
		var right := PocketSenses.lean(held[2], held[1])
		check(right.x > 0.4 and absf(right.y) < 0.01, "%s: right side down is right, got %s" % [held[0], right])
		var away := PocketSenses.lean(held[3], held[1])
		check(away.y < -0.4 and absf(away.x) < 0.01, "%s: tipped away from her is forward, got %s" % [held[0], away])


func test_a_blow_is_not_talking() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	check(_hears(func(_t: float) -> float: return 0.0) == false, "quiet")
	var run := [0.0]
	check(_hears(func(_t: float) -> float:   # wind on a microphone: deep rumble
		run[0] = run[0] * 0.995 + rng.randf_range(-1.0, 1.0) * 0.05
		return run[0]), "a blow")
	check(not _hears(func(t: float) -> float:   # a voice: a note and its harmonics
		return 0.1 * sin(TAU * 210.0 * t) + 0.12 * sin(TAU * 420.0 * t) + 0.1 * sin(TAU * 840.0 * t) + 0.08 * sin(TAU * 1680.0 * t)), "talking")
	check(not _hears(func(_t: float) -> float: return rng.randf_range(-0.4, 0.4)), "a hiss")


func _hears(sound: Callable) -> bool:
	var senses := PocketSenses.new()
	for block in 30:
		var frames := PackedVector2Array()
		for i in 800:
			var v: float = sound.call((block * 800 + i) / 48000.0)
			frames.append(Vector2(v, v))
		senses.hear(frames, 48000.0)
	var out := senses.blowing
	senses.free()
	return out


func _meet() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_phone = PocketLink.new()
	_phone.me = "phone1"
	_game = PhoneLink.new()
	_game.only_to = ["127.0.0.1"]
	PhoneLink._current = _game
	tree.root.add_child(_phone)
	tree.root.add_child(_game)


func _part() -> void:
	_game.free()
	_phone.free()


## Turns both ends by hand for `seconds`, as the tests aren't drawn frame by frame.
func _turn(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		_game._process(0.02)
		OS.delay_msec(1)
		_phone._process(0.02)
		OS.delay_msec(1)
		t += 0.02


func test_it_asks_first_and_then_steers() -> void:
	var calls: Array = []
	GameState.reset()
	GameState.add_item("duck_hat")
	GameState.add_item("dry_sock")
	_meet()
	_phone.asked.connect(func(id: String, _called: String) -> void: calls.append(id))
	var given: Array = []
	_phone.given.connect(func(own: Array) -> void: given.assign(own))
	_phone.tilt = Vector2(0.8, -0.5)
	_turn(3.0)
	check(not calls.is_empty(), "the phone should have been called")
	check(_game.phone == "", "and say nothing until she has said yes")
	_phone.trust(calls[0])
	_turn(3.0)
	check(_game.phone == "phone1", "then it joins in")
	check(given == ["duck_hat"], "what he can wear goes across, and no socks: %s" % [given])
	check(not _phone.playing and not PhoneLink.here(), "nothing is asked of it outside a tilt game")
	GameState.add_item("bow_tie")
	_turn(1.0)
	check(given == ["bow_tie", "duck_hat"], "a new thing turns up by itself: %s" % [given])

	var tree := Engine.get_main_loop() as SceneTree
	var watch := CartridgeTilt.new()
	tree.root.add_child(watch)
	_turn(1.0)
	check(PhoneLink.here() and CartridgeTilt.present(), "the phone stands in for the cartridge")
	var lean := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	check(lean.x > 0.5 and lean.y < -0.2, "its tilt is the stick: %s" % lean)
	check(not Input.is_action_pressed("talk"), "no blow yet")
	_phone.blowing = true
	_turn(0.2)
	Input.flush_buffered_events()
	check(Input.is_action_pressed("talk"), "a blow is the talk button")
	watch.free()
	_turn(0.5)
	Input.flush_buffered_events()
	check(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "let go when the game ends")
	check(not Input.is_action_pressed("talk"), "and the blow too")
	_phone.set_process(false)
	for i in 120:
		_game._process(0.02)
	check(_game.phone == "", "a phone that goes quiet is gone")
	_part()
	GameState.reset()
