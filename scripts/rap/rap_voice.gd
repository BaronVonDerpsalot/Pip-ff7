class_name RapVoice
extends AudioStreamPlayer
## Pip's rapping voice: fourteen syllables cut from his own recordings and bent on to notes (tools/music/rap_voice.py). They
## aren't the words, but each syllable gets the one with the nearest vowel, so rhymes sound like rhymes. One at a time, as a
## mouth would: each cuts off the one before.

const FILE := "res://assets/music/rap/voice/%s_%d.ogg"
const NOTES: Array[int] = [2, 7, 12]   # the ones there are recordings of, in semitones above middle C
const HAS: Array[String] = ["hoy", "hel", "lo", "hi", "ya", "pip", "oh", "no", "yes", "sor", "ree", "uh", "ohh", "yay"]
## What the vowels in the middle of a word sound like, and what they do at the end of one or before a silent e.
const MIDDLE := {
	"a": "ya", "e": "hel", "i": "pip", "o": "sor", "u": "uh", "y": "pip", "ee": "ree", "ea": "ree", "ie": "ree", "ei": "ree", "ai": "yay",
	"ay": "yay", "ey": "yay", "oi": "hoy", "oy": "hoy", "oo": "ohh", "ou": "ohh", "ui": "ohh", "oa": "oh", "au": "sor",
}
const END := {"a": "uh", "e": "ree", "i": "hi", "o": "ohh", "y": "ree"}
const LONG := {"a": "yay", "e": "ree", "i": "hi", "o": "oh", "u": "ohh", "y": "hi"}
const VOWELS := "aeiouy"

var _sounds := {}


func _init() -> void:
	bus = GameSettings.bus("Voice")
	for sound in HAS:
		for note in NOTES:
			_sounds[FILE % [sound, note]] = load(FILE % [sound, note])


## Raps a syllable on a note, in semitones above middle C.
func sing(sound: String, note: int, db: float) -> void:
	var from := NOTES[0]
	for one in NOTES:
		if absi(one - note) < absi(from - note):
			from = one
	stream = _sounds[FILE % [sound, from]]
	pitch_scale = pow(2.0, (note - from) / 12.0)
	volume_db = db
	play()


## A sound of his for each of a word's syllables.
static func sounds(word: String) -> Array[String]:
	var w := ""
	for c in word.to_lower().replace("'s", ""):
		if c >= "a" and c <= "z":
			w += c
	var want := RapWords.syllables(word)
	var out: Array[String] = []
	var i := 0
	while i < w.length() and out.size() < want:
		if w[i] not in VOWELS or (i == 0 and w[i] == "y" and w.length() > 1):
			i += 1
			continue
		var start := i
		while i < w.length() and w[i] in VOWELS:
			i += 1
		out.append(_vowel(w, start, i, want))
	while out.size() < want:
		out.append("uh")
	return out


static func _vowel(w: String, start: int, end: int, syllables: int) -> String:
	var v := w.substr(start, end - start)
	var after := w.substr(end)
	if w in ["a", "the"]:
		return "uh"
	var got: String = MIDDLE.get(v, MIDDLE[v[0]])
	if after.begins_with("gh") and v == "i" or v == "y" and after == "" and syllables == 1:
		got = "hi"
	elif after == "" and END.has(v):
		got = END[v]
	elif after.length() == 2 and after[1] == "e" and LONG.has(v) and after[0] != "r":
		got = LONG[v]
	elif v == "o" and after.begins_with("w"):
		got = "oh"
	elif v == "a" and (after.begins_with("w") or after.begins_with("ll")) or v == "o" and after.begins_with("r"):
		got = "sor"
	elif v in ["e", "i", "u"] and after.begins_with("r"):
		got = "uh"
	elif v == "e" and after.begins_with("s"):
		got = "yes"
	if got == "oh" and start > 0 and w[start - 1] in "nl":
		got = "no" if w[start - 1] == "n" else "lo"
	return got
