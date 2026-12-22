extends Node2D
## The frog choir. Three frogs sing Pip's tune between them, one pitch range each (low, middle, high), all in time.
## Each frog nods off in its own time and, as it does, its part sags, slows and drifts out of tune and time, so the
## harmony goes wrong before the frog falls silent. Pip runs along the front of the stage and farts them back into it:
## a toot wakes the one he's next to, a blast the ones either side too, and a mega wakes the choir but knocks the
## music stands over. A woken frog snaps back into time with the others.
## The crowd is the measure, as in Keep the band awake (whose shape this follows): it warms while all three sing
## together and drifts off while they don't. Pip wins if anyone is still there when the song ends, and can carry on
## for an encore, which has no end but an empty green. The score is how long all three sang properly together.
## The tune is a MIDI transcription cut into three stems by `tools/music/choir_stems_from_midi.py`, kept in the
## git-ignored `local_music/choir/` (private; see docs/recipes/music.md). Without those files the choir sings a
## made-up song instead, so it always runs.
## Started by the frog in the Lantern Market (data/minigames/spots.json), or open the scene and run it (F6).
## Controls: move_left / move_right run; hold fart to charge, let go to fart; talk starts and plays again; ui_cancel
## leaves from the cards (held, it leaves at any time: MinigameLink).

const BACKDROP := preload("res://assets/screens/h1_bandstand_day_01/h1_bandstand_day_01_bg.jpg")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const SNORE_SOUND := preload("res://assets/pip/snore.wav")
const MURMUR := preload("res://assets/audio/ambience/crowd_murmur.ogg")
const STEM_DIR := "res://local_music/choir/"
const SIZE := Vector2(1920, 1080)

## The choir, left to right: the stem each sings, what the game calls it, its skin, colour and size.
const CHOIR := [
	{"stem": "low", "name": "Low", "skin": "spawnbury", "colour": Color(1.0, 0.6, 0.45), "height": 1.12},
	{"stem": "mid", "name": "Middle", "skin": "croaksworth", "colour": Color(0.75, 0.95, 0.5), "height": 1.0},
	{"stem": "high", "name": "High", "skin": "", "colour": Color(0.6, 0.8, 1.0), "height": 0.88},
]
const N := 3
const FROG_X := [560.0, 960.0, 1360.0]
const FROG_FEET := 770.0
const PIP_Y := 960.0
const PIP_MIN_X := 180.0
const PIP_MAX_X := 1740.0
## The awake bars, over the frogs' heads where Pip never covers them.
const BAR_Y := 456.0
const INK := Color(0.16, 0.1, 0.09)
## The longest the whole choir has sung together in one go, in whole seconds, kept in the save.
const BEST_FLAG := "tune_choir_best"
const DONE_FLAG := "tune_choir_done"

## How fast Pip runs along the stage, in pixels per second.
@export var pip_speed := 720.0
## Seconds a woken frog sings wide awake before it starts nodding, at the start (random between the two).
@export var hold_min := 4.5
@export var hold_max := 8.0
## Seconds from starting to nod to fast asleep, at the start.
@export var doze_seconds := 7.0
## How much faster everything gets by the end of the set (1 = no faster).
@export var final_speed := 2.0
## How much faster still each minute of the encore makes it.
@export var encore_speed_up := 1.0
## How far each fart reaches from Pip, in pixels (the mega reaches everyone).
@export var toot_reach := 230.0
@export var blast_reach := 470.0
## Seconds everyone fumbles for their music after a mega knocks the stands over, and how loud they sing meanwhile.
@export var fumble_seconds := 2.5
@export_range(0.0, 1.0) var fumble_gain := 0.3
## How much slower a frog sings when it is completely drifting (0.06 = 6 percent, which also flattens the pitch).
@export_range(0.0, 0.2) var max_drift := 0.06
## Gas back per second.
@export var gas_refill := 13.0
## Above this, a frog counts as singing properly (for the crowd and the score).
@export_range(0.0, 1.0) var playing_from := 0.6
## How warm the crowd is when a set starts (0..1), and what it gains each second the whole choir sings.
@export_range(0.0, 1.0) var crowd_start := 0.6
@export var crowd_gain := 0.04
## What the crowd loses each second with one, two or all three frogs not singing properly.
@export var crowd_loss: Array[float] = [0.025, 0.06, 0.1]
## How many times through the made-up song a set lasts (the real tune is sung once).
@export var set_loops := 3
## The tempo the frogs bob to (only the bobbing uses it).
@export var bpm := 108.0
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0
## Plays itself (for checking the scene, and for probes): runs to the sleepiest frog and toots, noticing each one
## this many seconds late.
@export var autopilot := false
@export var autopilot_reaction := 0.4

