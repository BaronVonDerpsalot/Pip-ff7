extends NodOff3D
## Keep the band awake, on Bandstand Green. Four frogs play one Filmstro track (Gisa) between them, one stem and one
## instrument each, all locked together. As a frog's energy runs down its part sags, wobbles and drops out, so you hear
## the band falling apart. Pip runs round the green and farts them awake: a toot gives the frog he's next to about half
## a bar, a blast gives more to everyone near (two at once from between them), and a mega fills the whole band but
## knocks their music stands over, so everyone fumbles for a few seconds.
## Gas comes back too slowly to keep up: beans drop on the green for a few seconds at a time, and fetching them is
## the other half of the job. A fart at somebody wide awake is wasted.
## The shape it shares with the frog choir is NodOff3D. Started by the frog on Bandstand Green
## (data/minigames/spots.json), or open the scene and run it (F6).

const TRACK := "res://assets/music/gisa/track.json"
const POP := preload("res://assets/audio/skim/plop.ogg")

## How many times through the track a set lasts.
@export var set_loops := 2
## What each fart gives back, of a full bar (a mega fills it).
@export var toot_wakes := 0.5
@export var blast_wakes := 0.75
## Seconds between beans, how long they lie there, and the gas in one lot.
@export var bean_every := 5.0
@export var bean_life := 8.0
@export var bean_gas := 18.0

var music: MusicTrack
var _stems: Array[String] = ["strings", "plucked", "tuned", "percussion"]
var _stream: AudioStreamSynchronized
var _player: AudioStreamPlayer
var _layers: Array[AudioStreamPlayer] = []  # Web: a plain player per stem (see Music)
var _beans: Array[Dictionary] = []          # {node, at, age}
var _bean_wait := 0.0
var _eaten := 0


func _init() -> void:
	_done_flag = "band_awake_done"
	_best_flag = "band_awake_best"


func _cast() -> Array[Dictionary]:
	return [
		{"name": "Fiddle", "skin": "bulratha", "instrument": "fiddle", "colour": Color(0.55, 0.75, 1.0), "at": Vector3(-7.2, 0, -1.6), "height": 1.2, "lasts": 21.5, "snore": 1.15},
		{"name": "Pipe", "skin": "croaksworth", "instrument": "pipe", "colour": Color(0.75, 0.95, 0.5), "at": Vector3(-2.4, 0, -6.2), "height": 1.15, "lasts": 18.5, "snore": 0.95},
		{"name": "Fiddle two", "skin": "", "instrument": "fiddle", "colour": Color(1.0, 0.85, 0.45), "at": Vector3(3.2, 0, -6.4), "height": 1.1, "lasts": 24.5, "snore": 1.3},
		{"name": "Drum", "skin": "spawnbury", "instrument": "drum", "colour": Color(1.0, 0.6, 0.45), "at": Vector3(7.4, 0, -1.8), "height": 1.3, "lasts": 20.0, "snore": 0.8},
	]


func _build_extra() -> void:
	_say("Keep the band awake!")


## All four stems start together, every one muted until the set begins.
func _start_music() -> void:
	music = MusicTrack.load_json(TRACK)
	for e in music.errors:
		push_error("Band: " + e)
	if OS.has_feature("web"):
		# As in Music: a single-threaded web build stutters mixing a synchronized stream itself.
		for i in music.stems.size():
			_layers.append(_music_player(_stem(i), Music.SILENT_DB))
		for p in _layers:
			p.play()
		_player = _layers[0]
		return
	_stream = AudioStreamSynchronized.new()
	_stream.stream_count = music.stems.size()
	for i in music.stems.size():
		_stream.set_sync_stream(i, _stem(i))
		_stream.set_sync_stream_volume(i, Music.SILENT_DB)
	_player = _music_player(_stream, -3.0)
	_player.play()


func _music_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = GameSettings.bus("Music")
	p.volume_db = db
	add_child(p)
	return p


func _stem(i: int) -> AudioStream:
	var s := load(music.stem_files[i]) as AudioStream
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	return s


func _restart_music() -> void:
	_player.play()
	for p in _layers.slice(1):
		p.play()


func _beat() -> float:
	return _player.get_playback_position() / music.seconds_per_beat()


func _bpm() -> float:
	return 60.0 / music.seconds_per_beat()


func set_seconds() -> float:
	return music.loop_seconds() * set_loops


func _ready_extra() -> void:
	for b in _beans:
		b.node.queue_free()
	_beans.clear()
	_bean_wait = bean_every
	_eaten = 0


func _hit(level: int, k: int) -> void:
	if awake[k] > 0.85 and level != FartMoves.Level.MEGA:
		_glare(k)
		return
	match level:
		FartMoves.Level.TOOT:
			_wake(k, toot_wakes)
		FartMoves.Level.BLAST:
			_wake(k, blast_wakes)
		FartMoves.Level.MEGA:
			_wake(k)
			_fumble[k] = fumble_seconds
			if k == 0:
				shake(1.0)
				_popup_flat("Stands over!", Vector2(960, 300), Color(1.0, 0.5, 0.35), 1.6)


# --- Beans ---

