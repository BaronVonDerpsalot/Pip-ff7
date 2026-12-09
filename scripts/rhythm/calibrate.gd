extends RhythmStage
## Tap-along latency calibration. A steady click plays at 100 bpm; tap talk (A / Space / E) on each click,
## with your eyes closed if you can, since the sound is what counts. After a few taps, the median of how
## late you were becomes BeatClock.calibration, saved for every rhythm game (user://rhythm.cfg).
## Left and right nudge it by 5 ms; fart (X / Q) resets it to 0.

## Taps used for the median (the first WARMUP beats are ignored while the player finds the pulse).
const TAPS := 12
const WARMUP := 4
## Offsets drawn on the strip run from -RANGE to +RANGE seconds.
const RANGE := 0.25

var _errors: Array[float] = []
var _measured := false


func _ready() -> void:
	backdrop = load("res://assets/screens/marsh/marsh_willow_bg.jpg")
	backdrop_dim = 0.7
	show_score = false
	super()
	clock.use_song({
		"bpm": 100, "beats": 8,
		"tracks": [
			{"wave": "kick", "vol": 0.7, "notes": ChipSynth.notes_from("xxxxxxxx", 1.0)},
			{"wave": "pulse", "vol": 0.18, "notes": ChipSynth.notes_from("C...g...g...g...C...g...g...g...", 0.25, 5)},
		],
	})
	clock.start()


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if event.is_action_pressed("talk"):
		var b := clock.beat_now()
		if b < WARMUP - 0.5:
			return
		# How late the tap was against the click itself, with the current calibration taken back out.
		_errors.append((b - roundf(b)) * clock.seconds_per_beat() + BeatClock.calibration)
		if _errors.size() > TAPS:
			_errors.pop_front()
		if _errors.size() >= TAPS / 2:
			var sorted := _errors.duplicate()
			sorted.sort()
			BeatClock.save_calibration(sorted[sorted.size() / 2])
			_measured = true
	elif event.is_action_pressed("move_left"):
		BeatClock.save_calibration(BeatClock.calibration - 0.005)
	elif event.is_action_pressed("move_right"):
		BeatClock.save_calibration(BeatClock.calibration + 0.005)
	elif event.is_action_pressed("fart"):
		BeatClock.save_calibration(0.0)
		_errors.clear()
		_measured = false


func _draw() -> void:
	var centre := Vector2(960, 470)
	# The beat ball: swells on each click.
	var beat_pos := clock.beat_now()
	var phase := beat_pos - floorf(beat_pos)
	var r := 90.0 + 70.0 * pow(1.0 - phase, 3.0) if beat_pos >= 0.0 else 90.0
	draw_circle(centre, r + 10.0, Color(0, 0, 0, 0.4))
	draw_circle(centre, r, Color(1.0, 0.85, 0.4).lerp(Color(1, 1, 1), 1.0 - phase))
	text_at("Tap on the click. Listen, don't watch: the sound is what counts.", centre + Vector2(0, 210), 30, Color(1, 1, 1, 0.85), 6)
	# The strip of taps: where each landed, early on the left.
	var strip := Rect2(560, 720, 800, 60)
	draw_rect(strip, Color(0, 0, 0, 0.5))
	draw_line(Vector2(960, 705), Vector2(960, 795), Color(1, 1, 1, 0.8), 3.0)
	for i in _errors.size():
		var x := 960.0 + clampf(_errors[i] / RANGE, -1.0, 1.0) * 400.0
		var a := 0.35 + 0.65 * float(i + 1) / _errors.size()
		draw_line(Vector2(x, 725), Vector2(x, 775), Color(0.5, 0.9, 1.0, a), 6.0)
	var cal := BeatClock.calibration
	var cx := 960.0 + clampf(cal / RANGE, -1.0, 1.0) * 400.0
	draw_colored_polygon(PackedVector2Array([Vector2(cx, 800), Vector2(cx - 14, 826), Vector2(cx + 14, 826)]), Color(1, 0.85, 0.3))
	text_at("early", Vector2(600, 690), 26, Color(1, 1, 1, 0.7), 5)
	text_at("late", Vector2(1320, 690), 26, Color(1, 1, 1, 0.7), 5)
	var line := "Offset: %+d ms" % roundi(cal * 1000.0)
	if not _measured:
		line += "   (tap %d more)" % maxi(0, TAPS / 2 - _errors.size())
	text_at(line, Vector2(960, 880), 48, Color(1, 0.95, 0.7))
	draw_hud("Tap-along calibration", "A / Space: tap    Left / Right: nudge 5 ms    X / Q: reset")