var awake: Array[float] = [1.0, 1.0, 1.0]
var _hold: Array[float] = [0.0, 0.0, 0.0]
var _fumble: Array[float] = [0.0, 0.0, 0.0]
var _gain: Array[float] = [1.0, 1.0, 1.0]
var _drift: Array[float] = [0.0, 0.0, 0.0]
var _synced: Array[float] = [0.0, 0.0, 0.0]  # when each was last put in time, by _clock
var _snore_at: Array[float] = [0.0, 0.0, 0.0]
## idle (the first card), playing, won, over, leaving
var _state := "idle"
var _encore := false
var _crowd := 0.6
var _clock := 0.0          # runs in every state, for the Zzz, the snores and the notes
var _last_beat := 0
var _pad := false          # whether the player last touched a pad: prompts follow
var _message := ""
var _song := 0.0           # where the tune is, in seconds, whatever each frog is doing
var _length := 60.0        # seconds in a set
var _real_tune := false
var _t := 0.0
var _full_choir := 0.0
var _best := 0
var _charging := false
var _held := 0.0
var _fart_time := 10.0
var _face := 1.0
var _rng := RandomNumberGenerator.new()
var _meter := GasMeter.new()
var _gauge: GasGauge
var _troupe: FrogTroupe
var _movers: Array[BeatFrog] = []
var _live: PipLive3D
var _pip: Sprite2D
var _players: Array[AudioStreamPlayer] = []
var _seconds_long: Array[float] = [60.0, 60.0, 60.0]
var _murmur: AudioStreamPlayer
var _voice: Babble
var _label: Label
var _big: Label
var _hint: Label
var _popups: Array[Dictionary] = []  # {text, pos, colour, age}
var _notes: Array[Dictionary] = []   # {pos, colour, age}: one drifts up from each frog playing properly
var _auto_wait := 0.0


func _ready() -> void:
	_rng.randomize()
	_best = int(GameState.get_flag(BEST_FLAG, 0))
	_pad = not Input.get_connected_joypads().is_empty()

	var back := TextureRect.new()
	back.texture = BACKDROP
	back.size = SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.modulate = Color(0.78, 0.78, 0.8)  # knocked back a little, so the choir reads in front
	var back_layer := CanvasLayer.new()
	back_layer.layer = -1
	back_layer.add_child(back)
	add_child(back_layer)

	var shadows := Node2D.new()
	shadows.show_behind_parent = true
	shadows.draw.connect(func() -> void:
		for x: float in FROG_X:
			_draw_shadow(shadows, Vector2(x, FROG_FEET + 2.0), 92.0))
	add_child(shadows)

	_troupe = FrogTroupe.new()
	_troupe.area = Rect2(0, 300, 1920, 620)
	_troupe.pixels_per_pip = 250.0
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true  # under the stands, bars, Zzz and pop-ups this node draws
	add_child(_troupe.sprite)
	for k in N:
		var mover := _troupe.add(Vector2(FROG_X[k], FROG_FEET), {
			"height": CHOIR[k].height,
			"skin": CHOIR[k].skin,
			"turn": (k - 1.0) * -0.14,  # angled in a little, like a choir facing its crowd
		})
		_movers.append(mover)

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.scale = Vector2.ONE * 0.8
	_pip.offset = Vector2(0, -_live.viewport.size.y * 0.42)  # his feet on the line he walks
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(40, 12)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(64, 16)
	_big.position = Vector2(0, 140)
	_big.size = Vector2(1920, 90)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_hint = _make_label(36, 12)
	_hint.size = Vector2(1920, 60)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_hint)
	_meter.refill_per_second = gas_refill
	_gauge = GasGauge.new()
	_gauge.meter = _meter
	layer.add_child(_gauge)
	_gauge.position = Vector2(48, 96)  # MinigameLink's "hold to leave" has the bottom left corner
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
	_load_tune()
	_ready_choir()
	_start_song()  # warming up behind the first card
	_say("Keep the choir in tune!")


