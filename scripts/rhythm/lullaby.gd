extends RhythmStage
## The lullaby tiptoe. The Bog Organ sleeps in its pond while the lullaby plays, and Pip creeps along the bank in
## front of it. Tap talk as a footprint reaches the gold ring and he takes one step. On a "Zz" the Organ snores, and
## between its own notes it hears everything: hold still. A tap off the beat, or on a snore, opens one of its eyes;
## enough of them (STRIKES) and it wakes with a roar and Pip scurries back to the last stepping stone. Open eyes
## drift shut again after a few good steps.
## Standing still is always safe, but the lullaby doesn't last for ever: Pip wins by reaching the far side before it
## ends, and loses if it runs out. Snores come thicker in each of the three stretches between the stones.
## Started by the firefly at the pond (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: talk steps, starts and plays again; ui_cancel leaves from the cards (held, it leaves at any time:
## MinigameLink).

const BACKDROP := preload("res://assets/screens/h1_hyp_pond_edge_night_01/h1_hyp_pond_edge_night_01_bg.jpg")
const SNORE_SOUND := preload("res://assets/pip/snore.wav")
const NIGHT := Color(0.36, 0.42, 0.68)
const INK := Color(0.16, 0.1, 0.09)
const GOLD := Color(1.0, 0.85, 0.4)

## The crossing: three stretches of this many steps, with a stepping stone at the end of each.
const STRETCH := 12
const STRETCHES := 3
const STEPS_TO_CROSS := STRETCH * STRETCHES
const START_X := 200.0
const END_X := 1720.0
const PIP_Y := 925.0
## One bar per stretch, repeating, a character per beat: "s" is a beat to step on, "z" a snore to hold still on.
const PATTERNS := ["sssssssz", "ssszsszz", "sszszssz"]
## Good steps needed for one opened eye to drift shut again.
const CALM_STEPS := 4
## Slips that wake the Organ, and in easy mode.
const STRIKES := 3
const EASY_STRIKES := 5
## Beats the lullaby lasts, and how much longer in easy mode. A clean crossing takes about 55.
const SONG_BEATS := 120
const EASY_SONG := 1.5
## Beats the Organ roars for, while Pip runs back and taps do nothing.
const ROAR_BEATS := 4.0
## Where the Organ sits in the pond.
const ORGAN_FEET := Vector2(960, 835)
const ORGAN_PIXELS := 185.0
## Its eyes on the screen as it lies, the near one first, over the ones painted shut on the model.
const EYES := [{"at": Vector2(853, 679), "size": Vector2(28, 25)}, {"at": Vector2(938, 664), "size": Vector2(10, 17)}]
## The beat lane: where the ring is, how far apart beats are, and how many are shown ahead.
const LANE_Y := 1010.0
const RING_X := 420.0
const BEAT_GAP := 150.0
const AHEAD := 8
const LANE_END := 1620.0

const DONE_FLAG := "lullaby_done"
## The most lullaby ever left over after a crossing, in whole seconds, kept in the save.
const BEST_FLAG := "lullaby_best"

## Plays itself (for probes and pictures): a step on every footprint.
@export var autopilot := false

## idle (the first card), playing, won, over, leaving
var _state := "idle"
var _strikes := 0
var _steps := 0
var _calm := 0
var _slips := 0            # in the whole crossing
var _wakings := 0
var _best := 0
var _left := 0             # seconds of lullaby left when he made it
var _chart := ""           # what each beat asks for, from `_origin` on; grows as it is needed
var _origin := 0           # the beat the crossing starts on
var _b := 0.0              # the beat now; never runs backwards
var _last := -1            # the last whole beat acted on
var _acted := -1           # the last beat stepped or slipped on
var _roar_until := -100.0
## Tests set this to play without the clock: the beat it is.
var _set_beat := -1.0
var _clock := 0.0          # runs in every state
var _start_at := 0.0       # when the crossing began, by _clock
var _jolt := 0.0           # 1 as the Organ is disturbed, falling to 0
var _rear := 0.0           # 0 lying asleep, 1 swollen up awake
var _pad := false          # whether the player last touched a pad: prompts follow
var _message := ""
var _troupe: FrogTroupe
var _organ: KitCreature
var _live: PipLive3D
var _pip: Sprite2D
var _pip_to := START_X
var _step_sound: AudioStreamWAV
var _slip_sound: AudioStreamWAV
var _done_sound: AudioStreamWAV
var _big: Label
var _hint: Label


