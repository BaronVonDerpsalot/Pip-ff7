extends Node2D
## Minigame prototype (Later: Minigames, throwaway): keep the band awake. Four frogs play one Filmstro track
## (Gisa) between them, one stem each, all four locked together. Each frog nods off in its own time, and its
## part sags, wobbles and drops out as it goes, so you hear the band falling apart before you see it. Pip runs
## along the front of the bandstand and farts them awake: a toot wakes the one he's next to, a blast wakes the
## ones either side too, and a mega wakes the whole band but knocks their music stands over, so everyone fumbles
## for a few seconds. Gas refills over time. The score is how long the full band plays together; the set is two
## times through the track, and the gig ends early if all four are asleep at once.
## Not part of the game: open scenes/minigames/band_awake.tscn and run it (F6).
## Controls: move left / right; hold fart (Q, pad X) to charge, let go to fart; talk (E, A) starts a new set.

const BACKDROP := preload("res://assets/screens/h1_bandstand_day_01/h1_bandstand_day_01_bg.jpg")
const FART_SOUND := preload("res://assets/pip/fart.wav")
const SNORE_SOUND := preload("res://assets/pip/snore.wav")
const TRACK := "res://assets/music/gisa/track.json"
const SIZE := Vector2(1920, 1080)

## The band, left to right: the stem each plays, what the game calls them, their skin and their colour.
const BAND := [
	{"stem": "strings", "name": "Strings", "skin": "bulratha", "colour": Color(0.55, 0.75, 1.0)},
	{"stem": "plucked", "name": "Plucks", "skin": "croaksworth", "colour": Color(0.75, 0.95, 0.5)},
	{"stem": "tuned", "name": "Chimes", "skin": "", "colour": Color(1.0, 0.85, 0.45)},
	{"stem": "percussion", "name": "Drums", "skin": "spawnbury", "colour": Color(1.0, 0.6, 0.45)},
]
const FROG_X := [430.0, 790.0, 1150.0, 1510.0]
const FROG_FEET := 770.0
const PIP_Y := 960.0
const PIP_MIN_X := 180.0
const PIP_MAX_X := 1740.0

## How fast Pip runs along the stage, in pixels per second.
@export var pip_speed := 720.0
## Seconds a woken frog plays wide awake before it starts nodding, at the start (random between the two).
@export var hold_min := 5.0
@export var hold_max := 9.0
## Seconds from starting to nod to fast asleep, at the start.
@export var doze_seconds := 7.0
## How much faster everything gets by the end of the set (1 = no faster).
@export var final_speed := 2.2
## How far each fart reaches from Pip, in pixels (the mega reaches everyone).
@export var toot_reach := 230.0
@export var blast_reach := 560.0
## Seconds everyone fumbles for their music after a mega knocks the stands over, and how loud they play meanwhile.
@export var fumble_seconds := 2.5
@export_range(0.0, 1.0) var fumble_gain := 0.3
## Gas back per second.
@export var gas_refill := 13.0
## Above this, a frog counts as playing properly (for the full-band score).
@export_range(0.0, 1.0) var playing_from := 0.55
## How many times through the track a set lasts.
@export var set_loops := 2
## Pad rumble per fart (0 = none).
@export_range(0.0, 1.0) var rumble := 1.0
## Plays itself (for checking the scene, and for probes): runs to the sleepiest frog and toots.
@export var autopilot := false

var music: MusicTrack
var awake: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _hold: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _fumble: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _gain: Array[float] = [1.0, 1.0, 1.0, 1.0]
var _snore_at: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _state := "ready"  # ready, playing, over
var _t := 0.0
var _full_band := 0.0
var _best := 0.0
var _all_asleep := 0.0
var _over_text := ""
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
var _stream: AudioStreamSynchronized
var _player: AudioStreamPlayer
var _layers: Array[AudioStreamPlayer] = []  # Web: a plain player per stem (see Music)
var _label: Label
var _big: Label
var _popups: Array[Dictionary] = []  # {text, pos, colour, age}
var _auto_target := -1


