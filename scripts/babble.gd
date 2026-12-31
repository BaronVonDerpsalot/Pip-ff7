class_name Babble
extends Node
## Sims-style gibberish: a character "says" a line in ready-built phrases of nonsense, chopped from free CC0
## voice packs and treated per character by tools/voice/pack_voices.py (docs/audio/voice-packs.md). Banks of
## loose syllables from a player's own recordings (tools/voice/build_banks.py) still play too.
## Banks live in res://assets/voice/<character>/<bank>.ogg with an index <bank>.json; the presets
## (speed, default mood) in res://assets/voice/presets.json. Script and recording notes: docs/audio/voice-scripts.md.

const ROOT := "res://assets/voice/"
const SYLLABLES_PER_LETTER := 0.22  # roughly one unit (1 to 2 syllables) per four or five letters
const MAX_UNITS := 24
## Voices that don't say a phrase again until several others have gone by. Only the ones the user has asked about, so that the
## voices they already know sound as they did.
const NO_REPEATS: Array[String] = ["tad"]
const RECENT := 8

static var _recent: Dictionary = {}  # voice -> where its last RECENT phrases start
static var _presets: Dictionary = {}
static var _aliases: Dictionary = {}  # speaker name -> voice (presets.json "aliases")
static var _levels: Dictionary = {}  # "mole/grumpy" -> dB that evens the voices out (tools/voice/level_banks.py)
static var _banks: Dictionary = {}  # "mole/grumpy" -> {"stream": AudioStream, "units": Array}

var _players: Array[AudioStreamPlayer] = []  # two, so each run fades out under the start of the next
var _tweens: Array[Tween] = [null, null]
var _dbs: Array[float] = [0.0, 0.0]
var _next := 0
var _speaking := false

## Who gives way to whom, and how far the music sinks (SoundMix).
var rank := SoundMix.Rank.OWN
var _run := 0  # bumped on every say/stop, so an older line's timers give up

const FADE_IN := 0.03
const FADE_OUT := 0.07
const OVERLAP := 0.05


## True if `character` has a voice (a folder of banks and a preset).
static func has_voice(character: String) -> bool:
	return _preset(voice_of(character)) != {}


## The voice a speaker uses: their own preset, else the one presets.json's "aliases" names for them (a named villager
## such as Nutley speaks with the squirrel voice), else their own name.
static func voice_of(speaker: String) -> String:
	_preset(speaker)  # loads the presets
	var key := speaker.to_lower()
	if _presets.has(key):
		return key
	return str(_aliases.get(key, key))