## The three stems from `local_music/choir/` when they are there, otherwise a made-up song. They loop, so an encore
## can go on past the end.
func _load_tune() -> void:
	var streams: Array[AudioStream] = []
	for k in N:
		var path: String = STEM_DIR + CHOIR[k].stem + ".ogg"
		var ogg := AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else null
		if ogg == null:
			break
		ogg.loop = true
		streams.append(ogg)
	_real_tune = streams.size() == N
	if not _real_tune:
		streams = _made_up_song()
	for k in N:
		var p := AudioStreamPlayer.new()
		p.stream = streams[k]
		p.bus = GameSettings.bus("Music")
		p.volume_db = Music.SILENT_DB
		add_child(p)
		_players.append(p)
		_seconds_long[k] = streams[k].get_length()
	_length = _seconds_long[0] * (1 if _real_tune else set_loops)


## A song for when the private stems are missing: a bass, an arpeggio and a melody, 16 bars of 4, two lines of eight.
func _made_up_song() -> Array[AudioStream]:
	var bass := "c---g---|g---d---|a---e---|e---b---|f---c---|c---g---|f---c---|g---g---|" \
		+ "a---e---|e---b---|f---c---|c---g---|d---a---|a---e---|g---d---|g---b---"
	var middle := "c.e.g.e.|d.g.b.g.|c.e.a.e.|e.g.b.g.|c.f.a.f.|c.e.g.e.|c.f.a.f.|d.g.b.g.|" \
		+ "c.e.a.e.|e.g.b.g.|c.f.a.f.|c.e.g.e.|d.f.a.f.|c.e.a.e.|d.g.b.g.|d.g.b.g."
	var melody := "e-g-g-a-|g---d---|c-e-a-g-|e-----g-|a-a-g-f-|g-e-c-e-|f-a-C-a-|b---g---|" \
		+ "C-C-b-a-|b-g-e---|a-a-g-f-|g---e---|f-f-a-f-|e-a-C-a-|b-C-D-b-|g---d-f-"
	var parts := [["tri", 0.5, bass, 2], ["square", 0.16, middle, 3], ["pulse", 0.22, melody, 4]]
	var out: Array[AudioStream] = []
	for part: Array in parts:
		var notes := ChipSynth.notes_from(part[2], 0.5, part[3])
		out.append(ChipSynth.render({"bpm": bpm, "beats": 64, "tracks": [{"wave": part[0], "vol": part[1], "notes": notes}]}))
	return out


## All three from the top, together.
func _start_song() -> void:
	_song = 0.0
	for k in N:
		_drift[k] = 0.0
		_synced[k] = _clock
		_players[k].pitch_scale = 1.0
		_players[k].play()


## Everyone awake, the crowd in and the clock back to nothing, for a new set.
func _ready_choir() -> void:
	_t = 0.0
	_full_choir = 0.0
	_crowd = crowd_start
	_encore = false
	_meter.fill()
	_pip.position = Vector2(SIZE.x * 0.5, PIP_Y)
	for k in N:
		awake[k] = 1.0
		_fumble[k] = 0.0
		_hold[k] = _rng.randf_range(2.0, 7.0)  # staggered, so they don't all go at once


func _begin() -> void:
	_ready_choir()
	_start_song()
	_state = "playing"
	_say("")


## The set was a triumph and they want more: the same choir, going to sleep faster and faster.
func _start_encore() -> void:
	_encore = true
	_crowd = maxf(_crowd, crowd_start)
	for k in N:
		awake[k] = 1.0
		_hold[k] = _rng.randf_range(2.0, 7.0)
	_state = "playing"
	_say("")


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
	if event.is_echo() or ScreenChanger.busy:
		return
	if event.is_action_pressed("talk"):
		match _state:
			"idle", "over":
				_begin()
			"won":
				_start_encore()
		return
	if event.is_action_pressed("ui_cancel") and _state in ["idle", "won", "over"] and MinigameLink.active():
		_state = "leaving"
		MinigameLink.leave()
		return
	if event.is_action_pressed("fart") and _state == "playing":
		_charging = true
		_held = 0.0


