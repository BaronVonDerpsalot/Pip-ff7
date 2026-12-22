#!/usr/bin/env python3
"""Makes Pip's stand-in footsteps: four soft, dull pats (assets/audio/pip/step_1..4.ogg). Synthesised, so no licence.
    python tools/audio/make_step_sounds.py assets/audio/pip
Needs numpy and ffmpeg. Other sounds go in local_music/sfx/ (docs/recipes/music.md)."""
import subprocess, sys
import numpy as np

SR = 44100
rng = np.random.default_rng(246)
for n in range(1, 5):
    t = np.arange(int(SR * 0.13)) / SR
    noise = rng.standard_normal(t.size)
    k = int(rng.integers(14, 24))  # a moving average takes the hiss off
    noise = np.convolve(noise, np.ones(k) / k, mode="same")
    thud = np.sin(2 * np.pi * rng.uniform(75, 105) * t) * np.exp(-t * 55)
    pat = noise / np.abs(noise).max() * np.exp(-t * 38) * 0.8 + thud * 0.6
    pat *= np.minimum(1.0, t / 0.004)
    pat = (pat / np.abs(pat).max() * 0.6).astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", "%s/step_%d.ogg" % (sys.argv[1], n)], input=pat.tobytes(), check=True)
