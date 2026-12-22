extends RhythmStage
## The lullaby tiptoe (throwaway rhythm prototype, Later: Minigames). A huge grumpy beast sleeps across the
## boardwalk. Tap talk (A / Space) on the beat and Pip creeps one step past; holding still is always safe.
## A tap off the beat, or on a beat where the beast snores (marked "Zz" on the footprint path), opens one eye.
## Three and it wakes with a roar and Pip scurries back to the start. Eyes slowly close again after good steps.
## The pad's A button has no pressure, so "tap softly" is about timing only.

const STEPS_TO_CROSS := 20
const START_X := 220.0
const END_X := 1720.0
const GROUND_Y := 950.0
## Good steps needed for one opened eye to drift shut again.
const CALM_STEPS := 4
## Strikes that wake the beast, and in easy mode.
const STRIKES := 3
const EASY_STRIKES := 5
## One character per beat, repeating: "s" is a beat to step on, "z" a snore beat to hold still on.
const PATTERN := "sss.ssz.sssz.ss.szs.sszz"

var _strikes := 0
var _steps := 0
var _calm := 0
var _pip: AnimatedSprite2D
var _won := false
var _roar_until := -100.0
var _tapped_beat := -1
var _breath := 0.0


func _ready() -> void:
	backdrop = load("res://assets/screens/boardwalk/boardwalk_bg.jpg")
	backdrop_dim = 0.62  # it's night-ish for a lullaby
	super()
	_pip = AnimatedSprite2D.new()
	_pip.sprite_frames = load("res://assets/pip/pip_frames.tres")
	_pip.offset = Vector2(0, -117)
	_pip.scale = Vector2(1.0, 1.0)
	_pip.position = Vector2(START_X, GROUND_Y)
	_pip.animation = &"creep_right"
	_pip.speed_scale = 0.0
	# Pip draws over the beast, which sleeps a little further back.
	add_child(_pip)
	play_music({
		"bpm": 76, "beats": 24,
		"tracks": [
			{"wave": "tri", "vol": 0.35, "notes": ChipSynth.notes_from("e-g-a-g-e-d-c---d-e-d---e-g-a-g-e-d-c---b-c-----", 0.5, 5)},
			{"wave": "tri", "vol": 0.3, "notes": ChipSynth.notes_from("c.g.e.g.c.g.e.g.g.b.d.b.c.g.e.g.c.g.e.g.g.b.c.g.", 0.5, 3)},
			{"wave": "hat", "vol": 0.06, "notes": ChipSynth.notes_from("xxxxxxxxxxxxxxxxxxxxxxxx", 1.0)},
		],
	})


## What the beast wants on beat n: "s" step, "z" snore (hold still), "." nothing in particular (resting is fine).
func _kind(n: int) -> String:
	if n < 4:
		return "."
	return PATTERN[(n - 4) % PATTERN.length()]


func _on_beat(n: int) -> void:
	super(n)
	if _kind(n) == "z":
		popup("Zzz", Vector2(1400, 330), Color(0.8, 0.85, 1.0))


func _process(delta: float) -> void:
	super(delta)
	_breath += delta
	if not _won and _pip.position.x >= END_X - 1.0:
		_won = true


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if not event.is_action_pressed("talk"):
		return
	if _won:
		get_tree().reload_current_scene()
		return
	var b := clock.beat_now()
	if b < _roar_until:
		return
	var n := roundi(b)
	var j := clock.judge(n)
	if j[0] == "miss" or n == _tapped_beat or _kind(n) == "z":
		_stir()
		return
	_tapped_beat = n
	show_judgement(j[0], _pip.position + Vector2(0, -260))
	_steps += 1
	_calm += 1
	if _calm >= CALM_STEPS and _strikes > 0:
		_strikes -= 1
		_calm = 0
	var tw := create_tween()
	_pip.frame = (_pip.frame + 3) % maxi(1, _pip.sprite_frames.get_frame_count(&"creep_right"))
	tw.tween_property(_pip, "position:x", lerpf(START_X, END_X, float(mini(_steps, STEPS_TO_CROSS)) / STEPS_TO_CROSS), 0.25).set_trans(Tween.TRANS_SINE)