func _ready() -> void:
	super()
	font = UIStyle.menu_font()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()

	# On a layer of its own, a little oversized, so a roar's shake never shows an edge.
	var back := TextureRect.new()
	back.texture = BACKDROP
	back.size = Vector2(1920, 1080)
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.modulate = NIGHT
	var back_layer := CanvasLayer.new()
	back_layer.layer = -1
	back_layer.add_child(back)
	add_child(back_layer)

	_troupe = FrogTroupe.new()  # for its viewport and camera: there are no frogs tonight
	_troupe.area = Rect2(360, 60, 1200, 840)
	_troupe.pixels_per_pip = ORGAN_PIXELS
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true
	_troupe.sprite.modulate = Color(0.68, 0.72, 0.92)
	add_child(_troupe.sprite)
	# Only ever the sleeping model: the awake one is hypnotised, and that's for the finale to show.
	_organ = KitCreature.new()
	_organ.creature = "bog_organ_asleep"
	_organ.height = 2.5
	_organ.position = _troupe.to_world(ORGAN_FEET)
	_troupe.viewport.add_child(_organ)

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.scale = Vector2.ONE * 0.85
	_pip.offset = Vector2(0, -116)  # his feet on the line he walks
	_pip.position = Vector2(START_X, PIP_Y)
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 150)
	layer.add_child(_big)
	_hint = _make_label(36, 12)
	_hint.position = Vector2(0, 246)
	layer.add_child(_hint)
	if DebugMenu.enabled():
		_add_skip_button(layer)

	_step_sound = ChipSynth.one_shot("tri", 43, 0.09, 0.5)
	_slip_sound = ChipSynth.one_shot("saw", 34, 0.3, 0.3)
	_done_sound = ChipSynth.one_shot("tri", 72, 0.5, 0.4)
	clock.player.bus = GameSettings.bus("Music")
	play_music({
		"bpm": 76, "beats": 24,
		"tracks": [
			{"wave": "tri", "vol": 0.35, "notes": ChipSynth.notes_from("e-g-a-g-e-d-c---d-e-d---e-g-a-g-e-d-c---b-c-----", 0.5, 5)},
			{"wave": "tri", "vol": 0.3, "notes": ChipSynth.notes_from("c.g.e.g.c.g.e.g.g.b.d.b.c.g.e.g.c.g.e.g.g.b.c.g.", 0.5, 3)},
			{"wave": "hat", "vol": 0.06, "notes": ChipSynth.notes_from("xxxxxxxxxxxxxxxxxxxxxxxx", 1.0)},
		],
	})
	_say("Tiptoe past the Bog Organ!")


func _begin() -> void:
	_state = "playing"
	_strikes = 0
	_steps = 0
	_calm = 0
	_slips = 0
	_wakings = 0
	_chart = ""
	_roar_until = -100.0
	_acted = -1
	_jolt = 0.0
	# In on the next bar of the tune that leaves time to read the first footprints.
	_origin = ceili((_b + 3.0) / 4.0) * 4
	_start_at = _clock
	_pip_to = START_X
	_pip.position.x = START_X
	_say("")


func _roaring() -> bool:
	return _state == "playing" and _b < _roar_until


func strikes_allowed() -> int:
	return EASY_STRIKES if MinigameAssist.easy() else STRIKES


