extends RhythmStage
## Conducting the frog choir (throwaway rhythm prototype, Later: Minigames). Four sections sit on a log, left to
## right: basses, tenors, altos, sopranos, cued with left, down, up and right. Cues slide along the strip at the
## top; press a section's direction as its cue crosses the line and that section sings for two bars. Cue the
## wrong section, or wave at one with no cue, and the whole choir stops and stares at Pip for two beats.
## The choir are the creature kit's live 3D frogs (FrogTroupe), one skin per section, swaying to the beat clock,
## puffing their throats on every beat they sing, and turning to glare at Pip when he gets it wrong.

const LANES := ["left", "down", "up", "right"]
const ACTIONS := {"left": "move_left", "down": "move_down", "up": "move_up", "right": "move_right"}
const NAMES := ["Basses", "Tenors", "Altos", "Sopranos"]
const COLOURS := [Color(0.35, 0.6, 0.3), Color(0.5, 0.75, 0.35), Color(0.55, 0.8, 0.55), Color(0.7, 0.85, 0.4)]
## Each section's height in Pips, and its kit skin ("" is the frog's own).
const SIZES := [1.25, 1.08, 0.95, 0.82]
const SKINS := ["bulratha", "croaksworth", "", "spawnbury"]
## Where the frogs' feet stand: the top of the log.
const LOG_TOP := 724.0
const WAVES := ["saw", "square", "pulse", "pulse"]
## The chord on each bar (C, Am, F, G), one midi note per section.
const CHORDS := [[36, 55, 60, 64], [33, 57, 60, 64], [29, 57, 60, 65], [31, 55, 59, 62]]
## How long a cued section sings, in beats.
const SING_BEATS := 8
const STARE_BEATS := 2.0
const PLAYHEAD_X := 420.0
const CUE_SPEED := 150.0
const INTRO := 8

## Cues as [beat, section]: one string per bar, one character per beat, 0–3 for a section, "." for none.
const SCORE := [
	"0...", "1...", "2...", "3...",
	"....", "0.2.", "1...", "3...",
	"0.1.", "..2.", "3...", "....",
	"0...", "21..", "3...", "0123",
	"....", "3.2.", "1.0.", "....",
]

var _cues: Array = []  # [beat, section, state]
var _singing: Array[float] = [-100.0, -100.0, -100.0, -100.0]  # the beat each section stops singing
var _stare_until := -100.0
var _croaks := {}
var _voices: Array[AudioStreamPlayer] = []
var _pip: AnimatedSprite2D
var _end_beat := 0.0
var _over := false
var _mouth: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _troupe: FrogTroupe
var _sections: Array = [[], [], [], []]  # BeatFrogs per section


func _ready() -> void:
	backdrop = load("res://assets/screens/stream/stream_bg.jpg")
	super()
	for bar in SCORE.size():
		var s: String = SCORE[bar]
		for i in s.length():
			if s[i] != ".":
				_cues.append([INTRO + bar * 4 + i, int(s[i]), ""])
	_end_beat = INTRO + SCORE.size() * 4 + 4
	for k in 4:
		var v := AudioStreamPlayer.new()
		v.bus = GameSettings.bus("Music")
		v.volume_db = -4.0
		add_child(v)
		_voices.append(v)
		for chord: Array in CHORDS:
			var key := "%d:%d" % [k, chord[k]]
			_croaks[key] = ChipSynth.one_shot(WAVES[k], chord[k], 0.32, 0.55)
	_troupe = FrogTroupe.new()
	_troupe.area = Rect2(0, 300, 1920, 500)
	_troupe.pixels_per_pip = 200.0
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true  # under the pop-ups and score strip; the log's front hides their toes
	add_child(_troupe.sprite)
	for k in 4:
		for f in 3:
			var at := _section_pos(k) + Vector2((f - 1) * 118 * SIZES[k], 0)
			at.y = LOG_TOP + (6 if f == 1 else 0)
			var mover := _troupe.add(at, {
				"height": SIZES[k] * (1.04 if f == 1 else 1.0), "skin": SKINS[k],
				"depth": 0.3 if f == 1 else 0.0, "turn": (f - 1) * -0.18,
			})
			mover.groove = 0.35
			_sections[k].append(mover)
	_pip = AnimatedSprite2D.new()
	_pip.sprite_frames = load("res://assets/pip/pip_frames.tres")
	_pip.offset = Vector2(0, -117)
	_pip.position = Vector2(960, 1075)
	_pip.scale = Vector2(1.05, 1.05)
	_pip.animation = &"idle_up"
	_pip.play()
	add_child(_pip)
	play_music({
		"bpm": 90, "beats": 16,
		"tracks": [
			{"wave": "tri", "vol": 0.3, "notes": ChipSynth.notes_from("c---a---f---g---", 1.0, 2)},
			{"wave": "hat", "vol": 0.15, "notes": ChipSynth.notes_from(".x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x", 0.5)},
			{"wave": "kick", "vol": 0.35, "notes": ChipSynth.notes_from("x.x.x.x.x.x.x.x.", 1.0)},
		],
	})


func _on_beat(n: int) -> void:
	super(n)
	if n < _stare_until:
		return
	var chord: Array = CHORDS[(n / 4) % 4]
	for k in 4:
		if n < _singing[k]:
			_voices[k].stream = _croaks["%d:%d" % [k, chord[k]]]
			_voices[k].play()
			_mouth[k] = 1.0
			for m: BeatFrog in _sections[k]:
				m.sing(1.0)


