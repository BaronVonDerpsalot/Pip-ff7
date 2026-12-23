extends NodOff3D
## The frog choir, at Reed Row Crossing. Three frogs sing a round ("Frère Jacques": are you sleeping?) between them, one
## voice each, all in time. As a frog tires its part sags, slows and drifts flat and late, so the harmony goes wrong
## before it falls silent. Pip farts them back into it, and each only properly wakes to its own note: a toot (tap) for
## the high frog, a blast (hold) for the middle one, a mega (hold longer) for the low one. The wrong note gives a
## frog a nudge and costs just as much gas, so the job is to read who's going and start clenching on the way over.
## Its shape is NodOff3D, shared with Keep the band awake. The tune it used to sing is kept for a cinematic
## (docs/recipes/music.md). Started by the frog at Reed Row Crossing (data/minigames/spots.json), or open the scene and run it (F6).

const STEM_DIR := "res://assets/music/nursery/"
const N := 3
## The fart each voice wakes to, low to high, and how the card and the marks name them.
const WANTS := [FartMoves.Level.MEGA, FartMoves.Level.BLAST, FartMoves.Level.TOOT]
const HOLDS := ["Hold long", "Hold", "Tap"]

## What a fart of the wrong size gives back, of a full bar.
@export var nudge := 0.2
## Gas for a toot, a blast and a mega. Closer together than elsewhere: here every one is somebody's.
@export var costs: Array[float] = [9.0, 13.0, 18.0]
## How much slower a frog sings when it is completely drifting (0.06 = 6 percent, which also flattens the pitch).
@export_range(0.0, 0.2) var max_drift := 0.06
@export var bpm := 100.0

var _players: Array[AudioStreamPlayer] = []
var _song := 0.0           # where the tune is, in seconds, whatever each frog is doing
var _length := 76.8        # one time through
var _drift: Array[float] = [0.0, 0.0, 0.0]
var _synced: Array[float] = [0.0, 0.0, 0.0]  # when each was last put in time, by _clock


func _init() -> void:
	_done_flag = "tune_choir_done"
	_best_flag = "tune_choir_best"
	toot_reach = 3.0
	blast_reach = 3.0
	# Roomier than the band (THE-262 follow-up): every wake here is aimed and there are no beans, so the trickle has to
	# pay for somebody who tops the frogs up early.
	gas_refill = 8.0
	final_speed = 1.45


func _cast() -> Array[Dictionary]:
	return [
		{"name": "Low", "stem": "low", "skin": "spawnbury", "colour": Color(1.0, 0.6, 0.45), "at": Vector3(-6.6, 0, -2.2), "height": 1.5, "lasts": 14.5, "snore": 0.8},
		{"name": "Middle", "stem": "mid", "skin": "croaksworth", "colour": Color(1.0, 0.86, 0.45), "at": Vector3(0.0, 0, -6.0), "height": 1.2, "lasts": 13.0, "snore": 1.0},
		{"name": "High", "stem": "high", "skin": "", "colour": Color(0.72, 0.95, 0.5), "at": Vector3(6.6, 0, -2.2), "height": 0.9, "lasts": 12.0, "snore": 1.3},
	]


func _build_extra() -> void:
	_say("Keep the choir in tune!")


func fart_cost(level: int) -> float:
	return 0.0 if level == FartMoves.Level.DUD else costs[level - 1]


## All or nothing: the next size down is the wrong note, so holding for one the gas won't pay for costs nothing.
func affordable(wanted: int) -> int:
	return wanted if _meter.can_afford(fart_cost(wanted)) else FartMoves.Level.DUD


## One singer at a time, whatever the size.
func reaches(level: int, k: int) -> bool:
	return level != FartMoves.Level.DUD and _far(k) <= toot_reach


func _start_music() -> void:
	for k in N:
		var s := load(STEM_DIR + "jacques_" + String(cast[k].stem) + ".ogg") as AudioStreamOggVorbis
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = GameSettings.bus("Music")
		p.volume_db = Music.SILENT_DB
		add_child(p)
		_players.append(p)
		_length = s.get_length()
	_restart_music()


## All three from the top, together.
func _restart_music() -> void:
	_song = 0.0
	for k in N:
		_drift[k] = 0.0
		_synced[k] = _clock
		_players[k].pitch_scale = 1.0
		_players[k].play()


func _beat() -> float:
	return _song * bpm / 60.0


func _bpm() -> float:
	return bpm


func set_seconds() -> float:
	return _length


func _hit(level: int, k: int) -> void:
	if awake[k] > 0.85:
		_glare(k)
	elif level == WANTS[k]:
		_wake(k)
		_resync(k)
		_burst(_head(k), cast[k].colour, 20, 3.5, 0.06)
	else:
		_wake(k, nudge)
		_popup("Not my note!", _head(k) + Vector3(0, 0.6, 0), Color(1.0, 0.66, 0.55), 1.2)