## How far through the set, 0 to 1.
func progress() -> float:
	return clampf(_t / _length, 0.0, 1.0)


## How much faster the choir nods off now than at the start.
func speed() -> float:
	var past := maxf(0.0, _t - _length)
	return lerpf(1.0, final_speed, progress()) + encore_speed_up * past / 60.0


func _release() -> void:
	_charging = false
	var level := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter)
	_gauge.preview_cost = 0.0
	if level == FartMoves.Level.DUD:
		_gauge.flash_dry()
		_popup("pfft...", _pip.position + Vector2(0, -260), FartMoves.colour(level))
		return
	_meter.spend(FartMoves.cost(level))
	fart(level)


## Pip farts at `level` (FartMoves.Level) where he stands, and wakes whoever it reaches.
func fart(level: int) -> void:
	var power := FartMoves.power(level)
	_fart_time = 0.0
	_live.restart()
	_puff(power)
	_play(FART_SOUND, lerpf(1.35, 0.75, power) * _rng.randf_range(0.95, 1.05), lerpf(-8.0, 2.0, power))
	if rumble > 0.0:
		Feel.vibrate(0.5 * rumble * power, rumble * power, 0.1 + 0.3 * power)
	_popup(FartMoves.fart_name(level) + "!", _pip.position + Vector2(0, -280), FartMoves.colour(level))

	for k in N:
		if not reaches(level, k):
			continue
		if awake[k] > 0.85 and level != FartMoves.Level.MEGA:
			# Wide awake already: a glare, nothing more.
			_movers[k].stare(_troupe.to_world(_pip.position, 5.0), _movers[k].beat + 2.0)
			continue
		_wake(k)
		if level == FartMoves.Level.MEGA:
			_fumble[k] = fumble_seconds
			_movers[k].strike("up")
	if level == FartMoves.Level.MEGA:
		_popup("Stands over!", Vector2(SIZE.x * 0.5, 330), Color(1.0, 0.5, 0.35), 1.6)


## Whether a fart at `level` from where Pip stands gets to frog k.
func reaches(level: int, k: int) -> bool:
	match level:
		FartMoves.Level.DUD:
			return false
		FartMoves.Level.MEGA:
			return true
	return absf(FROG_X[k] - _pip.position.x) <= (toot_reach if level == FartMoves.Level.TOOT else blast_reach)


## A woken frog snaps back into time and tune with the others.
func _wake(k: int) -> void:
	awake[k] = 1.0
	_hold[k] = _rng.randf_range(hold_min, hold_max) / speed()
	_resync(k)
	_movers[k].strike("up")
	_movers[k].sing(1.0)
	_popup("!", Vector2(FROG_X[k], BAR_Y - 60.0), CHOIR[k].colour, 1.0)


func _resync(k: int) -> void:
	if _drift[k] <= 0.0:
		return  # never lost it: leave him be, or he'd click
	_drift[k] = 0.0
	_synced[k] = _clock
	_players[k].pitch_scale = 1.0
	_players[k].seek(fmod(_song, _seconds_long[k]))


## Keeps `_song` with what is really being heard. A long hitch costs the game time that the music doesn't lose, and
## then every frog woken after it would come back out of time with the ones who never nodded.
func _follow_song(delta: float) -> void:
	_song += delta
	for k in N:
		if _drift[k] > 0.0 or _clock - _synced[k] < 0.3 or not _players[k].playing:
			continue
		var long := _seconds_long[k]
		var off := wrapf(_players[k].get_playback_position() - fmod(_song, long), -long * 0.5, long * 0.5)
		_song = maxf(0.0, _song + (off if absf(off) > 0.12 else off * minf(1.0, delta * 3.0)))
		return


