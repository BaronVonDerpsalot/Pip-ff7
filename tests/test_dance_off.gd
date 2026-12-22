extends SmokeTest
## The dance-off from the first card to the last: a set nobody dances is lost, a perfect one is won, both can be
## played on from, mashing every direction doesn't win, and one push of the stick is one press.

const SCENE := "res://scenes/rhythm/dance_off.tscn"
const STEP := 1.0 / 30.0

var _arena: MinigameArena
var _dance: RhythmStage3D


## A clock moved by hand, so a set can be run faster than real time.
class HandClock extends BeatClock:
	var at := 0.0

	func audio_time() -> float:
		return at

	func start() -> void:
		at = -lead_in
		running = true


func _open() -> void:
	_arena = (load(SCENE) as PackedScene).instantiate()
	add_child(_arena)
	_dance = _arena.game
	_dance.set("_real_tune", false)  # or it would look for its place in a song that isn't playing
	_dance.set("_level", 1)
	_dance.set_process(false)
	(_dance.get("clock") as BeatClock).stop()
	var hand := HandClock.new()
	hand.bpm = 110.0
	_dance.add_child(hand)
	hand.running = true
	hand.set_process(false)
	hand.at = BeatClock.calibration
	_dance.set("clock", hand)
	_dance.set("_last", 0.0)
	await frames(2)


func _close() -> void:
	_arena.queue_free()
	await frames(2)
	GameState.clear_flag("dance_off_best")
	GameState.clear_flag("dance_off_done")
	GameState.clear_flag("dance_off_level")
	GameState.clear_flag("dance_off_best_easy")
	GameState.clear_flag("dance_off_best_hard")


func _tap(action: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		_dance.call("_unhandled_input", e)


## Runs the set until it leaves "playing" or `seconds` have gone. `each` is called every step.
func _play_on(seconds: float, each := Callable()) -> void:
	var hand: HandClock = _dance.get("clock")
	var n := 0
	while _dance.get("_state") == "playing" and n < seconds / STEP:
		hand.at += STEP
		if each.is_valid():
			each.call(n)
		_dance.call("_process", STEP)
		n += 1
		if n % 60 == 0:
			await frames(1)


func test_nobody_dances_then_retry() -> void:
	await _open()
	check(_dance.get("_state") == "idle", "it opens on the first card")
	_tap(&"talk")
	check(_dance.get("_state") == "playing", "talk starts the set")
	await _play_on(80.0)
	check(_dance.get("_state") == "over", "standing still loses the crowd")
	check(not GameState.get_flag("dance_off_done", false), "and that isn't a win")
	_tap(&"talk")
	check(_dance.get("_state") == "playing" and _dance.get("_crowd") == 0.5, "talk goes again with the crowd back")
	var wait: float = _dance.get("_start_beat") - (_dance.get("clock") as BeatClock).beat_now()
	check(wait >= 4.0 and wait <= 8.0, "within two bars, but never at once: %.1f beats" % wait)
	await _close()


func test_win_then_encore() -> void:
	await _open()
	_dance.set("autopilot", true)
	_tap(&"talk")
	await _play_on(80.0)
	check(_dance.get("_state") == "won", "dancing every move wins")
	check(GameState.get_flag("dance_off_done", false), "the win is flagged")
	check(GameState.get_flag("dance_off_best", 0) == _dance.get("score"), "the best is kept")
	check((_dance.get("_counts") as Dictionary)["miss"] == 0, "with nothing missed")
	_tap(&"talk")
	check(_dance.get("_state") == "playing" and _dance.get("_encore"), "talk plays an encore")
	await _play_on(120.0)
	check(_dance.get("_state") == "playing", "which goes on as long as he keeps dancing")
	check((_dance.get("_notes") as Array).size() < 100, "without piling up old notes")
	_dance.set("autopilot", false)
	await _play_on(60.0)
	check(_dance.get("_state") == "over", "and ends when he stops")
	_tap(&"talk")
	check(_dance.get("_state") == "playing" and not _dance.get("_encore"), "then a new set follows")
	await _close()


func test_mashing_does_not_win() -> void:
	await _open()
	_tap(&"talk")
	await _play_on(80.0, func(n: int) -> void:
		if n % 4 == 0:
			for action: StringName in [&"move_left", &"move_down", &"move_up", &"move_right"]:
				_tap(action))
	check(_dance.get("_state") == "over", "hitting everything all the time loses")
	await _close()


func test_three_in_four_wins() -> void:
	await _open()
	_dance.set("autopilot", true)
	_tap(&"talk")
	var notes: Array = _dance.get("_notes")
	for i in notes.size():
		notes[i].danced = i % 4 == 0  # the autopilot leaves these
	await _play_on(80.0)
	check(_dance.get("_state") == "won", "three moves in four is enough")
	await _close()


func test_one_push_is_one_press() -> void:
	await _open()
	_tap(&"talk")
	var presses: Array[int] = []
	var flash: Array = _dance.get("_lane_flash")
	for push: Array in [[JOY_AXIS_LEFT_X, -0.4], [JOY_AXIS_LEFT_X, -0.7], [JOY_AXIS_LEFT_X, -0.9], [JOY_AXIS_LEFT_Y, 0.5],
			[JOY_AXIS_LEFT_X, -1.0], [JOY_AXIS_LEFT_X, 0.0], [JOY_AXIS_LEFT_Y, 0.0], [JOY_AXIS_LEFT_X, -1.0],
			[JOY_AXIS_LEFT_X, 1.0], [JOY_AXIS_LEFT_X, 0.0], [JOY_AXIS_LEFT_Y, -0.9]]:
		var e := InputEventJoypadMotion.new()
		e.axis = push[0]
		e.axis_value = push[1]
		_dance.call("_unhandled_input", e)
		for k in 4:
			if flash[k] > 0.0:
				presses.append(k)
				flash[k] = 0.0
	check(presses == ([0, 0, 3, 2] as Array[int]), "left, left, right, up: %s" % [presses])
	await _close()


func test_coming_back_from_a_pause_is_forgiven() -> void:
	await _open()
	_tap(&"talk")
	var hand: HandClock = _dance.get("clock")
	hand.at += (_dance.get("_start_beat") - hand.beat_now() - 0.5) * hand.seconds_per_beat()
	get_tree().paused = true
	get_tree().paused = false
	var notes: Array = _dance.get("_notes")
	check(notes[0].state == "skip" and notes[1].state == "", "the arrow already on top of him doesn't count, the next does")
	await _close()


func test_levels() -> void:
	await _open()
	_tap(&"move_left")
	check(_dance.get("_state") == "idle" and _dance.get("_level") == 0, "left on the first card picks Easy")
	_tap(&"talk")
	var easy: int = (_dance.get("_notes") as Array).size()
	await _close()
	await _open()
	_tap(&"move_right")
	check(_dance.get("_level") == 2, "right picks Hard")
	_tap(&"talk")
	var hard: int = (_dance.get("_notes") as Array).size()
	check(hard > easy * 2, "with many more steps: %d against %d" % [hard, easy])
	_dance.set("autopilot", true)
	await _play_on(80.0)
	check(_dance.get("_state") == "won" and GameState.get_flag("dance_off_best_hard", 0) > 0, "Hard can be won, and keeps its own best")
	await _close()