func song_beats() -> float:
	return SONG_BEATS * (EASY_SONG if MinigameAssist.easy() else 1.0)


## How much of the lullaby is left, 1 to 0.
func lullaby_left() -> float:
	return clampf(1.0 - (_b - _origin) / song_beats(), 0.0, 1.0)


## What beat n asks for: "s" step, "z" snore (hold still), "" before the crossing starts. Written a bar at a time
## from the stretch Pip is on, so what is already showing in the lane never changes under the player.
func _kind(n: int) -> String:
	var i := n - _origin
	if i < 0:
		return ""
	while _chart.length() <= i:
		_chart += PATTERNS[mini(_steps / STRETCH, STRETCHES - 1)]
	return _chart[i]


func _tick_beat() -> void:
	if _set_beat >= 0.0:
		_b = _set_beat
	else:
		# Coming back from the pause menu the clock can read 0 for a frame.
		_b = maxf(_b, clock.beat_now())


func _process(delta: float) -> void:
	super(delta)
	_clock += delta
	_tick_beat()
	while _last < floori(_b):
		_last += 1
		if _state == "playing" and _last >= _origin and _last >= floori(_b) - 1 and _kind(_last) == "z":
			_snore()
	if _state == "playing":
		if autopilot and not _roaring() and _b >= _origin:
			var n := floori(_b)
			if n > _acted and _kind(n) == "s":
				_step_on(n, 0.0)
		if _state == "playing" and lullaby_left() <= 0.0:
			_lose()
	_jolt = maxf(0.0, _jolt - delta * 2.0)
	_move_pip(delta)
	_pose_organ(delta)


func _move_pip(delta: float) -> void:
	var gap := _pip_to - _pip.position.x
	var back := gap < -1.0
	var pace := 1100.0 if back else 170.0
	_pip.position.x = move_toward(_pip.position.x, _pip_to, pace * delta)
	if back:
		_live.step(Vector2(-1, 0), "run", 1.0, delta)
	elif gap > 1.0:
		_live.step(Vector2(1, 0.2), "creep", 1.4, delta)
	else:
		# Frozen mid-tiptoe while he crosses; at ease, facing us, on the cards.
		_live.step(Vector2(1, 0.35) if _state == "playing" else Vector2(0.25, 1), "idle", 1.0, delta)


## The Organ breathes with the tune, twitches when disturbed, and swells up shaking for the roar.
func _pose_organ(delta: float) -> void:
	_rear = move_toward(_rear, 1.0 if _roaring() or _state == "over" else 0.0, delta * 5.0)
	var breathe := 0.025 * sin(_b * PI / 2.0)
	var shaking := _roaring() or _clock - _start_at < 2.0 and _state == "over"
	var roar := 0.03 * sin(_clock * 30.0) if shaking else 0.0
	_organ.scale = Vector3(1.0 - breathe * 0.4 + 0.1 * _rear + roar, 1.0 + breathe + 0.24 * _rear + roar, 1.0)
	_organ.rotation.z = sin(_clock * 38.0) * (0.03 if shaking else 0.035 * _jolt)


## Its own eyes, over the model's shut ones: the near one half opens at a slip, and both glare when it's awake.
func _draw_organ_eyes() -> void:
	var up := _roaring() or _state == "over"
	if not up and _strikes == 0:
		return
	var open := 1.0 if up else 0.55
	for k in (2 if up else 1):
		var size: Vector2 = EYES[k].size
		var off: Vector2 = (EYES[k].at - ORGAN_FEET) * Vector2(_organ.scale.x, _organ.scale.y)
		var at := ORGAN_FEET + off.rotated(-_organ.rotation.z)
		if up:
			_oval(at, size * 1.7, Color(1.0, 0.7, 0.25, 0.22))
		_oval(at, Vector2(size.x + 5.0, size.y * open + 5.0), INK)
		_oval(at, Vector2(size.x, size.y * open), Color(1.0, 0.9, 0.45))
		# The slit follows Pip.
		var look := clampf((_pip.position.x - at.x) / 900.0, -1.0, 1.0) * size.x * 0.45
		_oval(at + Vector2(look, 0), Vector2(size.x * 0.22, size.y * open * 0.85), INK)


