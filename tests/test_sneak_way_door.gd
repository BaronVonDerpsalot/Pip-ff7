extends SmokeTest
## The break-in (THE-407): the autopilot gets in by the door and to the study uncaught.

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


func test_in_by_the_door() -> void:
	await _open()
	print("break-in: door, %.0f s" % await _through("door", 150.0))
	await _close()
