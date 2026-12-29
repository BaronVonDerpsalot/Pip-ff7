extends SmokeTest
## The break-in (THE-407): the autopilot gets in by the drain, and the lid from the study is a way back.

const SCENE := "res://scenes/grey/cypress_break_in.tscn"


var _arena: MinigameArena
var _game: SneakHouse


func _open(place := SneakRooms.BANK) -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game as SneakHouse
	await frames(2)
	_game._talk()
	_game.open_level(place, false)


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("cypress_break_in_done")


## Lets the autopilot loose, faster than real time but for fades and flying pebbles, and says how long it took (INF: it didn't).
func test_in_by_the_drain() -> void:
	await _open()
	_game.bot_way = "drain"
	(_game as SneakHouse).autopilot = true
	Engine.time_scale = 4.0
	while _game._time < 150.0 and _game.level != SneakRooms.STUDY and _game.carried_down == 0:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check(_game.level == SneakRooms.STUDY and _game.carried_down == 0, "by the drain he gets to the study: %s, stop %d, at %s" % [_game._spec.name, _game._bot_i, _game.pip_at])
	print("break-in: drain, %.0f s" % _game._time)
	await _close()


func _through(way: String, seconds: float) -> float:
	_game.bot_way = way
	_game.autopilot = true
	Engine.time_scale = 4.0
	var t := 0.0
	while t < seconds and _game._state == "playing" and _game.carried_down == 0:
		await get_tree().process_frame
		t = _game._time
	Engine.time_scale = 1.0
	var where := "in %s, stop %d, at %s" % [_game._spec.name, _game._bot_i, _game.pip_at]
	check(_game._state == "won" and _game.carried_down == 0, "by the %s he gets to the study uncaught: %.0f s, %s" % [way, t, where])
	return t


func test_the_lid_is_a_way_back() -> void:
	await _open(SneakRooms.DRAIN)
	_game.pip_at = Vector3(-10.0, 0, 0.2)
	_game._use()
	check(not _game._busy, "from below the study's lid is stuck")
	_game.opened[SneakRooms.DRAIN] = true
	_game._use()
	check(_game._busy, "and once opened from above it isn't")
	await get_tree().create_timer(0.8).timeout
	check(_game.level == SneakRooms.STUDY, "it comes up in the study")
	print("break-in: short way, %.0f s" % await _through("short", 90.0))
	await _close()
