#!/usr/bin/env python3
"""Makes the place sounds (scripts/place_sounds.gd) that no recording does better, from nothing but noise and sines, so no credit is
owed: the wind, the Bog Organ asleep, the marsh frogs, the light in the bluebells, the pot that rings, and Tidesend's creaking wood and tide bell. The rest are recordings, cut by make_ambience.py.
    python3 tools/audio/make_place_sounds.py [assets/audio]          needs numpy and ffmpeg
"""
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np

SR = 32000
OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
rng = np.random.default_rng(312)


def times(seconds):
    return np.arange(int(SR * seconds)) / SR


def band(seconds, low, high, tilt=0.5):
    """Noise between two pitches, soft at both ends; `seconds` may be a times() array to match. Made in the frequency domain, so it loops."""
    n = seconds.size if isinstance(seconds, np.ndarray) else int(SR * seconds)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1.0)
    shape = f ** -tilt / (1 + (low / f) ** 4) / (1 + (f / high) ** 4)
    x = np.fft.irfft(shape * (rng.normal(size=f.size) + 1j * rng.normal(size=f.size)), n)
    return x / np.sqrt(np.mean(x ** 2))


def drift(seconds, slowest, least):
    """A wandering level from `least` to 1 that ends where it began: a few slow waves, each a whole number of times round."""
    t = times(seconds) / seconds
    x = sum(np.sin(2 * np.pi * (k * t + rng.random())) / k ** 0.5 for k in range(1, slowest + 1))
    x = (x - x.min()) / (x.max() - x.min())
    return least + (1 - least) * x


def add(x, at, y):
    """Lays `y` into `x` at second `at`, running on round the end."""
    np.add.at(x, (int(at * SR) + np.arange(y.size)) % x.size, y)


def save(path, x, rms=None, peak=-3.0):
    """Loops are set by loudness (`rms`, dB) with a soft ceiling, one-shots by their peak."""
    c = 10 ** (peak / 20)
    x = c * np.tanh(x * 10 ** (rms / 20) / np.sqrt(np.mean(x ** 2)) / c) if rms is not None else x / np.abs(x).max() * c
    path = OUT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-", "-c:a", "libvorbis",
                    "-q:a", "4", "-serial_offset", str(zlib.crc32(path.name.encode()) % 9999), str(path)], input=x.astype(np.float32).tobytes(), check=True)
    print("%-34s %5.2f s  rms %.1f dB" % (path, x.size / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)))))


# --- Loops -------------------------------------------------------------------------------------------------------

def wind():
    x = band(23, 90, 420, 0.8) * drift(23, 5, 0.25)
    return x + band(23, 380, 620, 0.2) * drift(23, 6, 0.0) ** 3 * 0.5


def organ():
    """The Bog Organ asleep: air in through old leather, a wait, and out again through two or three pipes at once."""
    x = np.zeros(int(SR * 18))
    for at, chord in ((0.4, (65.4, 98.0, 130.8)), (9.4, (58.3, 87.3, 146.8))):
        t = times(2.9)
        add(x, at, band(t, 260, 1100) * np.sin(np.pi * t / 2.9) ** 1.5 * 0.35)
        t = times(4.4)
        env = np.minimum(t / 0.5, 1) * np.clip((4.4 - t) / 2.4, 0, 1)
        out = band(t, 180, 800) * 0.22
        for i, f in enumerate(chord):
            sag = 1 - 0.035 * np.clip((t - 2.2) / 2.2, 0, 1) ** 2 + 0.004 * np.sin(2 * np.pi * (4.2 + i) * t)
            turn = 2 * np.pi * np.cumsum(f * sag) / SR
            out += sum(np.sin(turn * h) / h ** 1.3 for h in (1, 2, 3, 4, 6)) * (0.5, 0.3, 0.16)[i]
        add(x, at + 3.5, out * env)
    return x


def croak(f, seconds, rate):
    t = times(seconds)
    turn = 2 * np.pi * np.cumsum(f * (1 + 0.12 * np.sin(np.pi * t / seconds))) / SR
    body = sum(np.sin(turn * h) * a for h, a in ((1, 0.5), (2, 1.0), (3, 0.8), (4, 0.6), (5, 0.7), (6, 0.4), (8, 0.2)))
    pulse = (0.5 - 0.5 * np.cos(2 * np.pi * rate * t)) ** 2
    return body * pulse * np.sin(np.pi * t / seconds) ** 0.6


def frogs():
    x = band(18, 300, 2500) * 0.015
    for f, seconds, rate, gap, loud in ((118, 0.42, 34, 2.1, 0.5), (165, 0.3, 42, 1.6, 0.35), (92, 0.6, 26, 3.9, 0.6)):
        at = rng.uniform(0, 1)
        while at < 17.5:
            for k in range(rng.integers(1, 4)):
                add(x, at + k * seconds * 1.25, croak(f * rng.uniform(0.97, 1.03), seconds, rate) * loud * rng.uniform(0.6, 1.0))
            at += gap + rng.uniform(0.5, 2.4)
    return x