## Speaks `text` as babble. mood "" uses the character's default mood; a mood with no bank falls back to it.
## Words in {braces} play unmangled if the character's "keep" bank has them (recorded with tools/voice/recorder.html).
func say(speaker: String, text: String, mood := "") -> void:
	stop()
	var character := voice_of(speaker)
	var preset := _preset(character)
	if preset.is_empty():
		return
	var bank := _bank(character, mood if mood != "" else str(preset.get("mood", "neutral")))
	if bank.is_empty():
		bank = _bank(character, str(preset.get("mood", "neutral")))
	if bank.is_empty() or bank.units.is_empty():
		return
	if not SoundMix.take(self):
		return   # somebody more important is speaking: the words are up, and that will do
	_speaking = true
	var keep := _bank(character, "keep")
	var rate := float(preset.get("rate", 1.0))
	var run := _run
	for part in _parts(text):
		if part.kept != "":
			var unit := _kept_unit(keep, part.kept)
			if not unit.is_empty():
				var length := _play(keep, unit.s, unit.e, 1.0)
				await get_tree().create_timer(length + 0.1 / rate).timeout
				if run != _run or not is_inside_tree():
					return
				continue
			part.text = part.kept  # no recording of it: babble it like any other word
		for clause in _clauses(part.text):
			if bank.kind == "phrases":
				var fresh: Array = bank.units
				if character in NO_REPEATS:
					var lately: Array = _recent.get(character, [])
					fresh = bank.units.filter(func(u: Dictionary) -> bool: return not lately.has(u.s))
				for unit in _pick_phrases(fresh, clause.letters * 0.075 / rate, clause.end == "?", character in NO_REPEATS):
					if run != _run or not is_inside_tree():
						return
					var length := _play(bank, unit.s, unit.e, randf_range(0.97, 1.03))
					if character in NO_REPEATS:
						_recent[character] = (_recent.get(character, []) + [unit.s]).slice(-RECENT)
					await get_tree().create_timer(length + 0.1 / rate).timeout
			else:
				for r in _plan(bank.units, clampi(roundi(clause.letters * SYLLABLES_PER_LETTER), 1, MAX_UNITS), clause.end):
					if run != _run or not is_inside_tree():
						return
					var first: Dictionary = bank.units[r.x]
					var last: Dictionary = bank.units[r.y]
					# A run ending a recorded phrase keeps its natural tail; one stopping mid-phrase fades
					# out over the start of the next syllable instead of cutting at the dip.
					var end: float = last.get("phrase_end", last.e) if last.get("last", false) else last.e + FADE_OUT * 0.5
					var length := _play(bank, first.s, end, randf_range(0.97, 1.03))
					await get_tree().create_timer(maxf(0.05, length - OVERLAP / rate)).timeout
			if run != _run or not is_inside_tree():
				return
			await get_tree().create_timer({",": 0.14, ";": 0.18, ":": 0.18}.get(clause.end, 0.28) / rate).timeout
	if run == _run:
		_speaking = false


## The text shown to the player: `text` without the braces that mark kept words.
static func shown(text: String) -> String:
	return text.replace("{", "").replace("}", "")


## Plays one noise (laughs, gasps, hmms, effort, pain, reactions, body, sighs) in the character's voice.
func react(character: String, kind: String) -> void:
	stop()
	var bank := _bank(character, kind)
	if bank.is_empty() or bank.units.is_empty():
		return
	if not SoundMix.take(self):
		return
	var unit: Dictionary = bank.units.pick_random()
	_play(bank, unit.s, unit.e, 1.0)


func speaking() -> bool:
	return _speaking or _players.any(func(p: AudioStreamPlayer) -> bool: return p.playing)


func stop() -> void:
	_run += 1
	_speaking = false
	for i in _players.size():
		_fade(i, 0.0, 0.04, true)


func _ready() -> void:
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = GameSettings.bus("Voice")
		add_child(p)
		_players.append(p)


## Plays the bank from `from` to `to` (seconds) on the next free player with soft edges. Returns its length.
func _play(bank: Dictionary, from: float, to: float, pitch: float) -> float:
	var i := _next
	_next = 1 - _next
	var p := _players[i]
	if _tweens[i]:
		_tweens[i].kill()
	p.stream = bank.stream
	_dbs[i] = float(bank.get("db", 0.0)) + float(SoundMix.VOICE_DB[rank])
	p.pitch_scale = pitch
	p.volume_db = -60.0
	p.play(from)
	var length := (to - from) / pitch
	var t := create_tween()
	_tweens[i] = t
	t.tween_method(_set_gain.bind(i), 0.0, 1.0, FADE_IN)
	t.tween_interval(maxf(0.0, length - FADE_IN - FADE_OUT))
	t.tween_method(_set_gain.bind(i), 1.0, 0.0, FADE_OUT)
	t.tween_callback(p.stop)
	return length


func _fade(i: int, to: float, time: float, then_stop: bool) -> void:
	var p := _players[i]
	if not p.playing:
		return
	if _tweens[i]:
		_tweens[i].kill()
	var t := create_tween()
	_tweens[i] = t
	t.tween_method(_set_gain.bind(i), db_to_linear(p.volume_db - _dbs[i]), to, time)
	if then_stop:
		t.tween_callback(p.stop)