## Prompts follow whatever the player last touched.
func _input(event: InputEvent) -> void:
	var pad := _pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		pad = true
	elif event is InputEventKey:
		pad = false
	if pad != _pad:
		_pad = pad
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or ScreenChanger.busy or _state == "leaving":
		return
	if event.is_action_pressed("ui_cancel"):
		if not MinigameLink.active():
			super(event)
		elif _state != "playing":  # while playing it has to be held, which MinigameLink watches
			_state = "leaving"
			clock.stop()
			MinigameLink.leave()
		return
	if not event.is_action_pressed("talk"):
		return
	if _state == "playing":
		_tap()
	elif _clock - _start_at > 0.6:  # a tap meant for the last step mustn't skip the card
		_begin()


func _tap() -> void:
	_tick_beat()
	var n := roundi(_b)
	if _roaring() or n < _origin:
		return
	var late := (_b - n) * clock.seconds_per_beat()
	if n == _acted and absf(late) <= BeatClock.good_window():
		return  # a bounced button, not a second step
	if absf(late) > BeatClock.good_window():
		_stir(n, "Too late!" if late > 0.0 else "Too soon!")
	elif _kind(n) == "z":
		_stir(n, "Not on a snore!")
	else:
		_step_on(n, late)


func _step_on(n: int, late: float) -> void:
	_acted = n
	var perfect := absf(late) <= BeatClock.PERFECT * BeatClock.window_scale()
	popup("Perfect" if perfect else "Good", _pip.position + Vector2(0, -270),
			Color(1.0, 0.92, 0.35) if perfect else Color(0.6, 1.0, 0.6))
	_steps += 1
	_calm += 1
	_pip_to = lerpf(START_X, END_X, float(_steps) / STEPS_TO_CROSS)
	_play(_step_sound, 1.0 + 0.12 * (_steps % 2), -8.0)
	if _calm >= CALM_STEPS and _strikes > 0:
		_strikes -= 1
		_calm = 0
	if _steps >= STEPS_TO_CROSS:
		_win()
	elif _steps % STRETCH == 0:
		popup("Safe stone!", _pip.position + Vector2(0, -350), GOLD)
		_play(_done_sound)


## An eye opens; enough of them and the Organ wakes.
func _stir(n: int, why: String) -> void:
	_acted = n
	_strikes += 1
	_slips += 1
	_calm = 0
	_jolt = 1.0
	popup(why, _pip.position + Vector2(0, -270), Color(1.0, 0.66, 0.55))
	_play(_slip_sound)
	Feel.vibrate(0.3, 0.2, 0.12)
	if _strikes < strikes_allowed():
		shake(0.3)
		return
	_wakings += 1
	_strikes = 0
	_roar_until = _b + ROAR_BEATS
	_steps = _steps / STRETCH * STRETCH
	_pip_to = lerpf(START_X, END_X, float(_steps) / STEPS_TO_CROSS)
	popup("HOOOONK!", Vector2(960, 300), Color(1.0, 0.62, 0.5))
	_roar()


func _roar() -> void:
	shake(1.5)
	_play(SNORE_SOUND, 0.6, 4.0, 0.9)
	_play(ChipSynth.one_shot("saw", 31, 1.1, 0.6), 1.0, 0.0)
	Feel.vibrate(0.8, 0.9, 0.5)


func _snore() -> void:
	popup("Zzz", ORGAN_FEET + Vector2(250, -400), Color(0.8, 0.85, 1.0))
	_play(SNORE_SOUND, 0.85, 0.0, 1.2, clock.seconds_per_beat() * 0.9)


