"""Makes the rooms' sounds from nothing but noise and sines, into assets/audio/rooms/ (needs numpy and ffmpeg).
Loops are cut so the end runs into the start. Run: python3 tools/rooms/make_sounds.py"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[2] / "assets/audio/rooms"
rng = np.random.default_rng(7)


def band(seconds, low, high, tilt=1.0):
    """Noise between two pitches, which loops: it is made in the frequency domain."""
    n = int(RATE * seconds)
    f = np.fft.rfftfreq(n, 1 / RATE)
    spec = rng.normal(size=f.size) + 1j * rng.normal(size=f.size)
    shape = np.where((f > low) & (f < high), 1.0 / np.maximum(f, low) ** tilt, 0.0)
    x = np.fft.irfft(spec * shape, n)
    return x / np.abs(x).max()


def save(name, x, peak=0.7):
    x = np.clip(x / np.abs(x).max() * peak, -1, 1)
    wav = OUT / (name + ".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-q:a", "4", str(wav.with_suffix(".ogg"))], check=True)
    wav.unlink()


def add_at(x, i, y):
    idx = (i + np.arange(y.size)) % x.size
    np.add.at(x, idx, y)


def rain(seconds=8):
    x = band(seconds, 500, 9000, 0.6) * 0.5 + band(seconds, 80, 500, 1.0) * 0.25
    for _ in range(260):  # single drops on the sill
        n = int(RATE * 0.03)
        t = np.arange(n) / RATE
        add_at(x, rng.integers(x.size), np.sin(2 * np.pi * rng.uniform(900, 2600) * t) * np.exp(-t * 190) * rng.uniform(0.05, 0.35))
    return x


def purr(rate, pitch, breath, seconds):
    """A purr is a train of soft thuds, `rate` a second, a little lower breathing in than out."""
    x = np.zeros(int(RATE * seconds))
    t = 0.0
    while t < seconds:
        phase = (t % breath) / breath
        out = phase < 0.52
        level = np.sin(np.pi * (phase / 0.52 if out else (phase - 0.52) / 0.48)) ** 0.5
        n = int(RATE * 0.045)
        s = np.arange(n) / RATE
        f = pitch * (1.12 if out else 1.0)
        thud = np.sin(2 * np.pi * f * s) * np.exp(-s * 70) + 0.5 * np.sin(2 * np.pi * f * 2.7 * s) * np.exp(-s * 110)
        add_at(x, int(t * RATE), thud * level * rng.uniform(0.85, 1.1))
        t += 1.0 / (rate * (1.06 if out else 1.0))
    return x + band(seconds, 200, 1500, 1.0) * 0.05


def bubbles(seconds=6):
    x = band(seconds, 120, 900, 1.0) * 0.12
    for _ in range(330):
        n = int(RATE * rng.uniform(0.03, 0.09))
        t = np.arange(n) / RATE
        f0 = rng.uniform(220, 900)
        y = np.sin(2 * np.pi * (f0 * t + f0 * 4.5 * t * t)) * np.sin(np.pi * np.arange(n) / n) ** 1.5
        add_at(x, rng.integers(x.size), y * rng.uniform(0.05, 0.4))
    return x


def fire(seconds=6):
    x = band(seconds, 40, 420, 1.1) * 0.5
    for _ in range(90):
        n = int(RATE * 0.012)
        add_at(x, rng.integers(x.size), rng.normal(size=n) * np.exp(-np.arange(n) / n * 6) * rng.uniform(0.05, 0.3))
    return x


def whoomph(seconds=1.6):
    n = int(RATE * seconds)
    t = np.arange(n) / RATE
    low = np.sin(2 * np.pi * (95 * t - 22 * t * t)) * np.exp(-t * 3.2)
    return low + band(seconds, 50, 1400, 1.0) * np.minimum(t / 0.03, 1) * np.exp(-t * 3.6) * 1.2


def quill(seconds=4):
    """Short scratches on paper, in little runs, with a breath between words."""
    x = np.zeros(int(RATE * seconds))
    t = 0.0
    while t < seconds:
        n = int(RATE * rng.uniform(0.04, 0.1))
        s = np.arange(n) / n
        y = rng.normal(size=n)
        y = np.diff(y, prepend=0.0) * np.sin(np.pi * s) ** 0.7   # only the top of the noise: dry
        add_at(x, int(t * RATE), y * rng.uniform(0.3, 1.0))
        t += n / RATE + (rng.uniform(0.12, 0.2) if rng.random() < 0.18 else rng.uniform(0.01, 0.035))
    return x


def knock(seconds=0.7):
    """Shave and a haircut would be too much: two raps on a wooden door."""
    x = np.zeros(int(RATE * seconds))
    for at, loud in ((0.02, 0.8), (0.24, 1.0)):
        n = int(RATE * 0.16)
        t = np.arange(n) / RATE
        y = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 38) + 0.5 * np.sin(2 * np.pi * 430 * t) * np.exp(-t * 60)
        add_at(x, int(at * RATE), (y + rng.normal(size=n) * np.exp(-t * 260) * 0.5) * loud)
    return x


def creak(seconds=0.9):
    """Old wood giving: a run of little ticks that quicken and slow, through two wooden pitches."""
    x = np.zeros(int(RATE * seconds))
    t = 0.03
    while t < seconds - 0.06:
        k = t / seconds
        n = int(RATE * 0.03)
        s = np.arange(n) / RATE
        f = 330 + 260 * np.sin(np.pi * k)
        y = np.sin(2 * np.pi * f * s) * np.exp(-s * 130) + 0.5 * np.sin(2 * np.pi * f * 2.3 * s) * np.exp(-s * 190)
        add_at(x, int(t * RATE), y * np.sin(np.pi * k) ** 0.7 * rng.uniform(0.7, 1.0))
        t += 1.0 / (38 + 62 * np.sin(np.pi * k)) * rng.uniform(0.85, 1.15)
    return x


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save("rain", rain(), 0.5)
    save("purr_small", purr(27, 92, 2.0, 8), 0.7)
    save("purr_big", purr(22, 62, 8 / 3, 8), 0.85)
    save("bubbles", bubbles(), 0.6)
    save("fire", fire(), 0.6)
    save("whoomph", whoomph(), 0.9)
    save("quill", quill(), 0.35)
    save("knock", knock(), 0.7)
    save("creak", creak(), 0.5)
