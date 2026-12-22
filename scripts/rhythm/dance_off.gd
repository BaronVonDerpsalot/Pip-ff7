extends RhythmStage
## Dance-off with the hypnotised mole (throwaway rhythm prototype, Later: Minigames). Arrows rise up four lanes;
## press the matching direction (d-pad, stick, arrows or WASD) as each one reaches the target row. Pip strikes
## that pose with his four-direction sprites; the mole, swirly and entranced, dances every move perfectly.
## Two bars of the mole showing off, then the chart. At the end, talk (A / Space) dances again.
## Behind the mole, four of the creature kit's live 3D frogs (FrogTroupe), hypnotised like him (swirl eyes), bob
## to the beat clock and copy every move he makes, dead on the beat.

const LANES := ["left", "down", "up", "right"]
const LANE_COLOURS := [Color(0.95, 0.45, 0.7), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.55), Color(1.0, 0.75, 0.3)]
const ACTIONS := {"left": "move_left", "down": "move_down", "up": "move_up", "right": "move_right"}
const LANE_X0 := 750.0
const LANE_GAP := 140.0
const TARGET_Y := 250.0
## Pixels an arrow travels per beat.
const SPEED := 260.0
## The chart starts after this many beats.
const INTRO := 8

## One string per bar of four beats, one character per eighth note: L D U R, or "." for nothing.
const CHART := [
	"L...R...", "U...D...", "L.R.U.D.", "L...L...",
	"R.U.R.U.", "D...D.L.", "U.D.U.D.", "L.R.L.R.",
	"U...R.D.", "L...U.R.", "D.D.U.U.", "L.R.D.U.",
	"LURDLURD", "R.L.R.L.", "U.U.D.D.", "L...R...",
]

var _notes: Array = []  # [beat, lane, state] where state is "" (waiting), "hit" or "miss"
var _pip: AnimatedSprite2D
var _mole: AnimatedSprite2D
var _end_beat := 0.0
var _over := false
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _troupe: FrogTroupe


func _ready() -> void:
	backdrop = load("res://assets/screens/marsh/marsh_willow_bg.jpg")
	super()
	# The backing frogs, added first so the mole dances in front of them.
	_troupe = FrogTroupe.new()
	_troupe.area = Rect2(1180, 440, 740, 520)
	_troupe.pixels_per_pip = 210.0
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true
	add_child(_troupe.sprite)
	for f: Array in [[Vector2(1395, 840), 0.82, -0.6, 0.25, "croaksworth"], [Vector2(1735, 840), 0.82, -0.6, -0.25, "spawnbury"],
			[Vector2(1290, 935), 0.95, 0.0, 0.35, ""], [Vector2(1840, 935), 0.95, 0.0, -0.35, "toad_grump"]]:
		_troupe.add(f[0], {"height": f[1], "depth": f[2], "turn": f[3], "skin": f[4], "swirl_eyes": true})
	_pip = _dancer("res://assets/pip/pip_frames.tres", Vector2(380, 940), 2.0, -117.0)
	_mole = _dancer("res://assets/mole/mole_frames.tres", Vector2(1560, 960), 1.7, -145.0)
	for bar in CHART.size():
		var steps: String = CHART[bar]
		for i in steps.length():
			var k := "LDUR".find(steps[i])
			if k >= 0:
				_notes.append([INTRO + bar * 4 + i * 0.5, k, ""])
	_end_beat = INTRO + CHART.size() * 4 + 2
	play_music(_song())