func _win() -> void:
	_state = "won"
	_start_at = _clock
	_strikes = 0
	_left = int((song_beats() - (_b - _origin)) * clock.seconds_per_beat())
	GameState.set_flag(DONE_FLAG)
	if _left > _best:
		_best = _left
		GameState.set_flag(BEST_FLAG, _best)
	_play(_done_sound)
	_play(_done_sound, 1.5, -3.0)
	Feel.rumble(&"heavy")
	_say("Not a peep! Pip's across!" if _slips == 0 else "Pip's across!")


func _lose() -> void:
	_state = "over"
	_start_at = _clock
	_roar()
	_say("The lullaby's over, and it's awake!")


## Plays a sound once, from `from` seconds in, faded out after `seconds` if that's given.
func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0, from := 0.0, seconds := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play(from)
	p.finished.connect(p.queue_free)
	if seconds > 0.0:
		var fade := p.create_tween()
		fade.tween_interval(seconds * 0.6)
		fade.tween_property(p, "volume_db", -50.0, seconds * 0.4)
		fade.tween_callback(p.queue_free)


func _draw() -> void:
	_draw_organ_eyes()
	_oval(ORGAN_FEET, Vector2(360, 40), Color(0.02, 0.03, 0.1, 0.35))
	# The stepping stones, lit once he's safe on them.
	for k in STRETCHES + 1:
		var x := lerpf(START_X, END_X, float(k) / STRETCHES)
		var reached := _steps >= k * STRETCH
		_oval(Vector2(x, PIP_Y + 4), Vector2(74, 20), INK)
		_oval(Vector2(x, PIP_Y), Vector2(68, 17), GOLD if reached else Color(0.55, 0.6, 0.72))
	_oval(Vector2(_pip.position.x, PIP_Y), Vector2(52, 13), Color(0.03, 0.03, 0.08, 0.5))
	if _state == "playing":
		_draw_lane()
	if _state in ["playing", "won"]:
		_draw_top()
	for p: Array in _popups:
		var k: float = p[3] / 0.7
		var c: Color = p[2]
		c.a = 1.0 - k * k
		text_at(p[0], p[1] + Vector2(0, -70.0 * k), 50, c, 12)


## The beats to come, sliding left to the ring.
func _draw_lane() -> void:
	draw_rect(Rect2(RING_X - 110, LANE_Y - 52, LANE_END - RING_X + 110, 104), Color(0.05, 0.05, 0.14, 0.72))
	var ring := Vector2(RING_X, LANE_Y)
	draw_arc(ring, 43.0, 0.0, TAU, 40, INK, 16.0)
	draw_arc(ring, 43.0 + 5.0 * pulse, 0.0, TAU, 40, GOLD, 8.0)
	if _roaring():
		text_at("It's up! Back to the last stone...", Vector2(1040, LANE_Y), 40, Color(1, 0.6, 0.5), 12)
		return
	for i in range(0, AHEAD + 1):
		var n := floori(_b) + i
		var x := RING_X + (n - _b) * BEAT_GAP
		var k := _kind(n)
		if k == "" or x > LANE_END - 30.0 or n < ceili(_roar_until):
			continue
		var gone := clampf((RING_X - x) / 90.0, 0.0, 1.0)
		var fade := (1.0 - gone) * clampf((LANE_END - x) / 150.0, 0.0, 1.0)
		if k == "z":
			text_at("Zz", Vector2(x, LANE_Y), 48, Color(0.55, 0.7, 1.0, fade), 12)
		elif n != _acted:
			_draw_foot(Vector2(x, LANE_Y), (n - _origin) % 2 == 0, Color(1, 1, 1, fade))
	var wait := _origin - _b
	if wait > 0.0:
		text_at("Ready..." if wait > 1.0 else "Shhh!", Vector2(960, 470), 72, GOLD, 16)