func _ready() -> void:
	_rng.randomize()
	music = MusicTrack.load_json(TRACK)
	for e in music.errors:
		push_error("Band: " + e)

	var back := TextureRect.new()
	back.texture = BACKDROP
	back.size = SIZE
	back.stretch_mode = TextureRect.STRETCH_SCALE
	back.modulate = Color(0.78, 0.78, 0.8)  # knocked back a little, so the band reads in front
	var back_layer := CanvasLayer.new()
	back_layer.layer = -1
	back_layer.add_child(back)
	add_child(back_layer)

	_troupe = FrogTroupe.new()
	_troupe.area = Rect2(0, 300, 1920, 620)
	_troupe.pixels_per_pip = 250.0
	add_child(_troupe)
	_troupe.sprite.show_behind_parent = true  # under the stands, bars, Zzz and pop-ups this node draws
	add_child(_troupe.sprite)
	for k in BAND.size():
		var mover := _troupe.add(Vector2(FROG_X[k], FROG_FEET), {
			"height": 1.0 + (0.12 if k == 3 else 0.0),
			"skin": BAND[k].skin,
			"turn": (k - 1.5) * -0.12,  # angled in a little, like a band facing its crowd
		})
		_movers.append(mover)
	var drum := KitProp.new()
	drum.prop = "log_drum"
	_troupe.frogs[3].props = [drum]

	_live = PipLive3D.new()
	add_child(_live)
	_pip = Sprite2D.new()
	_pip.texture = _live.viewport.get_texture()
	_pip.scale = Vector2.ONE * 0.8
	_pip.offset = Vector2(0, -_live.viewport.size.y * 0.42)  # his feet on the line he walks
	add_child(_pip)

	var layer := CanvasLayer.new()
	add_child(layer)
	_label = _make_label(44, 10)
	_label.position = Vector2(48, 30)
	layer.add_child(_label)
	_big = _make_label(72, 16)
	_big.set_anchors_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(_big)
	_meter.refill_per_second = gas_refill
	_gauge = GasGauge.new()
	_gauge.meter = _meter
	layer.add_child(_gauge)
	_gauge.position = Vector2(48, SIZE.y - 40 - 46)

	_start_music()
	_reset()


## All four stems start together, every one muted until the set begins.
func _start_music() -> void:
	if OS.has_feature("web"):
		# As in Music: a single-threaded web build stutters mixing a synchronized stream itself.
		for i in music.stems.size():
			var p := AudioStreamPlayer.new()
			p.stream = _stem(i)
			p.bus = GameSettings.bus("Music")
			p.volume_db = Music.SILENT_DB
			add_child(p)
			_layers.append(p)
		for p in _layers:
			p.play()
		_player = _layers[0]
		return
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = music.stems.size()
	for i in music.stems.size():
		_stream.set_sync_stream(i, _stem(i))
		_stream.set_sync_stream_volume(i, Music.SILENT_DB)
	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.bus = GameSettings.bus("Music")
	_player.volume_db = -3.0
	add_child(_player)
	_player.play()


func _stem(i: int) -> AudioStream:
	var s := load(music.stem_files[i]) as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	return s


func _reset() -> void:
	_state = "ready"
	_t = 0.0
	_full_band = 0.0
	_all_asleep = 0.0
	_meter.fill()
	_pip.position = Vector2(SIZE.x * 0.5, PIP_Y)
	for k in 4:
		awake[k] = 1.0
		_fumble[k] = 0.0
		_hold[k] = _rng.randf_range(2.0, 6.0)  # staggered, so they don't all go at once
	_big.text = "Keep the band awake!\nHold fart to charge, let go to wake them.\n\nTalk to start"
	_update_label()


func _begin() -> void:
	_state = "playing"
	_big.text = ""
	if _player != null:
		_player.stop()
		_player.play()
		for p in _layers.slice(1):
			p.stop()
			p.play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("talk"):
		if _state != "playing":
			_reset()
			_begin()
		return
	if _state != "playing":
		return
	if event.is_action_pressed("fart"):
		_charging = true
		_held = 0.0
	elif event.is_action_released("fart") and _charging:
		_release()


## How far through the set, 0 to 1.
func progress() -> float:
	return clampf(_t / (music.loop_seconds() * set_loops), 0.0, 1.0)