def bluebells():
    """The light in the bluebells (THE-278): one held chord like a wet finger round glasses, each glass coming and going in its own
    time, and now and then a very small bell. Every pitch turns a whole number of times in the loop, so the join can't be heard."""
    seconds = 24
    t = times(seconds)
    x = band(seconds, 1800, 5200, 0.6) * drift(seconds, 4, 0.0) ** 2 * 0.012   # breath
    for f, loud in ((146.8, 0.5), (220.0, 0.6), (293.7, 0.45), (329.6, 0.3), (440.0, 0.3), (587.3, 0.14), (659.3, 0.1)):
        glass = sum(np.sin(2 * np.pi * (round(f * seconds) + beat) * t / seconds + rng.uniform(0, 6.28)) for beat in (0, 5, -7))
        x += glass * loud * drift(seconds, 3, 0.08) ** 1.5 * 0.4
    at = 1.0
    while at < seconds - 1.0:
        f = rng.choice((1174.7, 1318.5, 1480.0, 1760.0, 2349.3))
        ring = times(3.0)
        bell = sum(a * np.sin(2 * np.pi * f * r * ring) * np.exp(-ring / d) for r, a, d in ((1, 1.0, 0.8), (2.76, 0.25, 0.25), (5.4, 0.08, 0.1)))
        bell *= np.minimum(1.0, ring / 0.004) * np.minimum(1.0, (3.0 - ring) / 0.2)
        for k in range(4):   # and its echoes among the trees
            add(x, at + k * 0.41, bell * 0.17 * rng.uniform(0.8, 1.0) * 0.45 ** k)
        at += rng.uniform(1.8, 4.6)
    return x


# --- One-shots ---------------------------------------------------------------------------------------------------


def pot(ringing):
    """Somebody taps a clay pot. The one that rings (THE-223): a round note with a slow shimmer. The rest go thup."""
    x = np.zeros(int(SR * (3.6 if ringing else 0.35)))
    t = np.arange(len(x)) / SR
    partials = ((1.0, 1.0, 1.15), (1.004, 0.5, 1.0), (2.01, 0.3, 0.5), (2.92, 0.22, 0.28), (4.6, 0.1, 0.1)) if ringing \
        else ((0.42, 1.0, 0.035), (0.71, 0.4, 0.02))
    for ratio, loud, fades in partials:
        x += loud * np.sin(2 * np.pi * 587.3 * ratio * t) * np.exp(-t / fades)
    x += 0.35 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.02)
    return x * np.minimum(1.0, t / 0.002) * np.minimum(1.0, (t[-1] - t) / 0.05)


def tide_bell():
    """The tide bell across the water (THE-354): one slow toll of a big cracked bronze bell, dull with distance, and a second behind it."""
    x = np.zeros(int(SR * 9.0))
    t = np.arange(len(x)) / SR
    for start, loud in ((0.0, 1.0), (2.9, 0.75)):
        u = np.maximum(t - start, 0.0)
        toll = sum(a * np.sin(2 * np.pi * 146.8 * r * u + r) * np.exp(-u / d) for r, a, d in (
            (0.5, 0.8, 3.4), (0.503, 0.35, 3.0), (1.0, 0.9, 2.2), (1.19, 0.55, 1.6), (1.5, 0.3, 1.1), (2.0, 0.45, 0.9), (2.51, 0.16, 0.5), (2.66, 0.14, 0.4), (3.01, 0.1, 0.25)))
        x += loud * toll * (u > 0) * np.minimum(1.0, u / 0.004)
    return x * np.minimum(1.0, (t[-1] - t) / 0.8)


def creaks():
    """Floating wood and wet rope: slow groans, each a train of little slips, with quiet between them."""
    x = np.zeros(int(SR * 19))
    for at in (0.8, 3.9, 5.1, 8.7, 11.2, 14.6, 16.4):
        long = rng.uniform(0.5, 1.3)
        t = times(long)
        rate = np.cumsum(rng.uniform(26, 44) * (1 + 0.5 * np.sin(np.pi * t / long) + 0.05 * rng.normal())) / SR
        slip = np.exp(-(rate % 1.0) * 9.0)
        body = sum(a * np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 1.1 * t)) for f, a in ((rng.uniform(230, 330), 1.0), (rng.uniform(480, 640), 0.6), (rng.uniform(900, 1200), 0.25)))
        add(x, at, body * slip * np.sin(np.pi * t / long) ** 1.5 * rng.uniform(0.4, 1.0))
    return x + band(19, 120, 500, 0.6) * 0.012


if __name__ == "__main__":
    for name, make, rms in (("wind", wind, -24), ("organ_asleep", organ, -20), ("marsh_frogs", frogs, -20), ("bluebells", bluebells, -22), ("creaks", creaks, -27)):
        save("places/%s.ogg" % name, make(), rms)
    save("places/pot_rings.ogg", pot(True), peak=-4.0)
    save("places/pot_thup.ogg", pot(False), peak=-6.0)
    save("places/tide_bell.ogg", tide_bell(), peak=-4.0)