func _set_gain(gain: float, i: int) -> void:
	_players[i].volume_db = linear_to_db(maxf(gain, 0.001)) + _dbs[i]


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


## Plans `count` units as runs (Vector2i first..last index) of 1 to 2 neighbours from one recorded
## phrase, so most of what plays is continuous speech. The last run ends on a unit that rises for a
## question and ends a recorded phrase otherwise.
static func _plan(units: Array, count: int, end: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var enders: Array[int] = []
	for i in units.size():
		var u: Dictionary = units[i]
		if (u.slope > 0.15 if end == "?" else u.get("last", false)):
			enders.append(i)
	var ender: int = enders.pick_random() if not enders.is_empty() else randi() % units.size()
	var left := count
	while left > 0:
		var n := mini(randi_range(1, 2), left)
		left -= n
		var last := ender if left == 0 else randi() % units.size()
		var first := last
		while first > 0 and last - first + 1 < n and units[first - 1].phrase == units[last].phrase:
			first -= 1
		out.append(Vector2i(first, last))
	return out


## Splits text into babbled parts and {kept} words: [{"text": String, "kept": String}].
static func _parts(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rest := text
	while true:
		var a := rest.find("{")
		var b := rest.find("}", a + 1) if a >= 0 else -1
		if a < 0 or b < 0:
			out.append({"text": rest, "kept": ""})
			break
		out.append({"text": rest.left(a), "kept": ""})
		out.append({"text": "", "kept": rest.substr(a + 1, b - a - 1)})
		rest = rest.substr(b + 1)
	return out


static func _kept_unit(keep: Dictionary, word: String) -> Dictionary:
	if keep.is_empty():
		return {}
	var key := ""
	for c in word.to_lower():
		if c.is_valid_identifier() or c.is_valid_int():
			key += c
	for unit in keep.units:
		if unit.get("word", "") == key:
			return unit
	return {}


## Whole recorded phrases adding up to about `seconds`: up to four, the last a question if asked.
static func _pick_phrases(units: Array, seconds: float, question: bool, once := false) -> Array[Dictionary]:
	var enders := units.filter(func(u: Dictionary) -> bool: return u.question == question)
	var last: Dictionary = (enders if not enders.is_empty() else units).pick_random()
	var out: Array[Dictionary] = []
	var left: float = seconds - (last.e - last.s)
	var fillers := units.filter(func(u: Dictionary) -> bool: return not u.question and not (once and u.s == last.s))
	while left > 0.3 and out.size() < 3 and not fillers.is_empty():
		var fits := fillers.filter(func(u: Dictionary) -> bool: return u.e - u.s <= left + 0.3)
		var pick: Dictionary = fits.pick_random() if not fits.is_empty() else fillers.reduce(
			func(a: Dictionary, b: Dictionary) -> Dictionary: return a if a.e - a.s < b.e - b.s else b)
		out.append(pick)
		if once:
			fillers.erase(pick)
		left -= pick.e - pick.s + 0.1
	out.append(last)
	return out


static func _preset(character: String) -> Dictionary:
	if _presets.is_empty():
		var file := FileAccess.open(ROOT + "presets.json", FileAccess.READ)
		if file:
			var all: Dictionary = JSON.parse_string(file.get_as_text())
			_presets = all.get("characters", {})
			_aliases = all.get("aliases", {})
	return _presets.get(character.to_lower(), {})


static func _bank(character: String, name: String) -> Dictionary:
	var key := character.to_lower() + "/" + name
	if not _banks.has(key):
		var base := ROOT + key
		if not ResourceLoader.exists(base + ".ogg") or not FileAccess.file_exists(base + ".json"):
			_banks[key] = {}
		else:
			var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
			_banks[key] = {"stream": load(base + ".ogg"), "units": index.units, "kind": index.get("kind", "speech"), "db": _level(key)}
	return _banks[key]


static func _level(key: String) -> float:
	if _levels.is_empty():
		_levels = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "levels.json"))
	return float(_levels.get(key, 0.0))
