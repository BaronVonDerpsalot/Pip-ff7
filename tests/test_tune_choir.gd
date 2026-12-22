extends SmokeTest
## The frog choir (THE-275) from the first card to the last: a set nobody helps with is lost, one the autopilot
## plays is won, both can be played on from, and a fart let go behind the pause menu still goes off.

const SCENE := "res://scenes/minigames/tune_choir.tscn"
const STEP := 1.0 / 30.0

var _arena: MinigameArena
var _choir: NodOff3D


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_choir = _arena.game
	await frames(2)


func _close() -> void:
	Input.action_release(&"fart")
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("tune_choir_best")
	GameState.clear_flag("tune_choir_done")


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


## Runs the set by hand, faster than real time, until it leaves "playing" or `seconds` of it have gone.
func _play_on(seconds: float) -> void:
	_choir.set_process(false)
	var n := 0
	while _choir.get("_state") == "playing" and n < seconds / STEP:
		_choir.call("_process", STEP)
		n += 1
		if n % 60 == 0:
			await frames(1)
	_choir.set_process(true)


func test_nobody_helps_then_retry() -> void:
	await _open()
	check(_choir.get("_state") == "idle", "it opens on the first card")
	await _press(&"talk")
	check(_choir.get("_state") == "playing", "talk starts the set")
	await _play_on(60.0)
	check(_choir.get("_state") == "over", "a choir left to sleep loses the crowd")
	check(not GameState.get_flag("tune_choir_done", false), "and that isn't a win")
	await _press(&"talk")
	check(_choir.get("_state") == "playing" and _choir.get("_crowd") > 0.5, "talk goes again with the crowd back")
	await _close()


func test_win_then_encore() -> void:
	await _open()
	_choir.set("autopilot", true)
	await _press(&"talk")
	await _play_on(130.0)
	check(_choir.get("_state") == "won", "keeping them awake wins the set")
	check(GameState.get_flag("tune_choir_done", false), "the win is flagged")
	check(GameState.get_flag("tune_choir_best", 0) > 30, "the best is kept")
	await _press(&"talk")
	check(_choir.get("_state") == "playing" and _choir.get("_encore"), "talk plays an encore")
	_choir.set("autopilot", false)
	await _play_on(90.0)
	check(_choir.get("_state") == "over", "the encore ends when the crowd has gone")
	await _press(&"talk")
	check(_choir.get("_state") == "playing" and not _choir.get("_encore"), "and a new set follows")
	await _close()


func test_farts_reach_and_release() -> void:
	await _open()
	await _press(&"talk")
	var got: Array[int] = []
	for level: int in [FartMoves.Level.TOOT, FartMoves.Level.BLAST, FartMoves.Level.MEGA]:
		got.append(range(3).filter(func(k: int) -> bool: return _choir.call("reaches", level, k)).size())
	check(got == ([0, 0, 0] as Array[int]), "from the middle nobody hears, whatever the size: %s" % [got])
	var awake: Array = _choir.awake
	for size: int in [FartMoves.Level.TOOT, FartMoves.Level.MEGA]:
		awake[0] = 0.2
		_choir.call("_hit", size, 0)
		check(awake[0] < 0.5 if size == FartMoves.Level.TOOT else awake[0] > 0.9, "the low frog only wakes properly to the longest hold: %.1f" % awake[0])
	Input.action_press(&"fart")
	_choir.set("_charging", true)
	await frames(2)
	check(_choir.get("_charging"), "holding charges")
	Input.action_release(&"fart")  # no event reaches the game, as when the pause menu takes it
	await frames(2)
	check(not _choir.get("_charging"), "letting go unseen still lets go")
	await _close()


func test_woken_frog_comes_back_in_tune() -> void:
	await _open()
	await _press(&"talk")
	var awake: Array = _choir.get("awake")
	awake[0] = 0.3
	awake[1] = 1.0
	await frames(3)
	var players: Array = _choir.get("_players")
	check(players[0].pitch_scale < 0.99 and players[1].pitch_scale == 1.0, "a nodding frog goes flat and the others don't")
	_choir.call("_hit", FartMoves.Level.MEGA, 0)
	check(players[0].pitch_scale == 1.0, "waking him puts him back in tune")
	await _close()