func _process(delta: float) -> void:
	_follow_song(delta)
	var beat := _song * bpm / 60.0
	_troupe.step(beat)
	_clock += delta
	if int(beat) != _last_beat:
		_last_beat = int(beat)
		_on_beat()

	var input := Input.get_axis("move_left", "move_right")
	if autopilot and _state == "playing":
		input = _autopilot_input(delta)
	if _state != "playing":
		input = 0.0
	if absf(input) > 0.1:
		_face = signf(input)
	var charge_k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
	var slow := 0.35 if _charging else 1.0  # waddles while clenching
	_pip.position.x = clampf(_pip.position.x + input * pip_speed * slow * delta, PIP_MIN_X, PIP_MAX_X)
	_fart_time += delta
	var gait := "run" if absf(input) > 0.1 else "idle"
	# The fart plays out if he stands; running, he's off again as soon as it's let go.
	if _fart_time < (_live.clip_length(PipLive3D.FART_CLIP) if gait == "idle" else 0.25):
		gait = "fart"
	# Faces along the stage when running; when still, his bum to the choir (he faces us).
	var heading := Vector2(_face, 0.0) if absf(input) > 0.1 else Vector2(_face * 0.3, 1.0)
	_live.step(heading, gait, 1.0, delta)
	var shake := (1.5 + 5.0 * charge_k) if _charging else 0.0
	_pip.offset.x = _rng.randf_range(-shake, shake)

	if _state == "playing":
		_t += delta
		if _charging:
			_held += delta
			_gauge.preview_cost = FartMoves.cost(FartMoves.affordable(FartMoves.level_for_hold(_held), _meter))
		else:
			_meter.tick(delta)
		# Asked here, not by the release event: that never comes if he let go behind the pause menu.
		if _charging and not autopilot and not Input.is_action_pressed("fart"):
			_release()
		_step_choir(delta)
		if _crowd <= 0.0:
			_lose()
		elif progress() >= 1.0 and not _encore:
			_win()
	elif _state == "over":
		for k in N:
			awake[k] = move_toward(awake[k], 0.0, delta / 1.5)
	for k in N:
		_movers[k].dozing = clampf((1.0 - awake[k]) * 1.25, 0.0, 1.0)
		if _state in ["playing", "over"] and awake[k] <= 0.12 and _clock >= _snore_at[k]:
			_snore_at[k] = _clock + _rng.randf_range(2.8, 3.6)
			_play(SNORE_SOUND, [0.8, 1.0, 1.3][k] * _rng.randf_range(0.95, 1.05), -10.0)
	_mix(delta)
	for p in _popups:
		p.age += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	for n in _notes:
		n.age += delta
	_notes = _notes.filter(func(n: Dictionary) -> bool: return n.age < 1.6)
	_update_label()
	queue_redraw()


func _step_choir(delta: float) -> void:
	var out := 0
	var fumbling := false
	for k in N:
		_fumble[k] = maxf(0.0, _fumble[k] - delta)
		if _hold[k] > 0.0:
			_hold[k] -= delta
		else:
			awake[k] = maxf(0.0, awake[k] - delta * speed() / doze_seconds)
		fumbling = fumbling or _fumble[k] > 0.0
		if awake[k] < playing_from:
			out += 1
	if out > 0:
		_crowd = maxf(0.0, _crowd - crowd_loss[out - 1] * delta)
	elif not fumbling:  # a mega's mess earns nothing, but costs nothing either: they came for a show
		_crowd = minf(1.0, _crowd + crowd_gain * delta)
		_full_choir += delta
		if int(_full_choir) > _best:
			_best = int(_full_choir)
			GameState.set_flag(BEST_FLAG, _best)


## On each beat: a note from everyone who's singing, and in the finale the whole choir's arms go up.
func _on_beat() -> void:
	for k in N:
		if _state in ["idle", "playing", "won"] and awake[k] >= playing_from and _fumble[k] <= 0.0 and (_last_beat + k) % 2 == 0:
			_notes.append({"pos": Vector2(FROG_X[k] - 70.0, FROG_FEET - 230.0), "colour": CHOIR[k].colour, "age": 0.0})
		if _state == "won" and (_last_beat + k) % 4 == 0:
			_movers[k].strike("up")
			_movers[k].sing(1.0)


