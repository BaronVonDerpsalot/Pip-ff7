"""Makes the sounds of the silly things to poke (scripts/pokes/) from sines and noise, into assets/audio/pokes/ (needs numpy and
ffmpeg). Run: python3 tools/pokes/make_sounds.py"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[2] / "assets/audio/pokes"
rng = np.random.default_rng(11)


def secs(s):
    return np.arange(int(RATE * s)) / RATE


def swept(freq):
    """A phase that follows a pitch given sample by sample."""
    return 2 * np.pi * np.cumsum(freq) / RATE


def noise(n, low, high):
    f = np.fft.rfftfreq(n, 1 / RATE)
    spec = (rng.normal(size=f.size) + 1j * rng.normal(size=f.size)) * ((f > low) & (f < high))
    x = np.fft.irfft(spec, n)
    return x / np.abs(x).max()


def save(name, x, peak=0.7):
    fade = min(200, x.size // 4)
    x = x.copy()
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / np.abs(x).max() * peak
    wav = OUT / (name + ".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-q:a", "4", str(wav.with_suffix(".ogg"))], check=True)
    wav.unlink()


def squeak():
    """A rubber toy: in, then out."""
    parts = []
    for length, low, high in ((0.11, 900, 1350), (0.16, 1250, 760)):
        t = secs(length)
        k = t / length
        f = low + (high - low) * k + 25 * np.sin(2 * np.pi * 38 * t)
        p = swept(f)
        parts.append((np.sin(p) + 0.5 * np.sin(2 * p) + 0.3 * np.sin(3 * p)) * np.sin(np.pi * k) ** 0.5)
        parts.append(np.zeros(int(RATE * 0.02)))
    return np.concatenate(parts)


def deflate(length=4.6):
    """The neck of a balloon let go: a raspberry that climbs, sags and gives out."""
    t = secs(length)
    k = t / length
    f = 150 + 110 * np.sin(np.pi * k) + 45 * np.sin(2 * np.pi * 1.7 * t) + 18 * np.sin(2 * np.pi * 9 * t)
    buzz = np.maximum(0, np.sin(swept(f))) ** 6 - 0.2
    air = noise(t.size, 900, 7000) * 0.35 * (0.5 + 0.5 * np.sin(swept(f)))
    flap = np.where(k > 0.86, (np.sin(2 * np.pi * 13 * t) > 0) * 1.0, 1.0)
    return (buzz + air) * flap * (1 - k ** 5)


def boing(length=0.7):
    t = secs(length)
    f = 190 + 140 * np.exp(-t * 5) * np.sin(2 * np.pi * 14 * t)
    return np.sin(swept(f)) * np.exp(-t * 5)


def gong(length=4.0):
    t = secs(length)
    x = np.zeros(t.size)
    for ratio, level, fall in ((1, 1, 0.9), (1.48, 0.7, 1.2), (2.03, 0.8, 1.5), (2.71, 0.6, 2.0), (3.62, 0.5, 2.8), (5.1, 0.35, 4.0), (7.3, 0.2, 6.0)):
        x += level * np.sin(2 * np.pi * 98 * ratio * t + 0.6 * np.sin(2 * np.pi * 2.3 * t)) * np.exp(-t * fall) * (1 - np.exp(-t * 30 / ratio))
    return x + noise(t.size, 100, 3000) * np.exp(-t * 25) * 0.6


def ting(freq=2100, length=1.1):
    t = secs(length)
    return sum(a * np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d) for r, a, d in ((1, 1, 4), (2.76, 0.4, 9), (5.4, 0.2, 16)))


def drum(freq, length=0.6):
    t = secs(length)
    return np.sin(swept(freq * (1 + 0.8 * np.exp(-t * 35)))) * np.exp(-t * 8) + noise(t.size, 60, 1200) * np.exp(-t * 45) * 0.5


def slam():
    t = secs(0.4)
    return np.sin(swept(95 * (1 + np.exp(-t * 40)))) * np.exp(-t * 14) + noise(t.size, 80, 3500) * np.exp(-t * 32) * 0.9


def pop():
    t = secs(0.14)
    return np.sin(swept(420 + 5200 * t)) * np.exp(-t * 28) * (1 - np.exp(-t * 900))


def rustle(length=0.45):
    t = secs(length)
    grains = np.abs(np.interp(t, np.linspace(0, length, 28), rng.random(28))) ** 2
    return noise(t.size, 1500, 9000) * grains * np.sin(np.pi * t / length) ** 0.5


def slide_up(length=0.5):
    """The striker's puck on its way."""
    t = secs(length)
    p = swept(320 + 900 * (t / length) ** 0.8)
    return (np.sin(p) + 0.3 * np.sin(2 * p)) * (1 - (t / length) ** 6) * (0.7 + 0.3 * np.sin(2 * np.pi * 31 * t))


def spin(length=1.0):
    """Wooden arms going round on a post."""
    x = np.zeros(int(RATE * length))
    at = 0.0
    while at < length - 0.04:
        t = secs(0.035)
        i = int(at * RATE)
        x[i:i + t.size] += (np.sin(2 * np.pi * rng.uniform(520, 640) * t) + noise(t.size, 400, 4000) * 0.6) * np.exp(-t * 120)
        at += 0.05 + 0.11 * (at / length) ** 2
    return x


def sing(length):
    """One mushroom, "ooh", on A below middle C. The game pitches it."""
    t = secs(length)
    f = 220 * (1 + 0.007 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 2.5))
    p = swept(f)
    x = np.zeros(t.size)
    for h in range(1, 11):
        hz = 220 * h
        level = np.exp(-((hz - 330) / 210) ** 2) + 0.35 * np.exp(-((hz - 800) / 220) ** 2) + 0.03
        x += level * np.sin(h * p)
    return x * np.minimum(1, t / 0.05) * np.minimum(1, (length - t) / 0.14)


def pump():
    t = secs(0.42)
    k = t / 0.42
    return noise(t.size, 500, 4200) * np.sin(np.pi * k) ** 1.4 * 0.7 + np.sin(swept(130 + 160 * k)) * np.sin(np.pi * k) * 0.4


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save("squeak", squeak(), 0.6)
    save("deflate", deflate(), 0.75)
    save("boing", boing(), 0.7)
    save("gong", gong(), 0.9)
    save("ting", ting(), 0.45)
    save("drum_low", drum(62), 0.95)
    save("drum_high", drum(98, 0.4), 0.85)
    save("slam", slam(), 0.8)
    save("pop", pop(), 0.7)
    save("rustle", rustle(), 0.5)
    save("slide_up", slide_up(), 0.45)
    save("spin", spin(), 0.5)
    save("sing", sing(0.75), 0.6)
    save("sing_long", sing(5.0), 0.6)
    save("pump", pump(), 0.5)