func _dancer(frames: String, at: Vector2, size: float, offset: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load(frames)
	s.offset = Vector2(0, offset)
	s.position = at
	s.scale = Vector2(size, size)
	s.animation = &"idle_down"
	s.play()
	s.show_behind_parent = true  # so pop-ups and the end card draw over the dancers
	add_child(s)
	return s


## A bouncy 110 bpm groove, 16 beats, looped.
func _song() -> Dictionary:
	var bass := "c.c.C.c.|a.a.A.a.|f.f.F.f.|g.g.G.b.".replace("|", "")
	var lead := "e-g-c-e-|e-d-c-a.|c-a.f-a-|b-d-g-b-".replace("|", "")
	return {
		"bpm": 110, "beats": 16,
		"tracks": [
			{"wave": "kick", "vol": 0.6, "notes": ChipSynth.notes_from("x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.", 0.5)},
			{"wave": "snare", "vol": 0.35, "notes": ChipSynth.notes_from("..x...x...x...x...x...x...x...xx", 0.5)},
			{"wave": "hat", "vol": 0.25, "notes": ChipSynth.notes_from(".x.x.x.x.x.x.x.x.x.x.x.x.x.x.x.x", 0.5)},
			{"wave": "tri", "vol": 0.45, "notes": ChipSynth.notes_from(bass, 0.5, 2)},
			{"wave": "pulse", "vol": 0.14, "notes": ChipSynth.notes_from(lead, 0.5, 5)},
		],
	}


func _process(delta: float) -> void:
	super(delta)
	for i in 4:
		_lane_flash[i] = maxf(0.0, _lane_flash[i] - delta * 4.0)
	if _over:
		return
	var b := clock.beat_now()
	_troupe.step(b)
	var late := BeatClock.good_window() / clock.seconds_per_beat()
	for n: Array in _notes:
		if n[2] == "" and b > n[0] + late:
			n[2] = "miss"
			show_judgement("miss", _lane_pos(n[1]) + Vector2(0, 90))
			_pose(_pip, "", true)
	# The mole hits every note dead on.
	for n: Array in _notes:
		if n[0] <= b and n[0] > b - 0.1:
			_pose(_mole, LANES[n[1]])
			_backing(LANES[n[1]])
	# Before the chart, the mole shows off on every beat.
	if b < INTRO and b >= 0.0 and fmod(b, 1.0) < 0.1:
		_pose(_mole, LANES[int(b) % 4])
		_backing(LANES[int(b) % 4])
	_mole.modulate = Color(1, 1, 1).lerp(Color(0.85, 0.6, 1.0), 0.5 + 0.5 * sin(b * PI))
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
			_press(k)


func _press(lane: int) -> void:
	_lane_flash[lane] = 1.0
	_pose(_pip, LANES[lane])
	# The nearest waiting note in this lane, if one is close enough to count.
	var best: Array = []
	var best_err := INF
	var b := clock.beat_now()
	for n: Array in _notes:
		if n[1] == lane and n[2] == "":
			var e := absf(n[0] - b)
			if e < best_err:
				best_err = e
				best = n
	if best.is_empty() or best_err * clock.seconds_per_beat() > BeatClock.good_window() * 1.8:
		return  # a stray press: no note near, no penalty
	var j := clock.judge(best[0])
	best[2] = "hit" if j[0] != "miss" else "miss"
	show_judgement(j[0], _lane_pos(lane) + Vector2(0, 90))


## Strikes a pose facing `dir` with a little hop; "" slumps (a miss).
func _pose(who: AnimatedSprite2D, dir: String, slump := false) -> void:
	var anim := "idle_down"
	who.flip_h = false
	match dir:
		"left":
			anim = "idle_right"
			who.flip_h = true
		"right":
			anim = "idle_right"
		"up":
			anim = "idle_up"
	who.animation = anim
	var base: float = 2.0 if who == _pip else 1.7
	var tw := create_tween()
	if slump:
		tw.tween_property(who, "scale", Vector2(base * 1.12, base * 0.82), 0.06)
	else:
		tw.tween_property(who, "scale", Vector2(base * 0.9, base * 1.12), 0.05)
	tw.tween_property(who, "scale", Vector2(base, base), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The backing frogs strike the mole's move (once per move, however many frames it's due on).
func _backing(dir: String) -> void:
	for m in _troupe.movers:
		if m.beat - m.get("_move_beat") > 0.2 or m.get("_move") != dir:
			m.strike(dir)


func _lane_pos(lane: int) -> Vector2:
	return Vector2(LANE_X0 + lane * LANE_GAP, TARGET_Y)


func _draw() -> void:
	var b := clock.beat_now()
	draw_rect(Rect2(LANE_X0 - 90, 150, LANE_GAP * 3 + 180, 930), Color(0, 0, 0, 0.35))
	for k in 4:
		var p := _lane_pos(k)
		var glow := 0.35 + 0.25 * pulse + 0.4 * _lane_flash[k]
		draw_arrow(p, LANES[k], 52.0 + 8.0 * _lane_flash[k], Color(LANE_COLOURS[k], glow), false)
	for n: Array in _notes:
		if n[2] == "hit":
			continue
		var y: float = TARGET_Y + (n[0] - b) * SPEED
		if y > 1120.0 or y < 80.0:
			continue
		var c: Color = LANE_COLOURS[n[1]]
		if n[2] == "miss":
			c = c.darkened(0.6)
		draw_arrow(Vector2(LANE_X0 + n[1] * LANE_GAP, y), LANES[n[1]], 50.0, c)
	if b < INTRO:
		var left := ceili(INTRO - b)
		text_at("The mole is showing off..." if left > 4 else str(left), Vector2(960, 620), 64 if left <= 4 else 44, Color(1, 0.9, 0.6))
	if _over:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, 0.55))
		text_at("Dance-off over!", Vector2(960, 420), 90, Color(1, 0.9, 0.5))
		text_at("Score %d" % score, Vector2(960, 540), 60)
		text_at(tally(), Vector2(960, 630), 36, Color(1, 1, 1, 0.85))
		text_at("A / Space: dance again", Vector2(960, 740), 34, Color(1, 1, 1, 0.7))
	draw_hud("Dance-off with the hypnotised mole", "D-pad / arrows: dance")
