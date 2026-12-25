class_name PipVoice
extends RefCounted
## Pip's own voice, recorded by the user in the voice studio. His hellos and what he says about his farts are lines in
## assets/voice/pip_lines.json, which the studio reads too: `say_for` picks one that suits, never the same one again until the others have
## had a go, and gives back its words to show. A line with no recording is never picked. Takes are <line id>_1.ogg, _2 ... in
## assets/audio/pip/ (tools/voice/studio/use_takes.py), or in local_music/sfx/, which is private and wins. Recipe: docs/recipes/hello.md.

const LINES := "res://assets/voice/pip_lines.json"
const SUITED := 0.6   ## how often a hello is one meant for just that person, when there is one

static var _lines: Array = []   # the lines with a recording: {"say", "when", "paths"}
static var _heard := {}         # the words of a line -> times said
static var _talking: AudioStreamPlayer
static var _takes := {}
static var _last := {}
static var _quiet_until := {}


## Says a hello from `host` (any node in the tree). `suits` are the `when`s that fit who it's to ("frog", "id:mistle"), used at
## level 1 only. Gives back {"say": the words, "secs": how long they take}.
static func hello(host: Node, level: int, suits: Array = []) -> Dictionary:
	if level == 1 and randf() < SUITED:
		var fits := suits.filter(func(w: String) -> bool: return has(w))
		if not fits.is_empty():
			return say_for(host, String(fits.pick_random()))
	return say_for(host, "hello%d" % clampi(level, 1, 3))


## Says one of the recorded lines for `when`, over anything he was still saying. Empty when there isn't one.
static func say_for(host: Node, when: String, db := 0.0) -> Dictionary:
	var from := _for(when)
	if from.is_empty() or host == null or not host.is_inside_tree():
		return {}
	var least: int = from.map(func(l: Dictionary) -> int: return int(_heard.get(l["say"], 0))).min()
	var line: Dictionary = from.filter(func(l: Dictionary) -> bool: return int(_heard.get(l["say"], 0)) == least).pick_random()
	_heard[line["say"]] = least + 1
	var stream := PipSounds._load(String((line["paths"] as Array).pick_random()))
	if stream == null:
		return {}
	if talking():
		_talking.stop()
		_talking.queue_free()
	_talking = _play_stream(host, stream, 1.0, db)
	return {"say": line["say"], "secs": stream.get_length()}


## A line's words without its stage directions: "(whispered) Hello!" shows as "Hello!".
static func shown(say: String) -> String:
	var bare := RegEx.create_from_string("\\([^)]*\\)").sub(say, "", true).strip_edges()
	return bare if bare != "" else "Hahaha!"


static func talking() -> bool:
	return is_instance_valid(_talking) and _talking.playing


## Whether anything is recorded for this.
static func has(when: String) -> bool:
	return not _for(when).is_empty()


static func _for(when: String) -> Array:
	if _lines.is_empty():
		_lines = recorded(read_lines(), _files())
	return _lines.filter(func(l: Dictionary) -> bool: return (l["when"] as Array).has(when))


## Every line in the file, recorded or not.
static func read_lines() -> Array:
	var out := []
	for part: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(LINES)) as Dictionary)["parts"]:
		out.append_array(part["lines"])
	return out


## Those of `lines` with takes among `files` (line id -> paths).
static func recorded(lines: Array, files: Dictionary) -> Array:
	var out := []
	for l: Dictionary in lines:
		if files.has(l["id"]):
			out.append({"say": l["say"], "when": l["when"], "paths": files[l["id"]]})
	return out


## Line id -> its takes. The folders are read once, and each take is loaded when it is first said.
static func _files() -> Dictionary:
	var out := {}
	for dir in PipSounds.DIRS:
		var here := {}
		var names := Array(ResourceLoader.list_directory(dir))
		for f in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
			if not names.has(f):
				names.append(f)
		for f: String in names:
			var base := f.get_basename()
			if f.get_extension() in ["ogg", "wav", "mp3"] and base.get_slice("_", base.get_slice_count("_") - 1).is_valid_int():
				var id := base.left(base.rfind("_"))
				if not here.has(id):
					here[id] = []
				(here[id] as Array).append(dir + f)
		out.merge(here)   # the private folder is first, and wins
	return out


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
	_play_stream(host, from[i], pitch, db)


static func _play_stream(host: Node, stream: AudioStream, pitch: float, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = db
	p.bus = GameSettings.bus("Voice")
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p