## Each part follows its frog. Awake: full, in time. Nodding: it sags and wobbles, and from about three quarters awake
## it also slows down, so it drifts behind the others and flat. Asleep: silent.
func _mix(delta: float) -> void:
	for k in N:
		var want := 0.0
		if _state == "playing":
			want = smoothstep(0.12, 0.6, awake[k])
			var nod := clampf(1.0 - awake[k] / 0.75, 0.0, 1.0)
			if nod > 0.0:
				want *= 1.0 - 0.4 * nod * (0.5 + 0.5 * sin(_clock * (2.3 + k * 0.4) + k))
				_drift[k] = max_drift * nod
				_players[k].pitch_scale = 1.0 - _drift[k]
			if _fumble[k] > 0.0:
				want *= fumble_gain
		elif _state == "won":
			want = 1.0
		elif _state == "idle":
			want = 0.35  # warming up
		_gain[k] = move_toward(_gain[k], want, delta * 2.5)
		_players[k].volume_db = linear_to_db(_gain[k]) if _gain[k] > 0.001 else Music.SILENT_DB
	# The crowd's murmur, as loud as there are people left.
	var murmur := _crowd * 0.35 if _state in ["idle", "playing", "won"] else 0.0
	_murmur.volume_db = move_toward(_murmur.volume_db, linear_to_db(maxf(murmur, 0.0001)), delta * 60.0)


func _stop_play(state: String) -> void:
	_state = state
	_charging = false
	_gauge.preview_cost = 0.0


func _win() -> void:
	_stop_play("won")
	GameState.set_flag(DONE_FLAG)
	for k in N:
		awake[k] = 1.0
		_fumble[k] = 0.0
		_resync(k)
	_voice.say("bulratha", "Encore! Encore!", "happy")
	Feel.rumble(&"heavy")
	_say("Beautiful! They want more!")


func _lose() -> void:
	_stop_play("over")
	_voice.say("bulratha", "Flat. Flat as a lily pad.", "grumpy")
	_say("That's the encore. Goodnight, all!" if _encore else "The crowd has gone home to bed.")


func _play(stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Runs to the sleepiest frog and toots, a beat late each time, as a player would.
func _autopilot_input(delta: float) -> float:
	var worst := -1
	for k in N:
		if awake[k] < 0.7 and (worst < 0 or awake[k] < awake[worst]):
			worst = k
	if worst < 0:
		_auto_wait = autopilot_reaction
		return 0.0
	_auto_wait -= delta
	if _auto_wait > 0.0:
		return 0.0
	var dx: float = FROG_X[worst] - _pip.position.x
	if absf(dx) >= toot_reach * 0.6:
		return signf(dx)
	if _meter.can_afford(FartMoves.cost(FartMoves.Level.TOOT)):
		_held = 0.0
		_release()
		_auto_wait = autopilot_reaction
	return 0.0


func _draw() -> void:
	_draw_shadow(self, _pip.position + Vector2(0, -6.0), 62.0)
	var aim := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter) if _charging else FartMoves.Level.DUD
	var font := _label.get_theme_font("font")
	# Each frog's music stand, knocked flat while they fumble, and how awake they are.
	for k in N:
		var x: float = FROG_X[k]
		var col: Color = CHOIR[k].colour
		var stand_base := Vector2(x + 95.0, FROG_FEET + 6.0)
		var tip := -1.25 if _fumble[k] > 0.0 else 0.0
		var up := Vector2(sin(tip), -cos(tip))
		var top := stand_base + up * 150.0
		draw_line(stand_base, top, Color(0.25, 0.17, 0.1), 6.0)
		draw_line(stand_base + Vector2(-26, 0), stand_base + Vector2(26, 0), Color(0.25, 0.17, 0.1), 6.0)
		var across := Vector2(cos(tip), sin(tip))
		var sheet := PackedVector2Array([top - across * 34 - up * 4, top + across * 34 - up * 4,
			top + across * 30 + up * 40, top - across * 30 + up * 40])
		draw_colored_polygon(sheet, Color(0.96, 0.93, 0.82))
		# How awake it is, over its head, ringed while the fart being charged would reach it.
		var bar := Rect2(x - 80.0, BAR_Y, 160.0, 18.0)
		if reaches(aim, k):
			draw_rect(bar.grow(9.0), FartMoves.colour(aim))
		draw_rect(bar.grow(4.0), INK)
		var playing := awake[k] >= playing_from
		var fill := col if playing else Color(1.0, 0.36, 0.28)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * awake[k], bar.size.y)), fill)
		draw_line(bar.position + Vector2(bar.size.x * playing_from, 0), bar.position + Vector2(bar.size.x * playing_from, bar.size.y), INK, 3.0)
		_draw_words(font, CHOIR[k].name, Vector2(x, BAR_Y - 16.0), 30, col if playing else Color(0.8, 0.78, 0.76))
		# Sour notes while it drifts, Zzz once it's gone.
		if awake[k] < playing_from and awake[k] >= 0.3:
			for z in 2:
				var age := fmod(_clock * 0.7 + z * 0.5, 1.0)
				_draw_sour(Vector2(x - 60.0 + z * 120.0 + sin(_clock * 5.0 + z) * 14.0, FROG_FEET - 200.0 - age * 60.0), Color(1.0, 0.45, 0.36, 1.0 - age))
		if awake[k] < 0.3:
			var s := 1.0 - awake[k] / 0.3
			for z in 3:
				var age := fmod(_clock * 0.6 + z / 3.0, 1.0)
				var at := Vector2(x + 50.0 + age * 70.0, FROG_FEET - 250.0 - age * 120.0)
				_draw_z(at, (22.0 + z * 6.0) * s, Color(1, 1, 1, (1.0 - age) * s))
	for n in _notes:
		_draw_note(n.pos + Vector2(sin(n.age * 4.0) * 14.0, -90.0 * n.age), Color(n.colour, 1.0 - n.age / 1.6))
	if _state in ["playing", "won"]:
		_draw_crowd(font)
	# The charge ring over Pip.
	if _charging:
		var k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
		var at := _pip.position + Vector2(0, -230)
		draw_arc(at, 34.0, 0.0, TAU, 32, INK, 15.0)
		draw_arc(at, 34.0, -PI / 2, -PI / 2 + TAU * k, 32, FartMoves.colour(aim), 9.0)
	for p in _popups:
		var a := 1.0 - clampf((p.age - p.life * 0.6) / (p.life * 0.4), 0.0, 1.0)
		_draw_words(font, p.text, p.pos + Vector2(0, -60.0 * p.age), 46, Color(p.colour, a))


