extends RhythmStage
## Dance-off with the hypnotised mole. Arrows rise up four lanes; press the matching direction (d-pad, stick, arrows
## or WASD) as each one reaches the target row. Pip strikes that move; the mole, swirly and entranced, dances every
## one perfectly, and four hypnotised kit frogs (FrogTroupe) copy him.
## The crowd is the measure: every move Pip lands pulls it his way, every miss sends it to the mole. Pip wins if most
## of it is with him when the song ends, and loses it all early if he stops dancing. A win offers an encore, made up
## as it goes, that gets busier and less forgiving until the crowd has gone. Easy mode (MinigameAssist) widens the
## timing (BeatClock) and softens the misses.
## The music never stops: a set starts on the next bar of the running song, so another go is instant.
## Started by the toad in the Lantern Market (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: move_* dance; talk starts and plays again; ui_cancel leaves from the cards (held, it leaves at any time:
## MinigameLink).

const LANES := ["left", "down", "up", "right"]
const LANE_COLOURS := [Color(0.95, 0.45, 0.7), Color(0.4, 0.8, 1.0), Color(0.5, 1.0, 0.55), Color(1.0, 0.75, 0.3)]
const ACTIONS := {"left": &"move_left", "down": &"move_down", "up": &"move_up", "right": &"move_right"}
const LANE_X0 := 750.0
const LANE_GAP := 140.0
const TARGET_Y := 300.0
const PANEL_TOP := 170.0
## Pixels an arrow travels per beat.
const SPEED := 260.0
const INK := Color(0.16, 0.1, 0.09)
const PIP_GOLD := Color(1.0, 0.8, 0.35)
const MOLE_PURPLE := Color(0.66, 0.42, 0.92)
## How far a stick must be pushed to count as a press, and let back to be ready for the next.
const STICK_ON := 0.4
const STICK_OFF := 0.2
## A press this many beats from any note is just Pip dancing; nearer than that but too far off to count, it's a slip.
const FREE_BEATS := 1.5

const BACKDROP := preload("res://assets/screens/marsh/marsh_willow_bg.jpg")
const MOLE := preload("res://assets/mole/live3d/mole_live.glb")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const PLOP := preload("res://assets/audio/skim/plop.ogg")
const MURMUR := preload("res://assets/audio/ambience/crowd_murmur.ogg")
## The best score, kept in the save.
const BEST_FLAG := "dance_off_best"
const DONE_FLAG := "dance_off_done"

## One string per bar of four beats, one character per eighth note: L D U R, or "." for nothing.
const CHART := [
	"L...R...", "L...R...", "U...D...", "U...D...",
	"L.R.....", "U.D.....", "L.R.U.D.", "L...L...",
	"R.U.R.U.", "D...D.L.", "U.D.U.D.", "L.R.L.R.",
	"U...R.D.", "L...U.R.", "D.D.U.U.", "L.R.D.U.",
	"L.LR....", "D.DU....", "L.R.UDU.", "R.L.DUD.",
	"L.R.L.R.", "U.U.D.D.", "LR.LUD.U", "L.R.U...",
]
## Bars the encore is made from, easiest first, with the lanes shuffled each time.
const ENCORE_BARS := ["L.R.U.D.", "L.L.R.R.", "L.R.LRL.", "L.UDU.R.", "LR.LUD.U", "L.RLRL.R", "LRL.UDU.", "LURDLURD"]

@export_group("Crowd")
## Pip's share of the crowd at the start of a set (0..1). He wins with `win_share` or more at the end.
@export_range(0.0, 1.0) var crowd_start := 0.5
@export_range(0.0, 1.0) var win_share := 0.5
## What each perfect or good move wins of the crowd, and what a miss or a slip (a press off the beat) loses.
@export var perfect_gain := 0.022
@export var good_gain := 0.014
@export var miss_loss := 0.03
@export var slip_loss := 0.012
## What easy mode multiplies the losses by.
@export var easy_loss := 0.5
## How much dearer misses get with each eight bars of the encore.
@export var encore_loss_up := 0.35
@export_group("")
## Beats of the mole showing off before the first arrow lands: the first time, and on another go.
@export var intro_beats := 8
@export var retry_beats := 4
## Moves in a row between toots of triumph.
@export var toot_every := 15
## Plays itself (for checking the scene, and for probes).
@export var autopilot := false

