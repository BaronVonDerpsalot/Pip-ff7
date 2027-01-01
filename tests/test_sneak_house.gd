extends SmokeTest
## The second sneak test, the break-in (THE-407): everywhere can be walked to, and the closet, box, whistle and pebble do what the
## card says. The ways through are in test_sneak_way_door.gd and test_sneak_way_drain.gd, apart so they can run side by side.

const SCENE := "res://scenes/grey/cypress_break_in.tscn"


var _arena: MinigameArena
var _game: SneakHouse


func _open(place := SneakRooms.BANK) -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakHouse
	await frames(2)
	_game._talk()
	_game.open_level(place)


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("cypress_break_in_done")


## Lets the autopilot loose, faster than real time but for fades and flying pebbles, and says how long it took (INF: it didn't).
func test_layouts() -> void:
	await _open()
	for n in SneakRooms.PLACES.size():
		_game.open_level(n)
		var from := _game.pip_at
		var spots: Array = (_game._spec.loot as Array).duplicate()
		for x: Dictionary in _game._spec.doors + _game._spec.hatches:
			spots.append(x.at)
		if _game._spec.has("goal"):
			spots.append(_game._spec.goal)
		for p: Array in spots:
			var way := _game.route(from, Vector3(p[0], 0, p[1]))
			check(not way.is_empty() and way[-1].distance_to(Vector2(p[0], p[1])) < 0.75, "%s: he can walk to %s" % [_game._spec.name, p])
		for x: Dictionary in _game._spec.doors + _game._spec.hatches:
			_game.open_level(x.to)
			check(_game.can_stand(x.land[0], x.land[1]), "%s: he lands on the floor at %s" % [_game._spec.name, x.land])
			for d: Dictionary in _game._spec.doors:
				check(Vector2(d.at[0] - x.land[0], d.at[1] - x.land[1]).length() > 0.9, "and not in a doorway: %s" % [x.land])
			_game.open_level(n)
	await _close()


func test_closet_and_box() -> void:
	await _open(SneakRooms.KITCHEN)
	_game.set_process(false)
	var lights: Array[Dictionary] = []
	var who: Array[Dictionary] = [_game.guards[0]]
	who[0].at = Vector3(-3.0, 0, -2.0)
	who[0].yaw = PI
	_game.pip_at = Vector3(-3.0, 0, -4.0)
	check(_game.sight_of(_game.pip_at, lights, who) > 0.0, "in front of the closet he is seen")
	_game._use()
	check(_game.closet == 0 and _game.sight_of(_game.pip_at, lights, who) == 0.0, "in it he isn't")
	_game._use()
	_game.boxed = true
	_game._still = 0.0
	check(_game.sight_of(_game.pip_at, lights, who) > 0.0, "a box on the move is seen")
	_game._still = 1.0
	check(_game.sight_of(_game.pip_at, lights, who) == 0.0, "a box that stands still is a box")
	_game.seen = 0.5
	_game._wonder()
	check(who[0].state == "hear" and who[0].what == "box" and _game.box_looks == 1, "one that moved gets looked at")
	_game.box_looks = SneakHouse.BOX_WISE
	who[0].state = "look"
	who[0].t = 2.0
	_game._wonder()
	check(_game.carried_down == 1, "and in the end they lift it")
	_game.set_process(true)
	for i in 200:
		await get_tree().create_timer(0.05).timeout
		if not _game._busy:
			break
	check(_game.in_cell and not _game.boxed and _game._spec.name == SneakRooms.CELL.name, "caught, he is in the coal cellar without it")
	await _close()


## The way out through the floor: only while the one outside is busy.
func test_the_grating() -> void:
	await _open(SneakRooms.STUDY)
	_game.opened[SneakRooms.DRAIN] = true
	_game._carrier.visible = true
	_game._busy = true
	await _game._lock_in()
	_game.set_process(false)
	_game.pip_at = Vector3(SneakRooms.CELL.grate[0] + 0.3, 0, SneakRooms.CELL.grate[1])
	check(_game.beside().get("what", "") == "grate", "he can get at the grating")
	_game._use()
	check(_game.in_cell and not _game._busy and _game.guards[0].state == "hear", "with somebody listening it only brings them in")
	_game.guards[0].state = "beat"
	_game.noise(Vector3(6.5, 0, 0), SneakTest.PEBBLE_REACH, _game.lights, _game.guards, "pebble")
	check(_game.guards[0].state == "hear", "a pebble through the bars gets their attention")
	_game.set_process(true)
	_game._use()
	for i in 100:
		if not _game.in_cell and not _game._busy:
			break
		await get_tree().create_timer(0.03).timeout
	check(not _game.in_cell and _game.level == SneakRooms.STUDY and _game.opened.has(SneakRooms.DRAIN), "and he comes up in the room he was caught in")
	await _close()


func test_whistle_and_pebble() -> void:
	await _open(SneakRooms.KITCHEN)
	_game._safe = 60.0
	_game.pip_at = Vector3(3.0, 0, -3.0)
	_game.guards[0].at = Vector3(-5.0, 0, 1.9)
	for action: StringName in [SneakTest.WHISTLE, SneakTest.PEBBLE]:
		for down: bool in [true, false]:
			var e := InputEventAction.new()
			e.action = action
			e.pressed = down
			Input.parse_input_event(e)
			await get_tree().create_timer(0.3).timeout
		if action == SneakTest.WHISTLE:
			check(_game.guards[1].what == "whistle" and _game.guards[0].get("what", "") != "whistle", "a whistle brings the nearest one only")
	await get_tree().create_timer(0.6).timeout
	check(_game.pebbles == SneakTest.PEBBLES - 1 and _game.guards[1].what == "pebble", "a pebble is heard where it lands")
	await _close()