## A little footprint, toes to the right, the way Pip is going.
func _draw_foot(at: Vector2, left: bool, colour: Color) -> void:
	var side := -8.0 if left else 8.0
	_oval(at + Vector2(-5, side), Vector2(23, 14), colour)
	for toe in 3:
		draw_circle(at + Vector2(23 - absf(toe - 1.0) * 4.0, side + (toe - 1.0) * 11.0), 5.5, colour)


## The Organ's mood and what's left of the lullaby, top centre.
func _draw_top() -> void:
	var line := Rect2(710, 56, 500, 22)
	var left := lullaby_left() if _state == "playing" else float(_left) / (song_beats() * clock.seconds_per_beat())
	text_at("Lullaby", Vector2(960, 28), 34, Color.WHITE, 12)
	draw_rect(line.grow(5.0), INK)
	var low := left < 0.2 and fmod(_clock, 0.5) < 0.25
	draw_rect(Rect2(line.position, Vector2(line.size.x * left, line.size.y)), Color(1.0, 0.45, 0.36) if low else Color(0.75, 0.88, 1.0))
	if _state != "playing":
		return
	# One eye for each slip it will stand.
	var eyes := strikes_allowed()
	for i in eyes:
		var at := Vector2(960 + (i - (eyes - 1) / 2.0) * 92.0, 122)
		if _roaring() or i < _strikes:
			_oval(at, Vector2(37, 28), INK)
			_oval(at, Vector2(31, 22), Color(1, 0.95, 0.6))
			draw_circle(at, 11.0, Color(0.7, 0.08, 0.08))
		else:
			draw_arc(at + Vector2(0, -8), 28.0, 0.35, PI - 0.35, 14, INK, 15.0)
			draw_arc(at + Vector2(0, -8), 28.0, 0.35, PI - 0.35, 14, Color(0.8, 0.86, 1.0), 6.0)


func _oval(at: Vector2, radii: Vector2, colour: Color) -> void:
	draw_set_transform(at, 0.0, Vector2(radii.x / radii.y, 1.0))
	draw_circle(Vector2.ZERO, radii.y, colour)
	draw_set_transform(Vector2.ZERO)


func _say(message: String) -> void:
	_message = message
	_refresh()


func _refresh() -> void:
	_big.text = _message
	var talk := _button(&"talk")
	var leave := "     %s: leave" % ("B" if _pad else "Esc") if MinigameLink.active() else ""
	match _state:
		"idle":
			_hint.text = "Press %s as each footprint reaches the gold ring, and Pip creeps one step.\nHold still on a Zz: that's a snore. Slip up too often and the Organ wakes.\nGet past before the lullaby ends.\n%s: start%s" % [talk, talk, leave]
		"won":
			_hint.text = "%s of lullaby to spare%s.     Best: %s\n%s: tiptoe again%s" % [_seconds(_left),
					"" if _slips == 0 else ", with %s" % _count(_slips, "slip"), _seconds(_best), talk, leave]
		"over":
			_hint.text = "Pip got %d steps of %d.\n%s: try again%s" % [_steps, STEPS_TO_CROSS, talk, leave]
		_:
			_hint.text = ""


func _seconds(n: int) -> String:
	return _count(n, "second")


func _count(n: int, what: String) -> String:
	return "%d %s%s" % [n, what, "" if n == 1 else "s"]


## An action's button or key, as the player has it set. Space is the easiest of talk's keys to find.
func _button(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1920, 60)
	return l


## Debug only: counts the crossing as made and carries on, as in the other minigames.
func _add_skip_button(layer: CanvasLayer) -> void:
	var b := Button.new()
	b.text = "Skip (debug)"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 34)
	b.position = Vector2(1920 - 330, 30)
	b.size = Vector2(290, 70)
	b.pressed.connect(_skip)
	layer.add_child(b)


func _skip() -> void:
	_state = "leaving"
	clock.stop()
	GameState.set_flag(DONE_FLAG)
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
