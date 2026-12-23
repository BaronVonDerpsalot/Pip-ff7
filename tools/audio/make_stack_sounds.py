"""The mushroom stacking sounds (THE-16), synthesised, so nothing is owed. Needs numpy and ffmpeg.

    python tools/audio/make_stack_sounds.py assets/audio/stack

The tuned ones are in E with no third, to sit on the first track (Lajuda); the game pitches them for the second.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

R = 44100
rng = np.random.default_rng(16)


def t(s):
    return np.arange(int(R * s)) / R


def low(x, hz):
    """One-pole low-pass, by FFT, so there is no loop."""
    f = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(np.fft.rfft(x) / (1 + 1j * f / hz), len(x))


def noise(s):
    return rng.uniform(-1, 1, int(R * s))


def sweep(a, b, s, curve=4.0):
    k = t(s)
    return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-k * curve / s)) / R)


def bar(hz, s=0.55):
    """A marimba bar: the note, a fast-dying fourth partial and a knock."""
    k = t(s)
    return (np.sin(2 * np.pi * hz * k) * np.exp(-k * 8) + 0.35 * np.sin(2 * np.pi * hz * 3.93 * k) * np.exp(-k * 28)
            + 0.18 * low(noise(s), 3000) * np.exp(-k * 160))


def mix(parts):
    n = max(int(a * R) + len(x) for a, x in parts)
    out = np.zeros(n)
    for a, x in parts:
        i = int(a * R)
        out[i:i + len(x)] += x
    return out


def save(folder, name, x, peak):
    x = x / np.abs(x).max() * peak
    n = min(int(0.01 * R), len(x))
    x[-n:] *= np.linspace(1, 0, n)
    x[:44] *= np.linspace(0, 1, 44)
    tmp = folder / f"_{name}.wav"
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", "5", str(folder / f"{name}.ogg")], check=True)
    tmp.unlink()


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    k = t(0.06)
    save(folder, "move", (np.sin(2 * np.pi * 520 * k) + 0.4 * low(noise(0.06), 2500)) * np.exp(-k * 90), 0.35)
    k = t(0.1)
    save(folder, "turn", sweep(330, 700, 0.1) * np.exp(-k * 38), 0.4)
    k = t(0.2)
    save(folder, "land", (sweep(190, 80, 0.2) + 0.5 * low(noise(0.2), 700)) * np.exp(-k * 26), 0.6)
    k = t(0.34)
    save(folder, "drop", (sweep(230, 46, 0.34, 7) * 1.2 + 0.6 * low(noise(0.34), 1100) * np.exp(-k * 30)) * np.exp(-k * 11), 0.85)
    k = t(0.22)
    save(folder, "keep", low(noise(0.22), 1800) * np.sin(np.pi * k / 0.22) ** 2 + 0.5 * sweep(300, 900, 0.22, 2) * np.sin(np.pi * k / 0.22) ** 3, 0.4)
    k = t(0.12)
    save(folder, "no", np.sign(np.sin(2 * np.pi * 130 * k)) * np.exp(-k * 30), 0.2)
    e, b, e2, f2, b2, e3, b3 = 329.63, 493.88, 659.26, 739.99, 987.77, 1318.5, 1975.5
    for i, notes in enumerate([[e2, b2], [e2, b2, e3], [e, b, e2, b2, e3], [e, b, e2, f2, b2, e3, 1480.0, b3]], 1):
        save(folder, f"clear_{i}", mix([(j * 0.062, bar(n)) for j, n in enumerate(notes)]), 0.55 + 0.08 * i)
    bite = lambda f: low(noise(0.09), f) * np.exp(-t(0.09) * 45)
    save(folder, "munch", mix([(0.0, bite(1500)), (0.13, bite(1100)), (0.25, bite(1700)), (0.38, bite(900))]), 0.6)
    save(folder, "level", mix([(j * 0.05, bar(n, 0.8)) for j, n in enumerate([e, b, e2, b2, e3, b3])]), 0.65)
    k = t(1.1)
    save(folder, "stuffed", np.tanh(2 * np.sin(2 * np.pi * np.cumsum(190 * 2 ** (-k * 1.1) * (1 + 0.02 * np.sin(k * 34))) / R)) * np.minimum(1, (1.1 - k) * 5) * 0.6, 0.45)


main()