## One eye opens; three and the beast wakes.
func _stir() -> void:
	_strikes += 1
	_calm = 0
	show_judgement("miss", _pip.position + Vector2(0, -260))
	if _strikes >= (EASY_STRIKES if MinigameAssist.easy() else STRIKES):
		_roar_until = clock.beat_now() + 4.0
		popup("ROAAAR!", Vector2(1150, 330), Color(1, 0.4, 0.3))
		shake(1.5)
		_strikes = 0
		_steps = 0
		var tw := create_tween()
		tw.tween_property(_pip, "position:x", START_X, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var b := clock.beat_now()
	var roaring := b < _roar_until
	# The beast: a great hairy lump, breathing with the music.
	var c := Vector2(1150, 570)  # back from the path, so Pip creeps past in front
	var breathe := 1.0 + 0.03 * sin(b * PI / 2.0)
	if roaring:
		breathe = 1.12
	_ellipse(c + Vector2(0, 150), Vector2(420, 50), Color(0, 0, 0, 0.35))
	_ellipse(c, Vector2(380 * breathe, 230 * breathe), Color(0.3, 0.22, 0.28))
	for i in 9:
		var a := PI + i * PI / 8.0
		var tuft := c + Vector2(cos(a) * 360 * breathe, sin(a) * 215 * breathe)
		draw_circle(tuft, 46, Color(0.34, 0.25, 0.31))
	_ellipse(c + Vector2(-240, -40), Vector2(70, 110), Color(0.36, 0.27, 0.33))  # an ear
	# Eyes: closed arcs, or open as strikes mount.
	for side in 2:
		var e := c + Vector2(-140 + side * 120, -40)
		var open := roaring or _strikes > side
		if open:
			draw_circle(e, 34, Color(1, 0.95, 0.6))
			draw_circle(e + Vector2(-8, 6), 16, Color(0.6, 0.05, 0.05) if roaring else Color(0.1, 0.05, 0.05))
			draw_line(e + Vector2(-38, -40), e + Vector2(30, -26), Color(0.15, 0.1, 0.12), 10.0)  # a cross brow
		else:
			draw_arc(e, 30, 0.2, PI - 0.2, 10, Color(0.12, 0.08, 0.1), 7.0)
	if roaring:
		_ellipse(c + Vector2(-70, 80), Vector2(110, 70), Color(0.3, 0.02, 0.05))
		for t in 5:
			var tx := -150.0 + t * 40.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(tx, 20), c + Vector2(tx + 30, 20), c + Vector2(tx + 15, 50)]), Color(1, 1, 0.9))
	else:
		draw_arc(c + Vector2(-80, 80), 50, 0.3, PI - 0.3, 12, Color(0.12, 0.08, 0.1), 6.0)
	# The footprint path: upcoming beats, the next one on the left.
	var base_y := 1005.0
	var now := floorf(b)
	for i in range(-1, 9):
		var n := int(now) + i
		if n < 0:
			continue
		var x := 300.0 + (n - b) * 150.0
		if x < 120.0 or x > 1800.0:
			continue
		var k := _kind(n)
		var near := 1.0 - clampf(absf(n - b), 0.0, 1.0)
		if k == "z":
			text_at("Zz", Vector2(x, base_y), 44, Color(0.7, 0.8, 1.0, 0.6 + 0.4 * near))
		else:
			var col := Color(1, 1, 1, 0.35 + 0.65 * near) if k == "s" else Color(1, 1, 1, 0.25)
			_ellipse(Vector2(x, base_y), Vector2(22 + 8 * near, 32 + 8 * near), col)
	draw_line(Vector2(300, base_y - 50), Vector2(300, base_y + 50), Color(1, 0.9, 0.5, 0.5 + 0.5 * pulse), 4.0)
	# Pip's progress and the beast's mood.
	text_at("Eyes open: %d / 3" % _strikes if not roaring else "It's awake! Back you go...", Vector2(1150, 240), 40,
		Color(1, 0.6, 0.5) if _strikes > 0 or roaring else Color(0.8, 0.9, 1.0))
	if b < 4.0 and not _won:
		text_at("Shh... tap on the beat to creep past. Never on a snore.", Vector2(960, 165), 36, Color(1, 0.95, 0.8))
	if _won:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.5))
		text_at("Pip made it past!", Vector2(960, 420), 84, Color(1, 0.9, 0.5))
		text_at(tally(), Vector2(960, 540), 36, Color(1, 1, 1, 0.85))
		text_at("A / Space: tiptoe again", Vector2(960, 640), 34, Color(1, 1, 1, 0.7))
	draw_hud("The lullaby tiptoe", "A / Space: creep one step on the beat")


func _ellipse(at: Vector2, radii: Vector2, colour: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(radii.x / radii.y, 1.0))
	draw_circle(Vector2.ZERO, radii.y, colour)
	draw_set_transform(Vector2.ZERO)