## A dancer drawn from a live 3D model: turns to the move, leans, hops or crouches with it, and bobs to the beat.
class Dancer extends RefCounted:
	var sprite: Sprite2D
	var live: Node  # PipLive3D or VillagerLive3D: both have step()
	var feet := Vector2.ZERO
	var size := 1.0
	var move := ""
	var age := 10.0  # beats since the move was struck
	var farting := 0.0

	func strike(new_move: String) -> void:
		move = new_move
		age = 0.0

	func step(beat: float, beats_gone: float, delta: float) -> void:
		age += beats_gone
		farting = maxf(0.0, farting - delta)
		var held := clampf(age / 0.08, 0.0, 1.0) * (1.0 - clampf((age - 0.45) / 0.5, 0.0, 1.0))
		var bob := absf(sin(beat * PI))
		var heading := Vector2(0.25 * sin(beat * PI * 0.5), 1.0)
		var lean := 0.04 * sin(beat * PI)
		var tall := 1.0 + 0.03 * bob
		var hop := 0.0
		if held > 0.0:
			match move:
				"left":
					heading = Vector2(-1.0, 0.35)
					lean = -0.2 * held
				"right":
					heading = Vector2(1.0, 0.35)
					lean = 0.2 * held
				"up":
					hop = 70.0 * sin(clampf(age / 0.8, 0.0, 1.0) * PI)
					tall = 1.0 + 0.12 * held
				"down":
					tall = 1.0 - 0.24 * held
				"slump":
					heading = Vector2(0.6, 1.0)
					tall = 1.0 - 0.12 * held
					lean = 0.1 * held
		live.call("step", heading, "fart" if farting > 0.0 else "idle", 1.0, delta)
		sprite.position = feet - Vector2(0, hop)
		sprite.rotation = lean
		sprite.scale = Vector2(size / sqrt(tall), size * tall)


## idle (the first card), playing, won, over, leaving
var _state := "idle"
var _encore := false
var _crowd := 0.5
var _notes: Array[Dictionary] = []  # {beat, lane, state: "" (waiting), "hit", "miss" or "skip", danced: by the mole}
var _start_beat := 0.0  # where in the song the first bar of this set falls
var _count_from := 0.0  # where its showing off began
var _end_beat := 0.0
var _encore_bar := 0
var _last := 0.0        # the beat last frame
var _shown_off := -1    # the last beat the mole showed off on
var _played_before := false
var _best := 0
var _new_best := false
var _pad := false       # whether the player last touched a pad: prompts follow
var _stick: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _stick_lane := -1
var _message := ""
var _pip: Dancer
var _mole: Dancer
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _troupe: FrogTroupe
var _murmur: AudioStreamPlayer
var _voice: Babble
var _music_db := -6.0
var _rng := RandomNumberGenerator.new()
var _big: Label
var _hint: Label


func _ready() -> void:
	super()  # with no backdrop of its own: this one stays still when the stage shakes, so no edge shows
	_rng.randomize()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()
	var back := TextureRect.new()
	back.texture = BACKDROP
	back.size = Vector2(1920, 1080)
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.modulate = Color.WHITE.darkened(0.3)
	var back_layer := CanvasLayer.new()
	back_layer.layer = -1
	back_layer.add_child(back)
	add_child(back_layer)

	var frogs := [[Vector2(1395, 840), 0.82, -0.6, 0.25, "croaksworth"], [Vector2(1735, 840), 0.82, -0.6, -0.25, "spawnbury"],
			[Vector2(1340, 935), 0.95, 0.0, 0.35, ""], [Vector2(1840, 935), 0.95, 0.0, -0.35, "toad_grump"]]
	var pip_feet := Vector2(380, 940)
	var mole_feet := Vector2(1565, 965)
	var shadows := Node2D.new()
	shadows.show_behind_parent = true
	shadows.draw.connect(func() -> void:
		for f: Array in frogs:
			_draw_shadow(shadows, f[0], 70.0)
		_draw_shadow(shadows, pip_feet, 110.0)
		_draw_shadow(shadows, mole_feet, 105.0))
	add_child(shadows)
	# The backing frogs, added first so the mole dances in front of them.
	_troupe = FrogTroupe.new()
	_troupe.area = Rect2(1180, 440, 740, 520)
	_troupe.pixels_per_pip = 210.0
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true
	add_child(_troupe.sprite)
	for f: Array in frogs:
		_troupe.add(f[0], {"height": f[1], "depth": f[2], "turn": f[3], "skin": f[4], "swirl_eyes": true})

	var live := PipLive3D.new()
	live.turn_speed = 30.0
	add_child(live)
	_pip = _dancer(live, live.viewport, pip_feet, 1.75, 116.0)
	var mole := VillagerLive3D.new()
	mole.model = MOLE
	mole.turn_speed = 30.0
	# His eyes, as in scenes/mole.tscn.
	mole.eyes = PackedVector3Array([Vector3(-0.1485, 1.4488, 0.4814), Vector3(0.1497, 1.45, 0.48)])
	mole.eyes_facing = PackedVector3Array([Vector3(-0.31, 0.075, 0.948), Vector3(0.274, 0.059, 0.96)])
	mole.eye_size = 0.21
	add_child(mole)
	mole.set_swirl(true)
	_mole = _dancer(mole, mole.viewport, mole_feet, 1.6, 145.0)

	var layer := CanvasLayer.new()
	add_child(layer)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 200)
	layer.add_child(_big)
	_hint = _make_label(36, 12)
	_hint.position = Vector2(0, 300)
	layer.add_child(_hint)
	font = _big.get_theme_font("font")  # so what this node draws matches
	if DebugMenu.enabled():
		_add_skip_button(layer)

	_murmur = AudioStreamPlayer.new()
	_murmur.stream = MURMUR
	_murmur.bus = GameSettings.bus("Effects")
	_murmur.volume_db = Music.SILENT_DB
	_murmur.finished.connect(_murmur.play)
	add_child(_murmur)
	_murmur.play()
	_voice = Babble.new()
	add_child(_voice)
	clock.player.bus = GameSettings.bus("Music")
	_music_db = clock.player.volume_db
	play_music(_song())  # the band warms up behind the first card
	_last = clock.beat_now()
	_say("Out-dance the mole!")


