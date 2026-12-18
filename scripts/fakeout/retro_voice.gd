class_name RetroVoice
extends RefCounted
## Synthesised voices for the fakeout (THE-88): Pip "speaks" a line as a string of square-wave blips, one a letter,
## then it is crushed to a low sample rate and few bits, so each door sounds worse than the last, down to a modem.
## Everything is made in code (no recordings, no audio effects: web builds mix those on the main thread). The
## result is an AudioStreamWAV for a plain AudioStreamPlayer.


## One line as blips. `rate` is the sample rate (Hz), `bits` the bit depth to crush to, `pitch` the base pitch (Hz),
## `modem` 0..1 bends the blips towards the two tones of a modem.
static func speak(text: String, rate: int, bits: int, pitch: float, modem := 0.0) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var seed_value := 17
	for ch in text:
		var code := ch.unicode_at(0)
		if ch == " ":
			_silence(samples, rate, 0.045)
			continue
		if ch in ".,!?:;…-":
			_silence(samples, rate, 0.11)
			continue
		seed_value = (seed_value * 31 + code) % 9973
		var f := pitch * (0.8 + float(code % 9) * 0.07)
		if modem > 0.0:
			f = lerpf(f, 1200.0 if code % 2 == 0 else 2200.0, modem)
		_blip(samples, rate, f, 0.052, 0.34 + 0.2 * float(seed_value % 3) / 2.0, modem)
	return _wav(samples, rate, bits)


## A dial-up screech of `seconds`: a carrier, then bursts of two alternating tones over hiss.
static func modem(seconds: float, rate := 8000, bits := 4) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var n := int(seconds * rate)
	samples.resize(n)
	var phase := 0.0
	var f := 2100.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 56
	for i in n:
		var t := float(i) / rate
		if t > 0.5 and int(t * 24.0) != int((t - 1.0 / rate) * 24.0):
			f = 1200.0 if rng.randf() < 0.5 else 2400.0
		if t > 0.5 and t < seconds - 0.2 and rng.randf() < 0.0007:
			f = 980.0 + rng.randf() * 1500.0
		phase += TAU * f / rate
		var hiss := (rng.randf() - 0.5) * (0.35 if t > 0.5 else 0.05)
		samples[i] = clampf(signf(sin(phase)) * 0.45 + hiss, -1.0, 1.0)
	return _wav(samples, rate, bits)


static func duration(stream: AudioStreamWAV) -> float:
	var bytes_per := 2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1
	return float(stream.data.size()) / float(bytes_per * stream.mix_rate)


static func _silence(samples: PackedFloat32Array, rate: int, seconds: float) -> void:
	var n := int(seconds * rate)
	var old := samples.size()
	samples.resize(old + n)


static func _blip(samples: PackedFloat32Array, rate: int, freq: float, seconds: float, gain: float,
		modem: float) -> void:
	var n := int(seconds * rate)
	var old := samples.size()
	samples.resize(old + n)
	var phase := 0.0
	for i in n:
		var env := minf(float(i) / (rate * 0.004), 1.0) * (1.0 - float(i) / n)
		# Pitch slides down a little through each blip, like a cheap speech chip.
		phase += TAU * freq * (1.0 - 0.25 * float(i) / n) / rate
		var wave := signf(sin(phase))
		if modem > 0.4 and (i / 7) % 2 == 0:
			wave *= 0.5
		samples[old + i] = wave * gain * env


static func _wav(samples: PackedFloat32Array, rate: int, bits: int) -> AudioStreamWAV:
	var steps := float(1 << clampi(bits, 1, 8))
	var data := PackedByteArray()
	data.resize(samples.size())
	for i in samples.size():
		var q := roundf(clampf(samples[i], -1.0, 1.0) * (steps * 0.5 - 1.0)) / (steps * 0.5 - 1.0)
		data[i] = int(roundf(q * 127.0)) & 0xFF  # signed 8-bit, stored as a byte
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