## The crowd, top centre: how many are left, and under it how far through the song the choir is.
func _draw_crowd(font: Font) -> void:
	var bar := Rect2(710.0, 62.0, 500.0, 30.0)
	_draw_words(font, "Crowd", Vector2(960.0, 48.0), 36, Color.WHITE)
	draw_rect(bar.grow(5.0), INK)
	var low := _crowd < 0.25 and fmod(_clock, 0.5) < 0.25
	var warm := Color(1.0, 0.36, 0.28).lerp(Color(1.0, 0.8, 0.35), clampf(_crowd * 2.0, 0.0, 1.0))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _crowd, bar.size.y)), Color.WHITE if low else warm)
	if _encore or _state == "won":
		_draw_words(font, "Encore!" if _encore else "", Vector2(960.0, 140.0), 36, Color(1.0, 0.8, 0.35))
		return
	var line := Rect2(bar.position.x, 108.0, bar.size.x, 8.0)
	draw_rect(line.grow(4.0), INK)
	draw_rect(Rect2(line.position, Vector2(line.size.x * progress(), line.size.y)), Color(0.75, 0.88, 1.0))
	_draw_note(Vector2(line.position.x + line.size.x * progress(), 116.0), Color.WHITE)


func _draw_words(font: Font, text: String, at: Vector2, font_size: int, colour: Color) -> void:
	draw_string_outline(font, at + Vector2(-250, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 500, font_size, 12, Color(INK, colour.a))
	draw_string(font, at + Vector2(-250, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 500, font_size, colour)


## A quaver, drawn: `at` is the middle of its head.
func _draw_note(at: Vector2, colour: Color) -> void:
	for ink: bool in [true, false]:
		var c := Color(INK, colour.a) if ink else colour
		var fat := 4.0 if ink else 0.0
		draw_circle(at, 9.0 + fat, c)
		draw_line(at + Vector2(7, fat), at + Vector2(7, -36 - fat), c, 5.0 + fat * 2.0)
		draw_line(at + Vector2(7 - fat, -34), at + Vector2(22 + fat, -20), c, 7.0 + fat * 2.0)


## A wrong note: a wobbly line.
func _draw_sour(at: Vector2, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(at + Vector2((i - 6) * 5.0, sin(i * 1.05) * 9.0))
	draw_polyline(pts, Color(INK, colour.a), 15.0)
	draw_polyline(pts, colour, 7.0)


func _draw_shadow(on: CanvasItem, at: Vector2, width: float) -> void:
	on.draw_set_transform(at, 0.0, Vector2(1.0, 0.28))
	for ring in 4:
		on.draw_circle(Vector2.ZERO, width * (1.0 - ring * 0.14), Color(0.08, 0.07, 0.12, 0.13))
	on.draw_set_transform(Vector2.ZERO)


func _draw_z(at: Vector2, size: float, colour: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(-size, -size), at + Vector2(size, -size),
		at + Vector2(-size, size), at + Vector2(size, size)])
	draw_polyline(pts, Color(0.16, 0.1, 0.09, colour.a), size * 0.35 + 4.0)
	draw_polyline(pts, colour, size * 0.35)


func _popup(text: String, at: Vector2, colour: Color, life := 1.0) -> void:
	_popups.append({"text": text, "pos": at, "colour": colour, "age": 0.0, "life": life})


func _puff(power: float) -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.amount = int(lerpf(14.0, 60.0, power))
	puff.lifetime = lerpf(0.9, 1.8, power)
	puff.explosiveness = 0.95
	puff.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 14.0
	puff.direction = Vector2(0, -1)
	puff.spread = 180.0
	puff.initial_velocity_min = lerpf(120.0, 400.0, power)
	puff.initial_velocity_max = lerpf(260.0, 900.0, power)
	puff.gravity = Vector2(0, -40)
	puff.damping_min = 80.0
	puff.damping_max = 140.0
	puff.scale_amount_min = lerpf(0.9, 1.6, power)
	puff.scale_amount_max = lerpf(2.0, 4.0, power)
	var blob := Gradient.new()
	blob.set_color(0, Color.WHITE)
	blob.set_color(1, Color(1, 1, 1, 0))
	var soft := GradientTexture2D.new()
	soft.gradient = blob
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 48
	soft.height = 48
	puff.texture = soft
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.8, 0.42, 0.75))
	fade.set_color(1, Color(0.62, 0.66, 0.42, 0.0))
	puff.color_ramp = fade
	puff.position = _pip.position + Vector2(-_face * 30.0, -60)
	add_child(puff)
	move_child(puff, _pip.get_index())
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