func _dancer(live: Node, from: SubViewport, at: Vector2, size: float, feet_below: float) -> Dancer:
	var d := Dancer.new()
	d.live = live
	d.feet = at
	d.size = size
	d.sprite = Sprite2D.new()
	d.sprite.texture = from.get_texture()
	d.sprite.offset = Vector2(0, -feet_below)
	d.sprite.show_behind_parent = true  # so pop-ups and the arrows draw over the dancers
	add_child(d.sprite)
	return d


## A bouncy 110 bpm groove, 32 beats, looped.
func _song() -> Dictionary:
	var bass := "c.c.C.c.|a.a.A.a.|f.f.F.f.|g.g.G.b.|a.a.A.a.|e.e.E.e.|f.f.F.f.|g.G.g.b.".replace("|", "")
	var lead := "e-g-c-e-|e-d-c-a.|c-a.f-a-|b-d-g-b-|C-b-a-e-|g-e-b-g.|a-C.a-f-|g-a-b-d-".replace("|", "")
	return {
		"bpm": 110, "beats": 32,
		"tracks": [
			{"wave": "kick", "vol": 0.6, "notes": ChipSynth.notes_from("x.".repeat(32), 0.5)},
			{"wave": "snare", "vol": 0.35, "notes": ChipSynth.notes_from("..x...x...x...x...x...x...x...xx".repeat(2), 0.5)},
			{"wave": "hat", "vol": 0.25, "notes": ChipSynth.notes_from(".x".repeat(32), 0.5)},
			{"wave": "tri", "vol": 0.45, "notes": ChipSynth.notes_from(bass, 0.5, 2)},
			{"wave": "pulse", "vol": 0.14, "notes": ChipSynth.notes_from(lead, 0.5, 5)},
		],
	}


## A new set, from the next bar of the song: the mole shows off, then the chart.
func _begin() -> void:
	_encore = false
	_new_best = false
	_crowd = crowd_start
	score = 0
	combo = 0
	best_combo = 0
	for kind: String in _counts:
		_counts[kind] = 0
	_line_up(retry_beats if _played_before else intro_beats)
	_played_before = true
	for bar in CHART.size():
		_add_bar(_start_beat + bar * 4, CHART[bar], [0, 1, 2, 3])
	_end_beat = _start_beat + CHART.size() * 4


## They want more: bars made up as they come, until the crowd has gone. The score carries on.
func _start_encore() -> void:
	_encore = true
	_encore_bar = 0
	_line_up(retry_beats)


func _line_up(beats: int) -> void:
	_notes.clear()
	_popups.clear()
	_count_from = maxf(0.0, ceilf(clock.beat_now() / 4.0) * 4.0)
	_start_beat = _count_from + beats
	_shown_off = -1
	_state = "playing"
	_say("")


