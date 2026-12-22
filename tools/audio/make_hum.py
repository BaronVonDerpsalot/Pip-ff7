#!/usr/bin/env python3 -I
"""Makes the hums a player follows in Wickwater's reeds: three tadpoles and one fat green reed. All synthesised here, so
nothing is owed to anyone. The three tadpoles hum one tune in three parts, over the same 9.6 seconds, so two heard at
once are in harmony. Needs numpy and ffmpeg.   python3 -I tools/audio/make_hum.py [out_folder]
"""
import os, subprocess, sys
import numpy as np

SR = 32000
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/ambience"
BEAT = 0.6
# (midi note, beats); None rests. 16 beats each.
PARTS = {
    "hum_tadpole_1": [(76, 1), (79, 1), (81, 2), (79, 1), (76, 1), (74, 2), (76, 1), (79, 1), (76, 1), (74, 1), (72, 3), (None, 1)],
    "hum_tadpole_2": [(72, 2), (76, 2), (76, 1), (72, 1), (71, 2), (72, 2), (72, 1), (71, 1), (67, 3), (None, 1)],
    "hum_tadpole_3": [(69, 1), (None, 1), (69, 1), (72, 1), (67, 2), (67, 1), (None, 1), (69, 1), (None, 1), (67, 1), (65, 1), (64, 3), (None, 1)],
    "hum_reed": [(48, 6), (None, 1), (50, 1), (48, 7), (None, 1)],
}


def hum(notes, seed, reed):
    rng = np.random.default_rng(seed)
    n = int(16 * BEAT * SR)
    freq, amp = np.zeros(n), np.zeros(n)
    at, last = 0, None
    for midi, beats in notes:
        m = int(round(beats * BEAT * SR))
        if midi is not None:
            f = 440 * 2 ** ((midi - 69) / 12)
            t = np.arange(m) / SR
            glide = np.exp(-t / 0.05) * (0.0 if last is None else np.log(last / f))   # slides from the last note, as a hum does
            freq[at:at + m] = f * np.exp(glide)
            env = np.minimum(1, t / 0.07) * np.minimum(1, (m / SR - t) / 0.12)
            amp[at:at + m] = env * (0.82 + 0.18 * np.exp(-t / 0.3))
            last = f
        else:
            freq[at:at + m] = last or 220
        at += m
    t = np.arange(n) / SR
    wob = 1 + (0.004 if reed else 0.011) * np.sin(2 * np.pi * (3.1 if reed else 5.6) * t + seed)
    phase = 2 * np.pi * np.cumsum(freq * wob) / SR
    # A closed mouth: strong first harmonic, little above. The reed buzzes more.
    harm = [1, 0.55, 0.4, 0.3, 0.2, 0.14, 0.1] if reed else [1, 0.32, 0.12, 0.05]
    x = sum(a * np.sin((k + 1) * phase + k) for k, a in enumerate(harm))
    breath = np.convolve(rng.standard_normal(n), np.ones(9) / 9, "same") * 0.05
    x = (x + breath) * amp
    return x * 10 ** (-20 / 20) / np.sqrt(np.mean(x ** 2))


for i, (name, notes) in enumerate(PARTS.items()):
    assert sum(b for _, b in notes) == 16, name
    x = np.tanh(hum(notes, i + 1, name == "hum_reed") * 1.2) / 1.2
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "3", path], input=x.astype(np.float32).tobytes(), check=True)
    print("%s  %.2f s  peak %.2f" % (path, len(x) / SR, np.abs(x).max()))