## A woken frog snaps back into time and tune with the others.
func _resync(k: int) -> void:
	if _drift[k] <= 0.0:
		return  # never lost it: leave him be, or he'd click
	_drift[k] = 0.0
	_synced[k] = _clock
	_players[k].pitch_scale = 1.0
	_players[k].seek(fmod(_song, _length))


## Keeps `_song` with what is really being heard. A long hitch costs the game time that the music doesn't lose, and
## then every frog woken after it would come back out of time with the ones who never nodded.
func _follow_song(delta: float) -> void:
	_song += delta
	for k in N:
		if _drift[k] > 0.0 or _clock - _synced[k] < 0.3 or not _players[k].playing:
			continue
		var off := wrapf(_players[k].get_playback_position() - fmod(_song, _length), -_length * 0.5, _length * 0.5)
		_song = maxf(0.0, _song + (off if absf(off) > 0.12 else off * minf(1.0, delta * 3.0)))
		return


func _step(delta: float) -> void:
	_follow_song(delta)
	super(delta)
	# Singing mouths and puffed throats, a phrase at a time.
	if _state in ["idle", "playing", "won"]:
		for k in N:
			if awake[k] >= playing_from and fposmod(_beat() + k * 0.5, 2.0) < 1.2:
				_movers[k].singing = maxf(_movers[k].singing, 0.45)


## Each part follows its frog. Awake: full, in time. Tiring: it sags and wobbles, and slows, so it drifts behind the
## others and flat. Asleep: silent.
func _mix(delta: float) -> void:
	for k in N:
		var want := 0.0
		match _state:
			"playing":
				want = smoothstep(0.02, playing_from, awake[k])
				var nod := clampf(1.0 - awake[k] / (playing_from + 0.1), 0.0, 1.0)
				if nod > 0.0:
					want *= 1.0 - 0.4 * nod * (0.5 + 0.5 * sin(_clock * (2.3 + k * 0.4) + k))
					_drift[k] = max_drift * nod
					_players[k].pitch_scale = 1.0 - _drift[k]
				elif _drift[k] > 0.0:
					_resync(k)  # nudged awake enough to find his place again
			"won":
				want = 1.0
			"idle":
				want = 0.35  # warming up
		_gain[k] = move_toward(_gain[k], want, delta * 2.5)
		_players[k].volume_db = linear_to_db(_gain[k]) if _gain[k] > 0.001 else Music.SILENT_DB


func _win() -> void:
	super()
	for k in N:
		_resync(k)
	_voice.say("bulratha", "Encore! Encore!", "happy")
	_say("Beautiful! They want more!")


func _lose() -> void:
	super()
	_voice.say("bulratha", "Flat. Flat as a lily pad.", "grumpy")
	_say("That's the encore. Goodnight, all!" if _encore else "The crowd has gone home to bed.")


func _autopilot_plan() -> Dictionary:
	var worst := 0
	for k in N:
		if awake[k] < awake[worst]:
			worst = k
	if awake[worst] > 0.62 or not _meter.can_afford(fart_cost(WANTS[worst])):
		return {}
	return {"to": cast[worst].at, "near": toot_reach * 0.75, "level": WANTS[worst]}


# --- Words and marks ---

## As the base's, with the note this one wakes to under the name, and a sour line while it drifts.
func _draw_performer(k: int, aim: int) -> void:
	super(k, aim)
	var at := on_screen(_head(k))
	var near := reaches(FartMoves.Level.TOOT, k)
	var right: bool = _charging and aim == WANTS[k] and near
	_draw_words(HOLDS[k] + ("!" if right else ""), at + Vector2(0, 22), 34 if right else 28, FartMoves.colour(WANTS[k]))
	if awake[k] < playing_from + 0.1 and awake[k] >= 0.2:
		for z in 2:
			var age := fmod(_clock * 0.7 + z * 0.5, 1.0)
			_draw_sour(at + Vector2(-90.0 + z * 180.0 + sin(_clock * 5.0 + z) * 12.0, 40.0 - age * 60.0), Color(1.0, 0.45, 0.36, 1.0 - age))


## A wrong note: a wobbly line.
func _draw_sour(at: Vector2, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(at + Vector2((i - 6) * 5.0, sin(i * 1.05) * 9.0))
	_hud.draw_polyline(pts, Color(INK, colour.a), 15.0)
	_hud.draw_polyline(pts, colour, 7.0)


func _score_name() -> String:
	return "In tune together"


func _words() -> String:
	var talk := _button(&"talk")
	var sung := "All three sang in tune for %s.\n" % _count(int(_together), "second")
	match _state:
		"idle":
			return "A tired frog sings flat, then not at all. Run over with %s and fart it awake with its own note:\ntap %s for the high frog, hold for the middle one, hold longer for the low one.\n%s: start" % [
				_move_name(), _button(&"fart"), talk]
		"playing":
			return "%s: tap for high     Hold: middle     Hold longer: low" % _button(&"fart")
		"won":
			return sung + "%s: play an encore%s" % [talk, _leave_words()]
		"over":
			return sung + "%s: try again%s" % [talk, _leave_words()]
	return ""
