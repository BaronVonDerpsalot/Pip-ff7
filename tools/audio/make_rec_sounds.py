#!/usr/bin/env python3
"""Makes the sounds of Monarch's Rec (THE-301): Pip's feet in deep mud (assets/audio/pip/step_mud_1..4.ogg) and a ping pong ball
on a bat and on a table (assets/audio/rec/). Synthesised, so no licence.
    python tools/audio/make_rec_sounds.py assets/audio
Needs numpy and ffmpeg. Private recordings named step_mud*.ogg in local_music/sfx/ are used instead when they are there."""
import subprocess, sys
import numpy as np

SR = 44100
rng = np.random.default_rng(301)


def save(x, path, peak):
    x = (x / np.abs(x).max() * peak).astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=x.tobytes(), check=True)


def squelch():
    """A soft slap in, then the suck of the foot coming out: noise through a resonance that slides up, broken into bubbles."""
    t = np.arange(int(SR * 0.34)) / SR
    noise = rng.standard_normal(t.size)
    slap = np.convolve(noise, np.ones(40) / 40, mode="same") * np.exp(-t * 45) * 5.0
    lo, hi = rng.uniform(170, 230), rng.uniform(520, 760)
    f = lo + (hi - lo) * np.clip((t - 0.07) / 0.2, 0, 1) ** 1.6
    out = np.zeros(t.size)
    y1 = y2 = 0.0
    r = 0.985
    for i in range(t.size):
        y = noise[i] + 2 * r * np.cos(2 * np.pi * f[i] / SR) * y1 - r * r * y2
        y2, y1 = y1, y
        out[i] = y
    out /= np.abs(out).max()
    bubbles = 0.45 + 0.55 * np.sin(2 * np.pi * np.cumsum(rng.uniform(22, 30) + 30 * t) / SR) ** 2
    suck = out * bubbles * np.clip((t - 0.05) / 0.06, 0, 1) * np.clip((0.33 - t) / 0.07, 0, 1)
    return (slap * 0.6 + suck * 0.9) * np.minimum(1.0, t / 0.003)


def knock(freqs, decay, click):
    t = np.arange(int(SR * 0.12)) / SR
    x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * decay * (1 + 0.3 * k)) for k, (f, a) in enumerate(freqs))
    return x + rng.standard_normal(t.size) * np.exp(-t * 900) * click


root = sys.argv[1]
for n in range(1, 5):
    save(squelch(), f"{root}/pip/step_mud_{n}.ogg", 0.6)
save(knock([(980, 1.0), (2150, 0.35)], 75, 0.3), f"{root}/rec/bat.ogg", 0.6)
save(knock([(1480, 1.0), (3300, 0.3)], 95, 0.2), f"{root}/rec/table.ogg", 0.5)
