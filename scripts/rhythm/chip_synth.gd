class_name ChipSynth
extends RefCounted
## Placeholder music for the rhythm prototypes, made in code so it carries no licence at all: a tiny
## chiptune synth that renders a song (a few tracks of notes on a beat grid) into one looping AudioStreamWAV.
## Rendering is done once when a scene starts (about a second for 16 bars). Swap for real music later:
## BeatClock only needs a stream and its bpm.
##
## A song is a Dictionary:
##   bpm: float, beats: int (the loop length),
##   tracks: Array of {wave, vol, notes}, where wave is "square", "pulse", "tri", "saw", "kick", "snare" or "hat",
##   and notes is an Array of [beat, length in beats, midi note]. Drums ignore the midi note.
## `notes_from` turns a compact string into notes (see its comment), so songs read like a step sequencer.

const RATE := 22050


## Renders a whole song to a looping 16-bit mono stream.
static func render(song: Dictionary) -> AudioStreamWAV:
	var spb: float = 60.0 / float(song["bpm"])
	var total := ceili((float(song["beats"]) * spb * RATE))
	var mix := PackedFloat32Array()
	mix.resize(total)
	for track: Dictionary in song["tracks"]:
		var vol: float = track.get("vol", 0.3)
		for n: Array in track["notes"]:
			_add_note(mix, track["wave"], float(n[0]) * spb, float(n[1]) * spb, int(n[2]) if n.size() > 2 else 60, vol)
	return _to_stream(mix, true)


## One sound on its own (a frog's croak, a click), not looping.
static func one_shot(wave: String, midi: int, seconds: float, vol := 0.5) -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(seconds * RATE) + RATE / 10)
	_add_note(mix, wave, 0.0, seconds, midi, vol)
	return _to_stream(mix, false)


## A step string to notes: one character per step of `step` beats (default an eighth note, 0.5).
## For pitched tracks, letters a–g are notes in `octave` (upper case one octave up), "-" holds the
## note before, "." is a rest, and "#" after a letter sharpens it. For drums, any letter or "x" is a hit.
## Example: notes_from("c.e.g.e.", 0.5, 4) is an arpeggio of eighth notes starting on C4.
static func notes_from(steps: String, step := 0.5, octave := 4, start := 0.0) -> Array:
	var names := {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
	var notes: Array = []
	var i := 0
	var beat := start
	while i < steps.length():
		var ch := steps[i]
		if ch == "-" and not notes.is_empty():
			notes[-1][1] += step
		elif ch == "x":
			notes.append([beat, step, 60])
		elif names.has(ch.to_lower()):
			var midi: int = 12 * (octave + 1) + names[ch.to_lower()] + (12 if ch != ch.to_lower() else 0)
			if i + 1 < steps.length() and steps[i + 1] == "#":
				midi += 1
				i += 1
			notes.append([beat, step, midi])
		elif ch == " " or ch == "|":
			i += 1
			continue
		i += 1
		beat += step
	return notes


## The same pattern laid down `times` times, `every` beats apart.
static func repeat(notes: Array, times: int, every: float) -> Array:
	var out: Array = []
	for t in times:
		for n: Array in notes:
			out.append([float(n[0]) + every * t, n[1], n[2]])
	return out


static func midi_hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


static func _add_note(mix: PackedFloat32Array, wave: String, at: float, length: float, midi: int, vol: float) -> void:
	var start := int(at * RATE)
	var hz := midi_hz(midi)
	var n := int(length * RATE)
	match wave:
		"kick":
			n = int(0.22 * RATE)
		"snare":
			n = int(0.16 * RATE)
		"hat":
			n = int(0.05 * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	var phase := 0.0
	for i in n:
		var j := start + i
		if j >= mix.size():
			j -= mix.size()  # wrap the tail of the last note into the loop's start
		var t := float(i) / RATE
		var s := 0.0
		match wave:
			"square", "pulse":
				phase = fmod(phase + hz / RATE, 1.0)
				s = 1.0 if phase < (0.5 if wave == "square" else 0.25) else -1.0
				s *= 0.6
			"tri":
				phase = fmod(phase + hz / RATE, 1.0)
				s = 4.0 * absf(phase - 0.5) - 1.0
			"saw":
				phase = fmod(phase + hz / RATE, 1.0)
				s = (2.0 * phase - 1.0) * 0.6
			"kick":
				# A sine dropping from 150 Hz to 45 Hz.
				var f := 45.0 + 105.0 * exp(-t * 30.0)
				phase = fmod(phase + f / RATE, 1.0)
				s = sin(phase * TAU) * exp(-t * 14.0) * 1.6
			"snare":
				s = (rng.randf() * 2.0 - 1.0) * exp(-t * 22.0) * 0.8
			"hat":
				s = (rng.randf() * 2.0 - 1.0) * exp(-t * 90.0) * 0.5
		if wave in ["square", "pulse", "tri", "saw"]:
			# Short attack and release so notes don't click, and a gentle decay so they pluck.
			var env := minf(1.0, t / 0.006) * minf(1.0, (length - t) / 0.02) * (0.65 + 0.35 * exp(-t * 6.0))
			s *= maxf(env, 0.0)
		mix[j] += s * vol


static func _to_stream(mix: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(mix.size() * 2)
	for i in mix.size():
		bytes.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = mix.size()
	return wav
