extends SmokeTest
## The lullaby tiptoe from the first card to the last: a clean crossing wins, slips wake the Organ and send Pip back
## to his last stone only, standing still loses once the lullaby ends, and both cards play again.

const SCENE := "res://scenes/rhythm/lullaby.tscn"

var _arena: MinigameArena
var _game: Node
var _was_easy := false


func _open() -> void:
	_was_easy = MinigameAssist.easy()
	MinigameAssist.set_easy(false, get_tree())
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_game = _arena.game
	_game.set_process(false)  # the tests say what beat it is
	await frames(2)
	_to(0.0)


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	MinigameAssist.set_easy(_was_easy, get_tree())
	GameState.clear_flag("lullaby_done")
	GameState.clear_flag("lullaby_best")


## Moves the tune to beat `b`, and the game a beat's worth of time with it.
func _to(b: float) -> void:
	_game.set("_set_beat", b)
	_game.call("_process", 0.8)


func _press() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = &"talk"
		e.pressed = down
		Input.parse_input_event(e)
		await frames(1)


func _start() -> int:
	await _press()
	check(_game.get("_state") == "playing", "talk starts the crossing")
	return _game.get("_origin")


func test_clean_crossing_then_again() -> void:
	await _open()
	check(_game.get("_state") == "idle", "it opens on the first card")
	var n := await _start()
	var beats := 0
	while _game.get("_state") == "playing" and beats < 100:
		_to(n + beats + 0.02)
		if _game.call("_kind", n + beats) == "s":
			await _press()
		beats += 1
	check(_game.get("_state") == "won", "a tap on every footprint crosses")
	check(beats < 60, "with plenty of lullaby over: %d beats" % beats)
	check(_game.get("_slips") == 0, "and no slips")
	check(GameState.get_flag("lullaby_done", false) and GameState.get_flag("lullaby_best", 0) > 30, "the win and the best are kept")
	_to(n + beats + 4.0)
	n = await _start()
	check(_game.get("_steps") == 0 and n > beats, "talk goes again from the start")
	await _close()


func test_slips_wake_him_and_keep_the_stone() -> void:
	await _open()
	var n := await _start()
	while _game.get("_steps") < 14:
		_to(n)
		if _game.call("_kind", n) == "s":
			await _press()
			await _press()  # a bounce costs nothing
		n += 1
	check(_game.get("_strikes") == 0, "tapping twice on one beat isn't a slip")
	while _game.call("_kind", n) != "z":
		n += 1
	_to(n)
	await _press()
	check(_game.get("_strikes") == 1 and _game.get("_steps") == 14, "a tap on a snore opens an eye")
	_to(n + 1.3)
	await _press()
	check(_game.get("_strikes") == 2, "so does one off the beat")
	_to(n + 2.3)
	await _press()
	check(_game.call("_roaring") and _game.get("_steps") == 12, "the third wakes him, back to the last stone")
	_to(n + 3.0)
	await _press()
	check(_game.get("_strikes") == 0 and _game.get("_steps") == 12, "taps do nothing while he roars")
	_to(n + 7.0)
	check(not _game.call("_roaring") and _game.get("_state") == "playing", "then he settles and Pip carries on")
	await _close()


func test_standing_still_is_safe_until_the_song_ends() -> void:
	await _open()
	var n := await _start()
	_to(n + 119.0)
	check(_game.get("_state") == "playing" and _game.get("_strikes") == 0, "standing still never wakes him")
	MinigameAssist.set_easy(true, get_tree())
	_to(n + 121.0)
	check(_game.get("_state") == "playing", "easy mode sings for longer")
	check(_game.call("strikes_allowed") == 5, "and forgives more")
	MinigameAssist.set_easy(false, get_tree())
	_to(n + 121.5)
	check(_game.get("_state") == "over", "the end of the lullaby loses")
	check(not GameState.get_flag("lullaby_done", false), "and that isn't a win")
	await _press()
	_to(n + 122.5)
	await _press()
	check(_game.get("_state") == "playing" and _game.call("lullaby_left") > 0.95, "talk tries again with a new lullaby")
	await _close()
