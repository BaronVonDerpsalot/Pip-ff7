class_name PipSounds
extends Node
## Pip's farts and footsteps in the 3D worlds. To swap a sound, put fart.ogg, step_wood.ogg or step_grass.ogg (GROUNDS has the rest; or wav
## or mp3, or numbered takes such as step_wood_2.ogg, picked between at random) in local_music/sfx/ (private: never
## committed). The repo's own play too: assets/audio/pip/fart_*.ogg (the private farts join them) and step_*.ogg (only
## without private ones); assets/pip/fart.wav is what tunes are sung on.

const DIRS: Array[String] = ["res://local_music/sfx/", "res://assets/audio/pip/"]
const FART_FALLBACK := "res://assets/pip/fart.wav"
const STEP_DB := -6.0
## Footfalls by ground: the kinds of file to look for, best first, in the private folder and then in the repo; and the pitch and dB that
## tell two grounds apart when they share a recording.
const GROUNDS := {
	"stone": {"kinds": ["step_stone", "step_wood"], "pitch": 1.14, "db": 0.0},
	"boards": {"kinds": ["step_boards", "step_wood"], "pitch": 0.84, "db": 1.0},
	"dirt": {"kinds": ["step_dirt", "step_wood"], "pitch": 0.96, "db": -3.0},
	"grass": {"kinds": ["step_grass"], "pitch": 1.0, "db": 0.0},
	"mud": {"kinds": ["step_mud"], "pitch": 1.0, "db": 0.0},
	"water": {"kinds": ["step_water"], "pitch": 1.0, "db": 1.0},
}
const RUN_DB := 2.0

static var _fart_takes: Array[AudioStream] = []
static var _base_farts: Array[AudioStream] = []
static var _rotation: Array[AudioStream] = []   # takes still to be heard this time round
static var _last_fart: AudioStream

var _steps := {}
var _half := -1


## Every take of Pip's fart: the private recordings and the repo's short ones (fart_1 and up), all in one hat.
static func fart_takes() -> Array[AudioStream]:
	if _fart_takes.is_empty():
		for dir in DIRS:
			_fart_takes.append_array(_load_from(dir, "fart"))
		if _fart_takes.is_empty():
			_fart_takes.append_array(_tune_takes())
	return _fart_takes


## The ones tunes are written for: the private recordings, else the repo's long one. Never the random short ones,
## which each have a pitch of their own.
static func _tune_takes() -> Array[AudioStream]:
	if _base_farts.is_empty():
		_base_farts = _load_from(DIRS[0], "fart")
		if _base_farts.is_empty() and ResourceLoader.exists(FART_FALLBACK):
			_base_farts.append(load(FART_FALLBACK) as AudioStream)
	return _base_farts


## The next take in rotation: what every screen and minigame plays for a fart. All of them are heard, in a shuffled
## order, before any comes round again. Ask at the moment of playing; a stream kept in a player never moves on.
static func fart_stream() -> AudioStream:
	if _rotation.is_empty():
		_rotation = fart_takes().duplicate()
		_rotation.shuffle()
		# the new round doesn't open on the one that closed the last
		if _rotation.size() > 1 and _rotation.back() == _last_fart:
			_rotation.reverse()
	_last_fart = null if _rotation.is_empty() else _rotation.pop_back()
	return _last_fart


## For a fart sung to a note: the squeak (else the first) and the pitch that brings it to the repo's long fart's
## own, about 108 Hz, so tunes written for that stay in tune.
static func tuned_fart() -> Array:
	var takes := _tune_takes()
	if takes.size() < 2:
		return [takes[0] if not takes.is_empty() else null, 1.0]
	return [takes[1], 108.0 / 158.0]


func _ready() -> void:
	for ground: String in GROUNDS:
		_steps[ground] = _load_steps(GROUNDS[ground]["kinds"])


## {"takes", "shared"}: shared when it is another ground's recording standing in.
static func _load_steps(kinds: Array) -> Dictionary:
	for dir in DIRS:
		for kind: String in kinds:
			var takes := _load_from(dir, kind)
			if not takes.is_empty():
				return {"takes": takes, "shared": kind != kinds[0]}
	return {"takes": _load_kind("step"), "shared": true}


static func _load_kind(kind: String) -> Array[AudioStream]:
	for dir in DIRS:
		var out := _load_from(dir, kind)
		if not out.is_empty():
			return out
	return []


static func _load_from(dir: String, kind: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	# imported files (and, in a build, their remaps) first, then files the editor has never seen
	var names := Array(ResourceLoader.list_directory(dir))
	for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if not names.has(f):
			names.append(f)
	for f: String in names:
		var base := f.get_basename()
		var named := base == kind or (base.begins_with(kind + "_") and base.trim_prefix(kind + "_").is_valid_int())
		if not (named and f.get_extension() in ["ogg", "wav", "mp3"]):
			continue
		var stream := _load(dir + f)
		if stream != null:
			out.append(stream)
	return out


static func _load(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	match path.get_extension():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null


## `size` over 1 is a held one: deeper, longer and louder.
func fart(size := 1.0) -> void:
	_play([fart_stream()] as Array[AudioStream], randf_range(0.88, 1.15) / pow(size, 0.6), 4.0 * (size - 1.0))


## Call every physics step: a footfall sounds each half of the walk clip, so it keeps time with his legs.
## The loops whose feet are heard. Each is two steps, landing at its start and half way (PipLoops). On tiptoe he makes no sound.
const STEPPING: Array[String] = ["walk", "trot", "run"]


func walk_tick(anim: AnimationPlayer, moving: bool, ground := "grass") -> void:
	if not moving or anim == null or not STEPPING.any(func(k: String) -> bool: return anim.current_animation.contains(k)):
		_half = -1
		return
	var half := int(anim.current_animation_position / maxf(anim.current_animation_length, 0.01) * 2.0)
	if half != _half:
		_half = half
		var how: Dictionary = GROUNDS[ground]
		var shared: bool = _steps[ground]["shared"]
		_play(_steps[ground]["takes"], randf_range(0.92, 1.09) * (float(how["pitch"]) if shared else 1.0),
				STEP_DB + float(how["db"]) + (RUN_DB if anim.current_animation.contains("run") else 0.0))


func _play(from: Array[AudioStream], pitch: float, db: float) -> void:
	if from.is_empty() or from[0] == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = from.pick_random()
	p.pitch_scale = pitch
	p.volume_db = db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
