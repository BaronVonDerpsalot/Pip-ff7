extends SmokeTest
## Keep the band awake (THE-262) from the first card to the last: a set nobody helps with is lost, one the autopilot
## plays is won, both can be played on from, and a fart let go behind the pause menu still goes off.

const SCENE := "res://scenes/minigames/band_awake.tscn"
const STEP := 1.0 / 30.0

var _arena: MinigameArena
var _band: NodOff3D


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_band = _arena.game
	await frames(2)


func _close() -> void:
	Input.action_release(&"fart")
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("band_awake_best")
	GameState.clear_flag("band_awake_done")


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


## Runs the set by hand, faster than real time, until it leaves "playing" or `seconds` of it have gone.
func _play_on(seconds: float) -> void:
	_band.set_process(false)
	var n := 0
	while _band.get("_state") == "playing" and n < seconds / STEP:
		_band.call("_process", STEP)
		n += 1
		if n % 60 == 0:
			await frames(1)
	_band.set_process(true)


func test_nobody_helps_then_retry() -> void:
	await _open()
	check(_band.get("_state") == "idle", "it opens on the first card")
	await _press(&"talk")
	check(_band.get("_state") == "playing", "talk starts the set")
	await _play_on(60.0)
	check(_band.get("_state") == "over", "a band left to sleep loses the crowd")
	check(not GameState.get_flag("band_awake_done", false), "and that isn't a win")
	await _press(&"talk")
	check(_band.get("_state") == "playing" and _band.get("_crowd") > 0.5, "talk goes again with the crowd back")
	await _close()


func test_win_then_encore() -> void:
	await _open()
	_band.set("autopilot", true)
	await _press(&"talk")
	await _play_on(120.0)
	check(_band.get("_state") == "won", "keeping them awake wins the set")
	check(GameState.get_flag("band_awake_done", false), "the win is flagged")
	check(GameState.get_flag("band_awake_best", 0) > 30, "the best is kept")
	await _press(&"talk")
	check(_band.get("_state") == "playing" and _band.get("_encore"), "talk plays an encore")
	_band.set("autopilot", false)
	await _play_on(90.0)
	check(_band.get("_state") == "over", "the encore ends when the crowd has gone")
	await _press(&"talk")
	check(_band.get("_state") == "playing" and not _band.get("_encore"), "and a new set follows")
	await _close()


func test_farts_reach_and_release() -> void:
	await _open()
	await _press(&"talk")
	_band.pip_at = _band.cast[1].at + Vector3(1.4, 0, 1.8)
	var got: Array[int] = []
	for level: int in [FartMoves.Level.TOOT, FartMoves.Level.BLAST, FartMoves.Level.MEGA]:
		got.append(range(4).filter(func(k: int) -> bool: return _band.call("reaches", level, k)).size())
	check(got == ([1, 2, 4] as Array[int]), "a toot gets one frog, a blast his neighbour too, a mega all: %s" % [got])
	Input.action_press(&"fart")
	_band.set("_charging", true)
	await frames(2)
	check(_band.get("_charging"), "holding charges")
	Input.action_release(&"fart")  # no event reaches the game, as when the pause menu takes it
	await frames(2)
	check(not _band.get("_charging"), "letting go unseen still lets go")
	await _close()