## Adds a bar's notes at `from`; `lanes` says which lane each of L D U R lands in.
func _add_bar(from: float, steps: String, lanes: Array) -> void:
	for i in steps.length():
		var k := "LDUR".find(steps[i])
		if k >= 0:
			_notes.append({"beat": from + i * 0.5, "lane": lanes[k], "state": "", "danced": false})


## Keeps the encore written two bars ahead: harder bars join in as it goes.
func _write_encore(b: float) -> void:
	while _start_beat + _encore_bar * 4 < b + 8.0:
		var hardest := mini(ENCORE_BARS.size(), 3 + _encore_bar / 4)
		var lanes := [0, 1, 2, 3]
		for i in range(3, 0, -1):
			var j := _rng.randi_range(0, i)
			var was: int = lanes[i]
			lanes[i] = lanes[j]
			lanes[j] = was
		_add_bar(_start_beat + _encore_bar * 4, ENCORE_BARS[_rng.randi_range(maxi(0, hardest - 5), hardest - 1)], lanes)
		_encore_bar += 1
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.beat > b - 4.0)


## Coming back from the pause menu, the arrows already on top of Pip don't count.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED and _state == "playing" and clock != null:
		var b := clock.beat_now()
		for n in _notes:
			if n.state == "" and n.beat < b + 1.5:
				n.state = "skip"


func _process(delta: float) -> void:
	super(delta)
	for i in 4:
		_lane_flash[i] = maxf(0.0, _lane_flash[i] - delta * 4.0)
	var b := clock.beat_now()
	if _state == "playing":
		_step_set(b)
	elif _state in ["won", "idle"] and int(floorf(b)) != int(floorf(_last)):
		# Between sets everyone keeps moving: the mole while he's the star, Pip once he's won.
		var move: String = LANES[posmod(int(floorf(b)), 4)]
		if _state == "won":
			_pip.strike(move)
			for m in _troupe.movers:
				m.strike("up")
		else:
			_mole.strike(move)
			_backing(move)
	_troupe.step(b)
	var gone := maxf(0.0, b - _last)
	_pip.step(b, gone, delta)
	_mole.step(b, gone, delta)
	_mole.sprite.modulate = Color.WHITE.lerp(Color(0.85, 0.6, 1.0), 0.5 + 0.5 * sin(b * PI))
	_last = b
	# The band plays under the cards, and up for a set. The crowd murmurs as loud as it likes Pip.
	clock.player.volume_db = move_toward(clock.player.volume_db, _music_db - (0.0 if _state == "playing" else 8.0), delta * 20.0)
	var murmur := 0.05 + 0.3 * _crowd if _state != "leaving" else 0.0
	_murmur.volume_db = move_toward(_murmur.volume_db, linear_to_db(maxf(murmur, 0.0001)), delta * 60.0)


func _step_set(b: float) -> void:
	if _encore:
		_write_encore(b)
	# Before the chart, the mole shows off on every beat.
	var since := int(floorf(b - _count_from))
	if b < _start_beat and since > _shown_off:
		_shown_off = since
		_mole.strike(LANES[posmod(since, 4)])
		_backing(LANES[posmod(since, 4)])
	var late := BeatClock.good_window() / clock.seconds_per_beat()
	for n in _notes:
		if n.beat > b:
			break
		if not n.danced:  # the mole hits every one dead on
			n.danced = true
			_mole.strike(LANES[n.lane])
			_backing(LANES[n.lane])
			if autopilot and n.state == "":
				_press(n.lane)
		if n.state == "" and b > n.beat + late:
			n.state = "miss"
			_miss(n.lane)
	if _crowd <= 0.0:
		_lose()
	elif not _encore and b > _end_beat:
		if _crowd >= win_share:
			_win()
		else:
			_lose()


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
		# From the world, a set is only left by holding (MinigameLink), so a stray tap can't throw it away.
		if _state != "playing" or not MinigameLink.active():
			_state = "leaving"
			super(event)
		return
	if event is InputEventJoypadMotion:
		_push_stick(event)
		return
	if event.is_action_pressed("talk") and _state != "playing":
		if _state == "won":
			_start_encore()
		else:
			_begin()
		return
	for k in 4:
		if event.is_action_pressed(ACTIONS[LANES[k]]):
			_press(k)


