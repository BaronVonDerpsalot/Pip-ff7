class_name Babble
extends Node
## Sims-style gibberish: a character "says" a line by stringing together random syllables of Mike's
## recorded voice, already pitch- and formant-shifted for that character by tools/voice/build_banks.py.
## Banks live in res://assets/voice/<character>/<bank>.ogg with an index <bank>.json; the presets
## (speed, default mood) in res://assets/voice/presets.json. Script and recording notes: docs/audio/voice-scripts.md.

const ROOT := "res://assets/voice/"
const SYLLABLES_PER_LETTER := 0.22  # roughly one unit (1 to 2 syllables) per four or five letters
const MAX_UNITS := 24

static var _presets: Dictionary = {}
static var _banks: Dictionary = {}  # "mole/grumpy" -> {"stream": AudioStream, "units": Array}

var _player: AudioStreamPlayer
var _run := 0  # bumped on every say/stop, so an older line's timers give up


## True if `character` has a voice (a folder of banks and a preset).
static func has_voice(character: String) -> bool:
	return _preset(character) != {}


## Speaks `text` as babble. mood "" uses the character's default mood; a mood with no bank falls back to it.
func say(character: String, text: String, mood := "") -> void:
	stop()
	var preset := _preset(character)
	if preset.is_empty():
		return
	var bank := _bank(character, mood if mood != "" else str(preset.get("mood", "neutral")))
	if bank.is_empty():
		bank = _bank(character, str(preset.get("mood", "neutral")))
	if bank.is_empty() or bank.units.is_empty():
		return
	_player.stream = bank.stream
	var rate := float(preset.get("rate", 1.0))
	var run := _run
	for clause in _clauses(text):
		var count := clampi(roundi(clause.letters * SYLLABLES_PER_LETTER), 1, MAX_UNITS)
		for unit in _pick(bank.units, count, clause.end):
			if run != _run or not is_inside_tree():
				return
			var pitch := randf_range(0.96, 1.04)
			_player.pitch_scale = pitch
			_player.play(unit.s)
			var length: float = (unit.e - unit.s) / pitch
			await get_tree().create_timer(length + 0.01 / rate).timeout
			_player.stop()
			# Units ending a recorded phrase get a breath after them, mid-phrase ones run straight on.
			await get_tree().create_timer((0.06 if unit.get("last", false) else 0.0) / rate).timeout
		if run != _run or not is_inside_tree():
			return
		await get_tree().create_timer({",": 0.16, ";": 0.2, ":": 0.2}.get(clause.end, 0.32) / rate).timeout


## Plays one noise (laughs, gasps, hmms, effort, pain, reactions, body, sighs) in the character's voice.
func react(character: String, kind: String) -> void:
	stop()
	var bank := _bank(character, kind)
	if bank.is_empty() or bank.units.is_empty():
		return
	var unit: Dictionary = bank.units.pick_random()
	var run := _run
	_player.stream = bank.stream
	_player.pitch_scale = 1.0
	_player.play(unit.s)
	await get_tree().create_timer(unit.e - unit.s).timeout
	if run == _run and is_inside_tree():
		_player.stop()


func stop() -> void:
	_run += 1
	if _player:
		_player.stop()


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)


## Splits text at punctuation into clauses: {"letters": int, "end": the punctuation mark, or "."}.
static func _clauses(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var letters := 0
	for c in text:
		if c in ",.!?;:—…":
			if letters > 0:
				out.append({"letters": letters, "end": c})
			letters = 0
		elif c.is_valid_identifier() or c.is_valid_int():
			letters += 1
	if letters > 0:
		out.append({"letters": letters, "end": "."})
	return out


## Picks `count` units as runs of 1 to 3 neighbours from one recorded phrase, so the babble keeps the
## flow of real speech. The clause's last unit rises for a question and falls otherwise.
static func _pick(units: Array, count: int, end: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	while out.size() < count - 1:
		var i := randi() % units.size()
		var run_len := mini(randi_range(1, 3), count - 1 - out.size())
		for k in run_len:
			if i + k >= units.size() or units[i + k].phrase != units[i].phrase:
				break
			out.append(units[i + k])
	var enders := units.filter(func(u: Dictionary) -> bool:
		return u.slope > 0.15 if end == "?" else u.get("last", false) and u.slope < 0.0)
	out.append(enders.pick_random() if not enders.is_empty() else units.pick_random())
	return out


static func _preset(character: String) -> Dictionary:
	if _presets.is_empty():
		var file := FileAccess.open(ROOT + "presets.json", FileAccess.READ)
		if file:
			_presets = JSON.parse_string(file.get_as_text()).get("characters", {})
	return _presets.get(character.to_lower(), {})


static func _bank(character: String, name: String) -> Dictionary:
	var key := character.to_lower() + "/" + name
	if not _banks.has(key):
		var base := ROOT + key
		if not ResourceLoader.exists(base + ".ogg") or not FileAccess.file_exists(base + ".json"):
			_banks[key] = {}
		else:
			var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
			_banks[key] = {"stream": load(base + ".ogg"), "units": index.units}
	return _banks[key]
