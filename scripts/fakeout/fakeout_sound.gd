class_name FakeoutSound
extends RefCounted
## The fakeout's music and sound effects (THE-241), made in code like RetroVoice: one jaunty title tune in three states
## of repair, and the doors, thuds and hisses. Slow to build (a second or so in all), so Fakeout makes one a frame.

const BEAT := 0.16  # seconds a step of the tune
## The title tune, in semitones from A4 (99: rest), one number a step. A loop of four bars.
const LEAD := [
	0, 99, 4, 7, 12, 99, 11, 7, 9, 99, 7, 4, 7, 99, 99, 99,
	5, 99, 9, 12, 14, 99, 12, 9, 11, 12, 11, 9, 7, 99, 99, 99,
	0, 99, 4, 7, 12, 99, 16, 14, 12, 99, 9, 12, 14, 99, 99, 99,
	5, 5, 99, 9, 7, 7, 99, 4, 2, 4, 7, 11, 12, 99, 99, 99,
]
const BASS := [0, 0, 5, 7, 0, 5, 5, 0]  # one root for each 8 steps


## The tune, looping. `voices` 1 to 3 (lead, bass, drums), `sour` puts the lead out of tune and off its step.
static func tune(rate: int, bits: int, voices: int, sour: float) -> AudioStreamWAV:
	var step := int(BEAT * rate)
	var out := PackedFloat32Array()
	out.resize(step * LEAD.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var lead := 0.0
	var bass := 0.0
	for s in LEAD.size():
		var note: int = LEAD[s]
		if sour > 0.0 and rng.randf() < sour * 0.4:
			note = 99 if rng.randf() < 0.4 else note + (rng.randi() % 3 - 1)
		var fl := 0.0 if note >= 90 else 440.0 * pow(2.0, (note + rng.randf_range(-0.6, 0.6) * sour) / 12.0) / rate
		var fb := 110.0 * pow(2.0, float(BASS[s / 8]) / 12.0) * (1.0 if s % 2 == 0 else 1.5) / rate
		var drum := voices >= 3 and s % 4 == 2
		var kick := voices >= 3 and s % 8 == 0
		for i in step:
			var t := float(i) / step
			var v := 0.0
			if fl > 0.0:
				lead = fposmod(lead + fl, 1.0)
				v += (0.2 if lead < 0.25 else -0.2) * (1.0 - t * 0.75)
			if voices >= 2:
				bass = fposmod(bass + fb, 1.0)
				v += (absf(bass - 0.5) * 4.0 - 1.0) * 0.24 * (1.0 - t * 0.5)
			if drum:
				v += rng.randf_range(-0.16, 0.16) * maxf(0.0, 1.0 - t * 4.0)
			if kick:
				v += sin(TAU * 60.0 * t * BEAT * (1.6 - t)) * 0.3 * maxf(0.0, 1.0 - t * 1.6)
			out[s * step + i] = v
	var wav := RetroVoice._wav(out, rate, bits)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = out.size()
	return wav


## A sweep from `f0` to `f1` Hz over `seconds`: square (hiss 0) to noise (hiss 1).
static func sweep(f0: float, f1: float, seconds: float, hiss := 0.0, gain := 0.4, rate := 11025, bits := 5) -> AudioStreamWAV:
	var n := int(seconds * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var noise := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in n:
		var t := float(i) / n
		var was := phase
		phase = fposmod(phase + lerpf(f0, f1, t) / rate, 1.0)
		if hiss > 0.0 and phase < was:
			noise = rng.randf_range(-1.0, 1.0)
		out[i] = lerpf(1.0 if phase < 0.5 else -1.0, noise, hiss) * gain * (1.0 - t) * minf(1.0, i / 40.0)
	return RetroVoice._wav(out, rate, bits)


## Breath: soft, looping noise for the blow.
static func breath(seconds := 1.0, rate := 22050) -> AudioStreamWAV:
	var n := int(seconds * rate)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := 0.0
	for i in n:
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.22)
		out[i] = low * 0.8
	var wav := RetroVoice._wav(out, rate, 8)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = n
	return wav


## Everything Fakeout plays, by name.
static func makers() -> Dictionary:
	return {
		"tune_good": func() -> AudioStreamWAV: return tune(22050, 7, 3, 0.0),
		"tune_mid": func() -> AudioStreamWAV: return tune(11025, 4, 3, 0.35),
		"tune_bad": func() -> AudioStreamWAV: return tune(5512, 3, 1, 1.0),
		"door": func() -> AudioStreamWAV: return sweep(180.0, 520.0, 0.35, 0.0, 0.3),
		"slam": func() -> AudioStreamWAV: return sweep(900.0, 60.0, 0.32, 1.0, 0.7),
		"thud": func() -> AudioStreamWAV: return sweep(160.0, 40.0, 0.25, 0.3, 0.7),
		"ding": func() -> AudioStreamWAV: return sweep(880.0, 1320.0, 0.22, 0.0, 0.3),
		"buzz": func() -> AudioStreamWAV: return sweep(120.0, 70.0, 0.5, 0.0, 0.4),
		"fall": func() -> AudioStreamWAV: return sweep(1100.0, 90.0, 1.0, 0.0, 0.3),
		"step": func() -> AudioStreamWAV: return sweep(240.0, 120.0, 0.05, 0.4, 0.25),
		"breath": func() -> AudioStreamWAV: return breath(),
		"modem": func() -> AudioStreamWAV: return RetroVoice.modem(2.6),
	}