## How much faster the band nods off now than at the start.
func speed() -> float:
	return lerpf(1.0, final_speed, progress())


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
	var player := AudioStreamPlayer.new()
	player.stream = FART_SOUND
	player.pitch_scale = lerpf(1.35, 0.75, power) * _rng.randf_range(0.95, 1.05)
	player.volume_db = lerpf(-8.0, 2.0, power)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	if rumble > 0.0:
		Feel.vibrate(0.5 * rumble * power, rumble * power, 0.1 + 0.3 * power)
	_popup(FartMoves.fart_name(level) + "!", _pip.position + Vector2(0, -280), FartMoves.colour(level))

	var reach := toot_reach if level == FartMoves.Level.TOOT else blast_reach
	var woke := 0
	for k in 4:
		if level != FartMoves.Level.MEGA and absf(FROG_X[k] - _pip.position.x) > reach:
			continue
		if awake[k] > 0.85 and level != FartMoves.Level.MEGA:
			# Wide awake already: a glare, nothing more.
			_movers[k].stare(_troupe.to_world(_pip.position, 5.0), _movers[k].beat + 2.0)
			continue
		_wake(k)
		woke += 1
		if level == FartMoves.Level.MEGA:
			_fumble[k] = fumble_seconds
			_movers[k].strike("up")
	if level == FartMoves.Level.MEGA:
		_popup("Stands over!", Vector2(SIZE.x * 0.5, 330), Color(1.0, 0.5, 0.35), 1.6)


func _wake(k: int) -> void:
	awake[k] = 1.0
	_hold[k] = _rng.randf_range(hold_min, hold_max) / speed()
	_movers[k].strike("up")
	_movers[k].sing(1.0)
	_popup("!", Vector2(FROG_X[k], FROG_FEET - 300), BAND[k].colour, 1.4)


func _process(delta: float) -> void:
	var beat := _player.get_playback_position() / music.seconds_per_beat() if _player != null else 0.0
	_troupe.step(beat)

	var input := Input.get_axis("move_left", "move_right")
	if autopilot and _state == "playing":
		input = _autopilot_input()
	if _state != "playing":
		input = 0.0
	if absf(input) > 0.1:
		_face = signf(input)
	var charge_k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
	var slow := 0.35 if _charging else 1.0  # waddles while clenching
	_pip.position.x = clampf(_pip.position.x + input * pip_speed * slow * delta, PIP_MIN_X, PIP_MAX_X)
	_fart_time += delta
	var gait := "fart" if _fart_time < _live.clip_length(PipLive3D.FART_CLIP) else ("run" if absf(input) > 0.1 else "idle")
	# Faces along the stage when running; when still, his bum to the band (he faces us).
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
		_step_band(delta)
		if progress() >= 1.0:
			_end("Set's over! The crowd goes wild.")
	_mix(delta)
	for p in _popups:
		p.age += delta
	_popups = _popups.filter(func(p: Dictionary) -> bool: return p.age < p.life)
	_update_label()
	queue_redraw()


func _step_band(delta: float) -> void:
	var all_playing := true
	var all_asleep := true
	for k in 4:
		_fumble[k] = maxf(0.0, _fumble[k] - delta)
		if _hold[k] > 0.0:
			_hold[k] -= delta
		else:
			awake[k] = maxf(0.0, awake[k] - delta * speed() / doze_seconds)
		_movers[k].dozing = clampf((1.0 - awake[k]) * 1.25, 0.0, 1.0)
		var asleep := awake[k] <= 0.12
		if asleep and _t >= _snore_at[k]:
			_snore_at[k] = _t + _rng.randf_range(2.8, 3.6)
			_snore(k)
		all_playing = all_playing and awake[k] >= playing_from and _fumble[k] <= 0.0
		all_asleep = all_asleep and asleep
	if all_playing:
		_full_band += delta
	_all_asleep = _all_asleep + delta if all_asleep else 0.0
	if _all_asleep > 2.5:
		_end("The whole band's asleep. Gig over.")


## Each stem's volume follows its frog: full while awake, sagging and wobbling as it nods, gone when asleep.
func _mix(delta: float) -> void:
	for k in 4:
		var want := 0.0
		if _state == "playing":
			want = smoothstep(0.12, 0.6, awake[k])
			if awake[k] < 0.75:
				# Losing the thread: the part drifts in and out as the frog nods.
				var nod := 1.0 - (awake[k] / 0.75)
				want *= 1.0 - 0.45 * nod * (0.5 + 0.5 * sin(_t * (2.3 + k * 0.4) + k))
			if _fumble[k] > 0.0:
				want *= fumble_gain
		elif _state == "over":
			want = 0.0
		_gain[k] = move_toward(_gain[k], want, delta * 2.5)
		var db := linear_to_db(_gain[k]) if _gain[k] > 0.001 else Music.SILENT_DB
		var i := music.stems.find(BAND[k].stem)
		if i < 0:
			continue
		if _layers.is_empty():
			if _stream != null:
				_stream.set_sync_stream_volume(i, db)
		else:
			_layers[i].volume_db = db