## One push of the stick is one press, in the way it leans most: a stick sends an event for every wobble.
func _push_stick(event: InputEvent) -> void:
	for k in 4:
		var action: StringName = ACTIONS[LANES[k]]
		if event.is_action(action):
			var strength := event.get_action_strength(action)
			_stick[k] = strength
			if strength > 0.0:
				_stick[3 - k] = 0.0  # left and right, down and up
	var most := 0
	for k in 4:
		if _stick[k] > _stick[most]:
			most = k
	if _stick[most] < STICK_OFF:
		_stick_lane = -1
	elif _stick[most] >= STICK_ON and most != _stick_lane \
			and (_stick_lane < 0 or _stick[most] > _stick[_stick_lane] + 0.2):
		_stick_lane = most
		_press(most)


func _press(lane: int) -> void:
	if _state != "playing":
		return
	_lane_flash[lane] = 1.0
	_pip.strike(LANES[lane])
	# The nearest waiting note in this lane.
	var best := {}
	var best_err := INF
	var nearest := INF  # in any lane, answered or not
	var b := clock.beat_now()
	for n in _notes:
		var e := absf(n.beat - b)
		nearest = minf(nearest, e)
		if n.lane == lane and n.state == "" and e < best_err:
			best_err = e
			best = n
	var judged := "miss"
	if not best.is_empty():
		judged = clock.judge(best.beat)[0]
	if judged == "miss":
		if nearest < FREE_BEATS:  # off the beat or the wrong way: the note can still be hit
			combo = 0
			_move_crowd(-slip_loss)
			popup("Oops", _judge_pos(lane), Color(1.0, 0.7, 0.5))
		return
	best.state = "hit"
	show_judgement(judged, _judge_pos(lane))
	_move_crowd(perfect_gain if judged == "perfect" else good_gain)
	Feel.rumble(&"tick")
	if combo > 0 and combo % toot_every == 0:
		_toot()


func _miss(lane: int) -> void:
	show_judgement("miss", _judge_pos(lane))
	_shake = 0.25  # gentler than RhythmStage's: there are arrows to read
	_move_crowd(-miss_loss)
	_pip.strike("slump")
	_play(PLOP, _rng.randf_range(0.7, 0.85), -8.0)


func _move_crowd(by: float) -> void:
	if by < 0.0:
		if MinigameAssist.easy():
			by *= easy_loss
		if _encore:
			by *= 1.0 + encore_loss_up * floorf(_encore_bar / 8.0)
	_crowd = clampf(_crowd + by, 0.0, 1.0)


## A run of moves in a row: Pip toots, and it's a hit.
func _toot() -> void:
	_pip.farting = 0.4
	_play(FART_SOUND, _rng.randf_range(1.15, 1.35), -4.0)
	Feel.rumble(&"fart", 0.5)
	popup("%d in a row!" % combo, _pip.feet + Vector2(0, -470), Color(0.8, 1.0, 0.45))


func _win() -> void:
	_state = "won"
	GameState.set_flag(DONE_FLAG)
	_keep_best()
	_mole.strike("slump")
	_play(FART_SOUND, 0.8, 0.0)
	_pip.farting = 1.0
	_voice.say("bulratha", "Encore! Encore!", "happy")
	Feel.rumble(&"heavy")
	_say("The crowd is yours!")


func _lose() -> void:
	_state = "over"
	_keep_best()
	_pip.strike("slump")
	_voice.say("bulratha", "Two left feet, that one.", "grumpy")
	_say("Danced off your feet. What a night!" if _encore else "The mole wins this one.")


func _keep_best() -> void:
	if score > _best:
		_new_best = _best > 0
		_best = score
		GameState.set_flag(BEST_FLAG, _best)


func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## The backing frogs strike the mole's move.
func _backing(dir: String) -> void:
	for m in _troupe.movers:
		m.strike(dir)


func _lane_pos(lane: int) -> Vector2:
	return Vector2(LANE_X0 + lane * LANE_GAP, TARGET_Y)


## Where a press is judged: over its target, clear of the arrows still coming.
func _judge_pos(lane: int) -> Vector2:
	return _lane_pos(lane) + Vector2(0, -80)


func _draw() -> void:
	if _state == "playing":
		_draw_lanes(clock.beat_now())
	if _state in ["playing", "won"]:
		_draw_crowd()
	for p: Array in _popups:
		var k: float = p[3] / 0.7
		var c: Color = p[2]
		c.a = 1.0 - k * k
		text_at(p[0], p[1] + Vector2(0, -50.0 * k), int(44 + 14 * (1.0 - k)), c, 12)
	if _state == "playing":
		_draw_left("Score: %d" % score, 66.0, 40)
		if combo > 1:
			_draw_left("%d in a row" % combo, 116.0, 36)