func _process(delta: float) -> void:
	super(delta)
	for k in 4:
		_mouth[k] = maxf(0.0, _mouth[k] - delta * 3.0)
	var b := clock.beat_now()
	_troupe.step(b)
	for k in 4:
		for m: BeatFrog in _sections[k]:
			m.groove = 1.0 if b < _singing[k] else 0.35
	clock.player.volume_db = lerpf(clock.player.volume_db, -26.0 if b < _stare_until else clock.volume_db, minf(1.0, delta * 10.0))
	if _over:
		return
	var late := BeatClock.good_window() / clock.seconds_per_beat()
	for c: Array in _cues:
		if c[2] == "" and b > c[0] + late:
			c[2] = "miss"
			show_judgement("miss", _section_pos(c[1]) + Vector2(0, -170))
	if b > _end_beat:
		_over = true


func _unhandled_input(event: InputEvent) -> void:
	super(event)
	if _over:
		if event.is_action_pressed("talk"):
			get_tree().reload_current_scene()
		return
	for k in 4:
		if event.is_action_pressed(ACTIONS[LANES[k]]):
			_cue(k)


func _cue(section: int) -> void:
	var b := clock.beat_now()
	_pip.animation = &"idle_upright"
	_pip.flip_h = section < 2
	var tw := create_tween()
	tw.tween_property(_pip, "rotation", -0.12 if section < 2 else 0.12, 0.05)
	tw.tween_property(_pip, "rotation", 0.0, 0.2)
	# The cue nearest now, if there's one close enough to have meant.
	var near: Array = []
	for c: Array in _cues:
		if c[2] == "" and absf(c[0] - b) * clock.seconds_per_beat() <= BeatClock.good_window() * 1.8:
			if near.is_empty() or absf(c[0] - b) < absf(near[0] - b):
				near = c
	if near.is_empty() or near[1] != section:
		_stare(section)
		return
	var j := clock.judge(near[0])
	near[2] = "hit" if j[0] != "miss" else "miss"
	show_judgement(j[0], _section_pos(section) + Vector2(0, -170))
	if j[0] != "miss":
		_singing[section] = roundf(near[0]) + SING_BEATS


## Everyone stops and stares at Pip.
func _stare(section: int) -> void:
	var b := clock.beat_now()
	_stare_until = b + STARE_BEATS
	for k in 4:
		_singing[k] = -100.0
	var pip_at := _troupe.to_world(_pip.position, 5.0)
	for m: BeatFrog in _troupe.movers:
		m.stare(pip_at, _stare_until)
	show_judgement("miss", _section_pos(section) + Vector2(0, -170))
	shake(0.4)


func _section_pos(k: int) -> Vector2:
	return Vector2(360 + k * 400, 700)


func _draw() -> void:
	var b := clock.beat_now()
	var staring := b < _stare_until
	# The log.
	draw_rect(Rect2(120, 720, 1680, 70), Color(0.42, 0.28, 0.16))
	draw_rect(Rect2(120, 720, 1680, 14), Color(0.55, 0.38, 0.22))
	for k in 4:
		var centre := _section_pos(k)
		var on: bool = b < _singing[k]
		draw_arrow(centre + Vector2(0, 190), LANES[k], 30.0, Color(1, 1, 1, 0.85))
		text_at(NAMES[k], centre + Vector2(0, 250), 30, Color(1, 1, 1, 0.8), 6)
		if on:
			text_at("♪", centre + Vector2(140, -150 - 20 * _mouth[k]), 54, Color(1, 1, 0.8, 0.5 + 0.5 * _mouth[k]))
	# The score strip: cues slide left to the line.
	draw_rect(Rect2(0, 150, 1920, 120), Color(0, 0, 0, 0.45))
	draw_line(Vector2(PLAYHEAD_X, 140), Vector2(PLAYHEAD_X, 280), Color(1, 0.9, 0.5, 0.6 + 0.4 * pulse), 6.0)
	for c: Array in _cues:
		if c[2] == "hit":
			continue
		var x: float = PLAYHEAD_X + (c[0] - b) * CUE_SPEED
		if x < -60.0 or x > 1980.0:
			continue
		var col: Color = COLOURS[c[1]].lightened(0.3)
		if c[2] == "miss":
			col = col.darkened(0.6)
		draw_circle(Vector2(x, 210), 46, Color(0, 0, 0, 0.5))
		draw_arrow(Vector2(x, 210), LANES[c[1]], 36.0, col)
	if staring:
		text_at("...the choir stops and stares.", Vector2(960, 380), 50, Color(1, 0.8, 0.8))
	elif b < INTRO:
		var left := ceili(INTRO - b)
		text_at("Raise your baton..." if left > 4 else str(left), Vector2(960, 380), 64 if left <= 4 else 44, Color(1, 0.9, 0.6))
	if _over:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.55))
		text_at("Bravo!", Vector2(960, 420), 90, Color(1, 0.9, 0.5))
		text_at("Score %d" % score, Vector2(960, 540), 60)
		text_at(tally(), Vector2(960, 630), 36, Color(1, 1, 1, 0.85))
		text_at("A / Space: conduct again", Vector2(960, 740), 34, Color(1, 1, 1, 0.7))
	draw_hud("Conducting the frog choir", "D-pad / arrows: cue a section")