func _update_label() -> void:
	_label.text = "In tune together: %d s%s" % [int(_full_choir), "     Best: %d s" % _best if _best > 0 else ""]


func _say(message: String) -> void:
	_message = message
	_refresh()


func _refresh() -> void:
	_big.text = _message
	var talk := _button(&"talk")
	var fart := _button(&"fart")
	var leave := "     %s: leave" % ("B" if _pad else "Esc") if MinigameLink.active() else ""
	_hint.position.y = 236.0
	match _state:
		"idle":
			_hint.text = "A frog who nods off sings flat, then not at all. Run over with %s and fart him awake,\nor the crowd will go home. Tap %s for one frog, hold for his neighbours, hold longer for the lot.\n%s: start" % [
				"the stick or D-pad" if _pad else "the arrow keys", fart, talk]
		"playing":
			_hint.position.y = 1000.0
			_hint.text = "%s: fart     Hold: a bigger one" % fart
		"won":
			_hint.text = "All three sang in tune for %s.\n%s: play an encore%s" % [_seconds(int(_full_choir)), talk, leave]
		"over":
			_hint.text = "All three sang in tune for %s.\n%s: try again%s" % [_seconds(int(_full_choir)), talk, leave]
		_:
			_hint.text = ""


func _seconds(n: int) -> String:
	return "1 second" if n == 1 else "%d seconds" % n


## An action's button or key, as the player has it set. Space is the easiest of talk's keys to find.
func _button(action: StringName) -> String:
	var names := GameSettings.binding_name(action, _pad).split(" / ")
	return "Space" if names.has("Space") else names[0]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	l.add_theme_constant_override("outline_size", outline)
	return l


## Debug only: counts the set as won and carries on. From the world it brings Pip back (MinigameLink); run on its own
## (F6) it just closes the scene.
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
	_stop_play("leaving")
	GameState.set_flag(DONE_FLAG)
	if MinigameLink.active():
		MinigameLink.leave()
	else:
		get_tree().quit()
