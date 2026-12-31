extends SmokeTest
## The heist (THE-415): the autopilot gets from the laundry to the letters uncaught, one room at a time, and the dance is fair.

const SCENE := "res://scenes/grey/cypress_heist.tscn"
const STEP := 1.0 / 30.0

var _arena: MinigameArena
var _game: SneakHeist


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakHeist
	await frames(2)
	_game._talk()


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("cypress_heist_done")


## Steps the game by hand till he leaves room `n` by its door, and says how long it took. He comes in as the last room left him.
func _room(n: int, most: float) -> float:
	check(_game.level == n, "he is in room %d, not %d" % [n, _game.level])
	_game.carried_down = 0
	_game.set_process(false)
	var t := 0.0
	while t < most and not _game._busy and _game._state == "playing":
		_game._process(STEP)
		t += STEP
		if int(t / STEP) % 60 == 0 or _game._slipping:
			await get_tree().create_timer(STEP).timeout
	_game.set_process(true)
	check(_game.carried_down == 0 and t < most, "%s can be done uncaught: %.0f s, stop %d, at %s, ring %.2f" % [_game._spec.name, t, _game._bot_i, _game.pip_at, _game.seen])
	print("heist: %s, %.0f s" % [_game._spec.name, t])
	for i in 200:
		if not _game._busy:
			break
		await get_tree().create_timer(0.03).timeout
	return t


func test_every_room() -> void:
	await _open()
	_game.autopilot = true
	for n in SneakHeistRooms.PLACES.size():
		await _room(n, 120.0)
	check(_game._state == "won" and _game.letters, "and he has the letters")
	await _close()


## Without a cap he can't stroll through the gallery's far door.
func test_the_door_needs_something() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.GALLERY, false)
	_game.set_process(false)
	_game.guards.assign([_game.guards[2]])
	_game.pip_at = Vector3(9.0, 0, 3.4)
	var way := PackedVector2Array([Vector2(22.4, 3.4)])
	check(not _game.dash_works(way, 1.0), "as himself he can't run past the one at the study door")
	_game.capped = true
	check(_game.dash_works(way), "a maid walks past")
	await _close()


func test_the_dance() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.STUDY, false)
	_game.set_process(false)
	for x in range(-SneakHeistRooms.DANCE_HALF.x, SneakHeistRooms.DANCE_HALF.x + 1):
		for y in range(-SneakHeistRooms.DANCE_HALF.y, SneakHeistRooms.DANCE_HALF.y + 1):
			var t := Vector2i(x, y)
			if SneakWaltz.can_dance_on(t):
				check(SneakWaltz.way_to_desk(t) != Vector2i.ZERO, "there's a way to the desk from %s" % t)
	_game.capped = true
	_game.pip_at = Vector3(1.0, 0, 0.6)
	_game._process(STEP)
	check(_game.dance != null, "a maid who comes near is asked to dance")
	var d := _game.dance
	d._t = 6.0 * SneakWaltz.BEAT
	d._calls[6] = Vector2i.LEFT
	_game.seen = 0.5
	d.press(Vector2i.LEFT)
	check(_game.seen < 0.5 and d.toes == 0, "the right step on the beat is a good one")
	d._t = 7.0 * SneakWaltz.BEAT
	d._calls[7] = Vector2i.UP
	d.press(Vector2i.DOWN)
	check(d.toes == 1 and _game.seen > 0.5, "the wrong one is his toe")
	d._t = 8.0 * SneakWaltz.BEAT
	var from := d.tile
	d.press(Vector2i.DOWN)
	check(d.tile == from + Vector2i.DOWN, "on the gold beat Pip leads")
	d.tile = SneakHeistRooms.DESK + Vector2i.LEFT
	d.turn = SneakWaltz.TURNS.find(Vector2i.RIGHT)
	_game.seen = 0.0
	d.grab()
	check(not _game.letters and _game.seen > 0.0, "he sees a hand go to the desk")
	d.turn = SneakWaltz.TURNS.find(Vector2i.LEFT)
	d.grab()
	check(_game.letters and _game._state == "won", "but not behind his back")
	await _close()


## Doing nothing at all, he's found out in the end.
func test_standing_there() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.STUDY, false)
	_game.set_process(false)
	_game.capped = true
	_game.pip_at = Vector3(1.0, 0, 0.6)
	var t := 0.0
	while t < 40.0 and _game.carried_down == 0:
		_game._process(STEP)
		t += STEP
	check(_game.carried_down == 1 and t > 8.0, "standing on his feet all night gets him caught: %.0f s" % t)
	await _close()


func test_the_last_cup() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.STUDY, false)
	var g: Dictionary = _game.guards[0].duplicate()
	g.who = ""
	g.cross = false
	_game.capped = true
	_game.cups = 0
	check(not _game._fooled(g, g.at), "with an empty tray, close up, he is seen")
	g.ta = _game._time + SneakHeist.TA_SECONDS
	check(_game._fooled(g, g.at), "but not by whoever has just had the last cup")
	await _close()


func test_rolling_between_arrows() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.STUDY, false)
	var dance := SneakWaltz.new(_game)
	Input.action_press("move_left")
	dance._read_pushes()
	Input.action_press("move_up")
	dance._read_pushes()
	check(dance._held == [Vector2i.LEFT, Vector2i.UP], "both are held: %s" % [dance._held])
	Input.action_release("move_left")
	dance._read_pushes()
	check(dance._held == [Vector2i.UP], "and letting the first go leaves the second: %s" % [dance._held])
	Input.action_release("move_up")
	dance.stop()
	await _close()


func test_a_second_press_keeps_the_ending() -> void:
	await _open()
	_game.open_level(SneakHeistRooms.STUDY, false)
	_game.dance = SneakWaltz.new(_game)
	_game.got_letters()
	_game._talk()
	check(_game._state == "won", "a press straight after the letters skipped the ending")
	_game._clock += SneakHeist.WON_HOLD + 0.01   # exactly the hold can come out a hair short of it, in floats
	_game._talk()
	check(_game._state != "won", "and a later one starts again")
	await _close()
