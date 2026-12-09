"""Makes assets/pip/snore.wav, Pip's placeholder snore (Later: Look and polish) until a real one is recorded or chosen.

One breath of a small creature snoring, as long as PipLive3D.SNORE_PERIOD (3.6 s): a rattling breath in (breath
noise chopped by a soft-palate flutter around 30 Hz, over a low buzz), then a soft breath out with a little
lip "pff" at its start, then quiet. The game plays it once per snore, starting with the breath in.
Run from the repo root: python tools/snore_placeholder.py  (needs numpy).
"""
import wave

import numpy as np

RATE = 44100
LENGTH = 3.6
IN_END = 1.45  # the breath in rises until here (PipLive3D's snore shape peaks at 0.4 of the period)
OUT_END = 2.8
rng = np.random.default_rng(11)

t = np.arange(int(RATE * LENGTH)) / RATE


def smooth(x, n):
    return np.convolve(x, np.ones(n) / n, mode="same")


# Breath in: dark noise, chopped by the flutter, whose rate drifts up a little as he draws in.
flutter_rate = 26 + 6 * np.clip(t / IN_END, 0, 1)
flutter_phase = 2 * np.pi * np.cumsum(flutter_rate) / RATE
flutter = np.clip(np.sin(flutter_phase), 0, 1) ** 1.5
dark = smooth(rng.standard_normal(t.size), 30) * 3.0
buzz = np.sin(2 * np.pi * np.cumsum(70 + 10 * np.sin(2 * np.pi * 0.7 * t)) / RATE)
breath_in = (dark * 0.8 + buzz * 0.35) * flutter
env_in = np.clip(t / IN_END, 0, 1) ** 1.6 * np.clip((IN_END + 0.08 - t) / 0.08, 0, 1)

# Breath out: airy noise, a short lip "pff" at the start, fading out.
airy = smooth(rng.standard_normal(t.size), 6) * 1.2
pff = smooth(rng.standard_normal(t.size), 3) * np.exp(-(((t - IN_END - 0.12) / 0.06) ** 2)) * 0.9
env_out = np.clip((t - IN_END - 0.05) / 0.1, 0, 1) * np.clip((OUT_END - t) / (OUT_END - IN_END - 0.1), 0, 1) ** 1.3
signal = breath_in * env_in + airy * env_out * 0.35 + pff

signal /= np.abs(signal).max()
samples = (signal * 0.7 * 32767).astype(np.int16)

with wave.open("assets/pip/snore.wav", "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(samples.tobytes())
print("wrote assets/pip/snore.wav", samples.size, "samples")