func _draw_left(text: String, y: float, font_size: int) -> void:
	draw_string_outline(font, Vector2(48, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 12, INK)
	draw_string(font, Vector2(48, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)


func _draw_lanes(b: float) -> void:
	draw_rect(Rect2(LANE_X0 - 90, PANEL_TOP, LANE_GAP * 3 + 180, 1080 - PANEL_TOP), Color(0, 0, 0, 0.5))
	for k in 4:
		var glow := 0.55 + 0.2 * pulse + 0.25 * _lane_flash[k]
		draw_arrow(_lane_pos(k), LANES[k], 52.0 + 8.0 * _lane_flash[k], Color(LANE_COLOURS[k], glow), false)
	for n in _notes:
		if n.state == "hit":
			continue
		var y: float = TARGET_Y + (n.beat - b) * SPEED
		if y > 1140.0 or y < PANEL_TOP + 50.0:
			continue
		var c: Color = LANE_COLOURS[n.lane]
		if n.state != "":
			c = c.darkened(0.6)
		draw_arrow(Vector2(_lane_pos(n.lane).x, y), LANES[n.lane], 50.0, c)
	if b < _start_beat:
		var left := ceili(_start_beat - b)
		if left > 4:
			text_at("The mole shows off...", Vector2(960, 560), 44, Color(1, 0.9, 0.6), 12)
		else:
			text_at(str(left), Vector2(960, 560), 96, Color(1, 0.9, 0.6), 16)


## The crowd, top centre, pulled between Pip and the mole, and under it how far through the song they are.
func _draw_crowd() -> void:
	var bar := Rect2(660.0, 62.0, 600.0, 32.0)
	text_at("Crowd", Vector2(960.0, 34.0), 36, Color.WHITE, 12)
	draw_rect(bar.grow(5.0), INK)
	draw_rect(bar, MOLE_PURPLE)
	var low := _crowd < 0.2 and fmod(clock.beat_now(), 1.0) < 0.5
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _crowd, bar.size.y)), Color.WHITE if low else PIP_GOLD)
	text_at("Pip", Vector2(bar.position.x - 60.0, 78.0), 40, PIP_GOLD, 12)
	text_at("Mole", Vector2(bar.end.x + 70.0, 78.0), 40, MOLE_PURPLE.lightened(0.35), 12)
	if _encore:
		text_at("Encore!", Vector2(960.0, 130.0), 36, PIP_GOLD, 12)
		return
	# Where Pip needs it to be at the end.
	var line_x := bar.position.x + bar.size.x * win_share
	draw_line(Vector2(line_x, bar.position.y - 5.0), Vector2(line_x, bar.end.y + 5.0), INK, 5.0)
	var line := Rect2(bar.position.x, 112.0, bar.size.x, 8.0)
	draw_rect(line.grow(4.0), INK)
	var done := clampf((clock.beat_now() - _start_beat) / maxf(_end_beat - _start_beat, 1.0), 0.0, 1.0)
	draw_rect(Rect2(line.position, Vector2(line.size.x * done, line.size.y)), Color(0.75, 0.88, 1.0))


func _draw_shadow(on: CanvasItem, at: Vector2, width: float) -> void:
	on.draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
	for ring in 4:
		on.draw_circle(Vector2.ZERO, width * (1.0 - ring * 0.14), Color(0.08, 0.07, 0.12, 0.13))
	on.draw_set_transform(Vector2.ZERO)


func _say(message: String) -> void:
	_message = message
	_refresh()


func _refresh() -> void:
	_big.text = _message
	var talk := _button(&"talk")
	var leave := "     %s: leave" % ("B" if _pad else "Esc")
	var scored := "Score: %d     %s\n%s\n" % [score, "A new best!" if _new_best else "Best: %d" % _best, tally()]
	match _state:
		"idle":
			_hint.text = "Arrows rise up the middle. Press the same way on %s\njust as each one reaches the top.\nLand your moves and the crowd comes over to you. Have most of it by the end to win.\n%s: start%s" % [
				"the D-pad or stick" if _pad else "the arrow keys", talk, leave]
		"won":
			_hint.text = scored + "%s: dance an encore%s" % [talk, leave]
		"over":
			_hint.text = scored + "%s: try again%s" % [talk, leave]
		_:
			_hint.text = ""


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
	l.size = Vector2(1920, 90)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Debug only: counts the dance-off as won and carries on. From the world it brings Pip back (MinigameLink); run on
## its own (F6) it just closes the scene.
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
	GameState.set_flag(DONE_FLAG)
	clock.stop()
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
