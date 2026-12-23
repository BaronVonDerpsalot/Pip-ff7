class_name PipSounds
extends Node
## Pip's farts and footsteps in the 3D worlds. To swap a sound, put fart.ogg, step_wood.ogg or step_grass.ogg (or wav
## or mp3, or numbered takes such as step_wood_2.ogg, picked between at random) in local_music/sfx/ (private: never
## committed). Without them the repo's own play: assets/pip/fart.wav and assets/audio/pip/step_*.ogg.

const DIRS: Array[String] = ["res://local_music/sfx/", "res://assets/audio/pip/"]
const FART_FALLBACK := "res://assets/pip/fart.wav"
const STEP_DB := -6.0

static var _fart_takes: Array[AudioStream] = []

var _farts: Array[AudioStream] = []
## Footfalls by ground: "wood" (the streets, squares and boardwalks), "grass" and "mud" (Monarch's Rec).
var _steps := {}
var _half := -1


## Every take of Pip's fart: the private recordings, else the repo's own.
static func fart_takes() -> Array[AudioStream]:
	if _fart_takes.is_empty():
		_fart_takes = _load_kind("fart")
		if _fart_takes.is_empty() and ResourceLoader.exists(FART_FALLBACK):
			_fart_takes.append(load(FART_FALLBACK) as AudioStream)
	return _fart_takes


## One take at random: what every screen and minigame plays for a fart.
static func fart_stream() -> AudioStream:
	return fart_takes().pick_random() if not fart_takes().is_empty() else null


## For a fart sung to a note: the squeak (else the repo's fart) and the pitch that brings it to the repo fart's
## own, about 108 Hz, so tunes written for that stay in tune.
static func tuned_fart() -> Array:
	var takes := fart_takes()
	if takes.size() < 2:
		return [fart_stream(), 1.0]
	return [takes[1], 108.0 / 158.0]


func _ready() -> void:
	_farts = fart_takes()
	for ground: String in ["wood", "grass", "mud"]:
		var takes := _load_kind("step_" + ground)
		_steps[ground] = takes if not takes.is_empty() else _load_kind("step")


static func _load_kind(kind: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for dir in DIRS:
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
		if not out.is_empty():
			break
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


func fart() -> void:
	_play(_farts, randf_range(0.88, 1.15), 0.0)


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
		_play(_steps[ground], randf_range(0.9, 1.12), STEP_DB)


func _play(from: Array[AudioStream], pitch: float, db: float) -> void:
	if from.is_empty():
		return
	var p := AudioStreamPlayer.new()
	p.stream = from.pick_random()
	p.pitch_scale = pitch
	p.volume_db = db
	p.bus = GameSettings.bus("Effects")
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