func _end(text: String) -> void:
	_state = "over"
	_charging = false
	_best = maxf(_best, _full_band)
	_big.text = "%s\nFull band: %.1f s\n\nTalk to play again" % [text, _full_band]


func _snore(k: int) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = SNORE_SOUND
	p.pitch_scale = [1.15, 0.95, 1.3, 0.8][k] * _rng.randf_range(0.95, 1.05)
	p.volume_db = -10.0
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Runs to the sleepiest frog not being seen to, and toots (or megas when three or more are going).
func _autopilot_input() -> float:
	var nodding := 0
	var worst := -1
	for k in 4:
		if awake[k] < 0.6:
			nodding += 1
			if worst < 0 or awake[k] < awake[worst]:
				worst = k
	if nodding >= 3 and _meter.can_afford(FartMoves.cost(FartMoves.Level.MEGA)) and not _charging:
		_charging = true
		_held = FartMoves.INFO[FartMoves.Level.MEGA].hold
		_release()
		return 0.0
	if worst < 0:
		return 0.0
	var dx: float = FROG_X[worst] - _pip.position.x
	if absf(dx) < toot_reach * 0.6:
		if not _charging and _meter.can_afford(FartMoves.cost(FartMoves.Level.TOOT)):
			_charging = true
			_held = 0.0
			_release()
		return 0.0
	return signf(dx)


func _draw() -> void:
	# Each frog's music stand, knocked flat while they fumble, and how awake they are.
	for k in 4:
		var x: float = FROG_X[k]
		var col: Color = BAND[k].colour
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
		# Awake bar under each frog.
		var bar := Rect2(x - 80.0, FROG_FEET + 30.0, 160.0, 16.0)
		draw_rect(bar.grow(3.0), Color(0.1, 0.08, 0.07, 0.8))
		var fill := col if awake[k] >= playing_from else col.lerp(Color(0.4, 0.4, 0.5), 0.6)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * awake[k], bar.size.y)), fill)
		# Zzz once they're gone.
		if awake[k] < 0.3:
			var s := 1.0 - awake[k] / 0.3
			for z in 3:
				var age := fmod(_t * 0.6 + z / 3.0, 1.0)
				var at := Vector2(x + 50.0 + age * 70.0, FROG_FEET - 250.0 - age * 120.0)
				_draw_z(at, (22.0 + z * 6.0) * s, Color(1, 1, 1, (1.0 - age) * s))
	# The charge ring over Pip.
	if _charging:
		var k := clampf(_held / FartMoves.INFO[FartMoves.Level.MEGA].hold, 0.0, 1.0)
		var level := FartMoves.affordable(FartMoves.level_for_hold(_held), _meter)
		var at := _pip.position + Vector2(0, -230)
		draw_arc(at, 34.0, -PI / 2, -PI / 2 + TAU * k, 32, FartMoves.colour(level), 9.0)
	var font := ThemeDB.fallback_font
	for p in _popups:
		var a := 1.0 - clampf((p.age - p.life * 0.6) / (p.life * 0.4), 0.0, 1.0)
		var pos: Vector2 = p.pos + Vector2(0, -60.0 * p.age)
		var c: Color = p.colour
		draw_string_outline(font, pos + Vector2(-200, 0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 400, 46, 10, Color(0.16, 0.1, 0.09, a))
		draw_string(font, pos + Vector2(-200, 0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 400, 46, Color(c, a))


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
	var left := maxf(0.0, music.loop_seconds() * set_loops - _t)
	_label.text = "Full band: %.1f s     Best: %.1f s     Set: %d:%02d left" % [
		_full_band, maxf(_best, _full_band), int(left) / 60, int(left) % 60]


func _make_label(font_size: int, outline: int) -> Label:
	var l := Label.new()
	UIStyle.menu_font_on(l)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.16, 0.1, 0.09))
	l.add_theme_constant_override("outline_size", outline)
	return l
