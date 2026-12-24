class_name PipVoice
extends RefCounted
## Pip's own voice: his hellos, in three levels of cheek (THE-251). Each level plays one of its takes at random, never the
## same one twice running. The takes in assets/audio/pip/ are the user's own (tools/voice/studio/use_takes.py). To try others privately,
## drop hello_l1_1.wav, hello_l1_2.wav ... (the voice studio's line ids, so hello_l2_*, hello_l3_* and hello_hi_* too)
## into local_music/sfx/, which is private and wins over them, or replace the files here. Recipe: docs/recipes/hello.md.

const KINDS := {1: ["hello_l1", "hello_hi"], 2: ["hello_l2"], 3: ["hello_l3"]}
const WORDS := {1: ["Hello!", "Hiya!", "Oh, hello!"], 2: ["Hel-LOOO?", "Helloooo?", "I said hello."], 3: ["HELLO!?!", "HELL-OOOO!", "OI! HELLO!"]}

static var _takes := {}
static var _last := {}
static var _quiet_until := {}


## Says a hello from `host` (any node in the tree).
static func hello(host: Node, level: int) -> void:
	play(host, _kinds(level), 1.0, 0.0)


## His noises as he goes about (jumping, a splash, a game won): one of `kinds`, `chance` of the time, and not again
## within `rest` seconds, so none of them wears thin.
static func now(host: Node, kinds: Array, chance := 1.0, rest := 0.0, db := -2.0) -> void:
	var key := ",".join(kinds)
	var at := Time.get_ticks_msec() / 1000.0
	if host == null or not host.is_inside_tree() or at < float(_quiet_until.get(key, 0.0)) or randf() >= chance:
		return
	_quiet_until[key] = at + rest
	play(host, kinds, 1.0, db)


## Plays one take of any of these kinds of file (PipSounds' folders and naming).
static func play(host: Node, kinds: Array, pitch: float, db: float) -> void:
	var key := ",".join(kinds)
	if not _takes.has(key):
		var found: Array[AudioStream] = []
		for kind: String in kinds:
			found.append_array(PipSounds._load_kind(kind))
		_takes[key] = found
	var from: Array = _takes[key]
	if from.is_empty():
		return
	var i := randi() % from.size()
	if from.size() > 1 and i == int(_last.get(key, -1)):
		i = (i + 1) % from.size()
	_last[key] = i
	var p := AudioStreamPlayer.new()
	p.stream = from[i]
	p.pitch_scale = pitch
	p.volume_db = db
	p.bus = GameSettings.bus("Voice")
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func _kinds(level: int) -> Array:
	return KINDS[clampi(level, 1, 3)]
