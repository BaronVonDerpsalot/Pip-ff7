"""Makes assets/pip/fart.wav, the placeholder fart (M6) until a real one is recorded or chosen.

A buzzing pulse wave around 90 Hz with a wandering pitch, a flutter in its loudness, some breath noise
and a sputter at the end. Run from the repo root: python tools/fart_placeholder.py  (needs numpy).
"""
import wave

import numpy as np

RATE = 44100
LENGTH = 0.95
rng = np.random.default_rng(7)

t = np.arange(int(RATE * LENGTH)) / RATE
# Pitch: starts high and tight, sags, wobbles.
pitch = 115 - 40 * (t / LENGTH) + 9 * np.sin(2 * np.pi * 5.5 * t) + 4 * np.sin(2 * np.pi * 13 * t)
phase = 2 * np.pi * np.cumsum(pitch) / RATE
# A narrow pulse buzzes like lips, not like a tone.
buzz = (np.sin(phase) > 0.55).astype(float) * 2 - 1
buzz = np.convolve(buzz, np.ones(18) / 18, mode="same")
noise = np.convolve(rng.standard_normal(t.size), np.ones(40) / 40, mode="same") * 2.5
flutter = 0.65 + 0.35 * np.sin(2 * np.pi * 23 * t + 1.3 * np.sin(2 * np.pi * 3 * t))
# Loudness: a quick start, a long middle, then three dying sputters.
env = np.clip(t / 0.03, 0, 1) * np.clip((0.7 - t) / 0.25, 0, 1)
for start, size in [(0.72, 0.06), (0.81, 0.05), (0.88, 0.04)]:
    env += 0.55 * np.exp(-(((t - start) / (size / 2)) ** 2)) * (1 - (start - 0.7) * 3)
signal = (buzz * 0.8 + noise * 0.35) * flutter * env
signal /= np.abs(signal).max()
samples = (signal * 0.85 * 32767).astype(np.int16)

with wave.open("assets/pip/fart.wav", "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(samples.tobytes())
print("wrote assets/pip/fart.wav", samples.size, "samples")