func _step_extra(delta: float) -> void:
	_bean_wait -= delta
	if _bean_wait <= 0.0:
		_bean_wait = bean_every * _rng.randf_range(0.8, 1.2)
		_drop_bean()
	for b in _beans:
		b.age += delta
		var fall := clampf(b.age / 0.55, 0.0, 1.0)
		var node: Node3D = b.node
		node.position.y = b.at.y + 0.3 + 7.0 * (1.0 - fall * fall) + 0.08 * sin(_clock * 4.0)
		node.rotation.y += delta * 2.0
		# Blinks before it goes.
		node.visible = b.age < bean_life - 2.0 or fmod(b.age, 0.3) < 0.18
		if fall >= 1.0 and Vector2(b.at.x - pip_at.x, b.at.z - pip_at.z).length() < 0.95:
			b.age = INF
			_eaten += 1
			_meter.add(bean_gas)
			_popup("+ gas", over_pip(1.5), Color(0.72, 0.95, 0.4))
			_play(POP, 1.5, -4.0)
			_burst(node.position, Color(0.6, 0.85, 0.3), 14, 3.0, 0.05)
			Feel.rumble(&"tick")
		if b.age >= bean_life:
			node.queue_free()
	_beans = _beans.filter(func(b: Dictionary) -> bool: return b.age < bean_life)


## A pod of beans lands somewhere on the green, away from the band and from Pip.
func _drop_bean() -> void:
	var at := Vector3.ZERO
	for i in 20:
		at = Vector3(_rng.randf_range(bounds.position.x + 1.0, bounds.end.x - 1.0), 0, _rng.randf_range(bounds.position.y + 1.0, bounds.end.y - 0.5))
		if at.distance_to(pip_at) > 3.0 and cast.all(func(c: Dictionary) -> bool: return at.distance_to(c.at) > 1.8):
			break
	at.y = ground(at.x, at.z)
	var pod := Node3D.new()
	pod.position = at + Vector3(0, 8, 0)
	add_child(pod)
	var skin := _flat(Color(0.36, 0.62, 0.2))
	var bean := _flat(Color(0.68, 0.9, 0.36))
	var shell := SphereMesh.new()
	shell.radius = 0.2
	shell.height = 0.4
	var husk := _part(pod, shell, Vector3(0, -0.05, 0), skin)
	husk.scale = Vector3(2.5, 0.75, 1.0)
	husk.rotation.z = 0.12
	for i in 3:
		var ball := SphereMesh.new()
		ball.radius = 0.15
		ball.height = 0.3
		_part(pod, ball, Vector3((i - 1) * 0.27, 0.09 + 0.03 * (i - 1), 0), bean)
	var ring := _part(self, _ring_mesh(0.55, 0.06), at + Vector3(0, 0.07, 0), _glow(Color(0.72, 0.95, 0.4, 0.8), true))
	pod.tree_exiting.connect(ring.queue_free)
	_beans.append({"node": pod, "at": at, "age": 0.0})


## Each stem's volume follows its frog: full while awake, sagging and wobbling as it nods, gone when asleep.
func _mix(delta: float) -> void:
	for k in cast.size():
		var want := 0.0
		match _state:
			"playing":
				want = smoothstep(0.02, playing_from + 0.05, awake[k])
				if awake[k] < playing_from + 0.15:
					# Losing the thread: the part drifts in and out as the frog nods.
					var nod := 1.0 - awake[k] / (playing_from + 0.15)
					want *= 1.0 - 0.45 * nod * (0.5 + 0.5 * sin(_clock * (2.3 + k * 0.4) + k))
				if _fumble[k] > 0.0:
					want *= fumble_gain
			"won":
				want = 1.0
			"idle":
				want = 0.4  # warming up
		_gain[k] = move_toward(_gain[k], want, delta * 2.5)
		var db := linear_to_db(_gain[k]) if _gain[k] > 0.001 else Music.SILENT_DB
		var i := music.stems.find(_stems[k])
		if i < 0:
			continue
		if not _layers.is_empty():
			_layers[i].volume_db = db
		elif _stream != null:
			_stream.set_sync_stream_volume(i, db)


func _win() -> void:
	super()
	_voice.say("bulratha", "Bravo! Bravo! Encore!", "happy")
	_say("What a set! They want more!")


func _lose() -> void:
	super()
	_voice.say("bulratha", "Well. I never did.", "grumpy")
	_say("That's the encore. Goodnight, all!" if _encore else "The crowd has gone home to bed.")


func _autopilot_plan() -> Dictionary:
	var worst := 0
	for k in cast.size():
		if awake[k] < awake[worst]:
			worst = k
	var gas := _meter.gas
	if awake[worst] < 0.55 and gas >= FartMoves.cost(FartMoves.Level.TOOT):
		return {"to": cast[worst].at, "near": toot_reach * 0.75, "level": FartMoves.Level.TOOT}
	if gas < 85.0 and not _beans.is_empty():
		var best := {}
		for b in _beans:
			if best.is_empty() or pip_at.distance_to(b.at) < pip_at.distance_to(best.at):
				best = b
		return {"to": best.at, "near": 0.4}
	return {}


func _score_name() -> String:
	return "Full band"


func _words() -> String:
	var talk := _button(&"talk")
	var played := "The whole band played for %s.\n" % _count(int(_together), "second")
	match _state:
		"idle":
			return "Playing tires them out. Run to a frog with %s and fart it awake before its bar runs down.\nTap %s for one frog, hold for everyone near, hold longer for the lot.\nGas is short: grab the beans that drop on the green.\n%s: start" % [
				_move_name(), _button(&"fart"), talk]
		"playing":
			return "%s: fart     Hold: a bigger one" % _button(&"fart")
		"won":
			return played + "%s: play an encore%s" % [talk, _leave_words()]
		"over":
			return played + "%s: try again%s" % [talk, _leave_words()]
	return ""
