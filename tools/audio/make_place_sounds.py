#!/usr/bin/env python3
"""Makes the sounds of places (scripts/place_sounds.gd) and Pip's stand-in footsteps by ground, from nothing but noise and sines, so no
credit is owed: assets/audio/places/*.ogg and assets/audio/pip/step_<ground>_*.ogg. A real recording saved over any of them just works.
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


def drops(x, count, low, high, loud):
    """Water: each drop is a short note that rises, as the bubble it makes shrinks."""
    for _ in range(count):
        t = times(rng.uniform(0.015, 0.06))
        f = np.exp(rng.uniform(np.log(low), np.log(high)))
        y = np.sin(2 * np.pi * (f * t + f * rng.uniform(1.0, 5.0) * t * t)) * np.exp(-t * rng.uniform(60, 140)) * np.minimum(t / 0.002, 1)
        add(x, rng.uniform(0, x.size / SR), y * loud * rng.uniform(0.15, 1.0) ** 2)
    return x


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

def fountain():
    return drops(band(11, 500, 6500, 0.7) * drift(11, 9, 0.8) * 0.5 + band(11, 150, 700) * 0.18, 1500, 500, 3200, 2.0)


def trickle():
    return drops(band(9, 900, 5000, 0.6) * drift(9, 7, 0.4) * 0.07, 330, 450, 2200, 1.0)


def steam():
    """Pipes: a steady hiss, a rumble under it, and now and then one lets go."""
    x = band(14, 1800, 9000, 0.2) * 0.34 + band(14, 60, 260) * 0.12
    for at in (1.5, 5.2, 6.4, 10.8):
        t = times(rng.uniform(1.1, 2.0))
        n = band(t, 1500, 10000, 0.1)
        add(x, at, n * np.minimum(t / 0.07, 1) * np.exp(-t * 3.0) * rng.uniform(0.7, 1.3))
    return drops(x, 120, 180, 520, 0.6)


def reeds():
    """Dry stems: gusts of thin hiss, full of tiny ticks."""
    gust = drift(17, 6, 0.12) ** 1.5
    x = band(17, 2200, 8500, 0.2) * gust
    for _ in range(420):
        at = rng.uniform(0, 17)
        t = times(0.012)
        add(x, at, rng.normal(size=t.size) * np.exp(-t * 500) * 1.6 * gust[int(at * SR) % gust.size])
    return x


def leaves():
    return band(19, 700, 5200, 0.5) * drift(19, 7, 0.15) ** 1.4 + band(19, 150, 500) * 0.2


def wind():
    x = band(23, 90, 420, 0.8) * drift(23, 5, 0.25)
    return x + band(23, 380, 620, 0.2) * drift(23, 6, 0.0) ** 3 * 0.5


def kitchen():
    """A pot on the fire: crackle, a low simmer, a lid that rattles."""
    x = drops(band(12, 50, 380) * 0.3, 330, 160, 520, 1.1)
    for _ in range(150):
        t = times(0.014)
        add(x, rng.uniform(0, 12), rng.normal(size=t.size) * np.exp(-t * 420) * rng.uniform(0.2, 1.2))
    for at in (2.6, 7.9, 8.3):
        for k in range(5):
            t = times(0.09)
            ping = sum(np.sin(2 * np.pi * f * t) for f in (1370, 2210, 3390)) * np.exp(-t * 55)
            add(x, at + k * 0.075, ping * 0.22 * (1 - k * 0.17))
    return x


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


def crickets():
    x = band(16, 2500, 7000, 0.3) * 0.02
    for f, rate, loud in ((4300, 2.5, 0.5), (4720, 2.0, 0.32), (3950, 1.5, 0.22)):
        at = rng.uniform(0, 0.3)
        while at < 15.6:
            if rng.random() > 0.12:
                for k in range(3):
                    t = times(0.032)
                    add(x, at + k * 0.048, np.sin(2 * np.pi * f * t) * np.sin(np.pi * t / 0.032) * loud * rng.uniform(0.8, 1.0))
            at += 1 / rate + rng.uniform(-0.03, 0.03)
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


# --- One-shots ---------------------------------------------------------------------------------------------------

def song(notes):
    """A bird's phrase: (start, seconds, from Hz, to Hz, bend, trill Hz, loud) for each note."""
    x = np.zeros(int(SR * (max(n[0] + n[1] for n in notes) + 0.05)))
    for at, seconds, a, b, bend, trill, loud in notes:
        t = times(seconds)
        k = t / seconds
        f = a + (b - a) * k + bend * np.sin(np.pi * k) + (0.05 * a * np.sin(2 * np.pi * trill * t) if trill else 0)
        turn = 2 * np.pi * np.cumsum(f) / SR
        y = (np.sin(turn) + 0.12 * np.sin(2 * turn)) * np.sin(np.pi * k) ** 0.7
        x[int(at * SR):int(at * SR) + t.size] += y * loud
    return x


BIRDS = [
    [(0.0, 0.13, 3400, 3000, 250, 0, 0.8), (0.19, 0.16, 2700, 3500, 0, 0, 1.0), (0.42, 0.28, 3300, 2500, 300, 28, 0.9)],   # robin-ish
    [(k * 0.24, 0.15, 4300 if k % 2 == 0 else 3300, 4100 if k % 2 == 0 else 3250, 0, 0, 0.9) for k in range(6)],            # great tit: tea-cher
    [(k * 0.085, 0.06, 5200 - k * 120, 4300 - k * 120, 0, 0, 0.35 + k * 0.05) for k in range(11)],                          # chaffinch, tumbling down
    [(0.0, 0.34, 2050, 1850, 180, 0, 0.8), (0.42, 0.22, 2400, 2150, 0, 0, 1.0), (0.7, 0.42, 1750, 2350, -150, 22, 0.7)],    # blackbird
    [(0.0, 0.07, 4800, 3900, 0, 0, 0.8), (0.16, 0.07, 4700, 3800, 0, 0, 0.9), (0.5, 0.07, 4900, 4000, 0, 0, 0.7)],          # sparrow
]


def pigeon():
    x = np.zeros(int(SR * 2.6))
    for at, seconds, f in ((0.0, 0.28, 440), (0.36, 0.62, 480), (1.08, 0.5, 445), (1.8, 0.24, 430), (2.12, 0.3, 425)):
        t = times(seconds)
        turn = 2 * np.pi * f * t + 0.5 * np.sin(2 * np.pi * 24 * t)
        add(x, at, (np.sin(turn) + 0.15 * np.sin(2 * turn)) * np.sin(np.pi * t / seconds) ** 0.8)
    return x


def owl():
    x = np.zeros(int(SR * 3.4))
    for at, seconds, f, loud in ((0.0, 0.7, 395, 0.9), (1.6, 0.16, 375, 0.5), (1.9, 1.3, 400, 1.0)):
        t = times(seconds)
        turn = 2 * np.pi * np.cumsum(f * (1 - 0.06 * t / seconds + 0.012 * np.sin(2 * np.pi * 7 * t))) / SR
        add(x, at, (np.sin(turn) + 0.1 * np.sin(3 * turn)) * np.sin(np.pi * t / seconds) ** 0.7 * loud)
    return x


def flutter():
    """A few pairs of wings going up at once."""
    x = np.zeros(int(SR * 1.5))
    for _ in range(4):
        at, gap = rng.uniform(0, 0.3), rng.uniform(0.062, 0.078)
        for k in range(13):
            t = times(0.05)
            add(x, min(at + k * gap, 1.44), band(t, 350, 2600) * np.sin(np.pi * t / 0.05) ** 2 * np.exp(-k * 0.19))
    return x


def step(ground):
    """One footfall. Boards knock and ring hollow, stone clicks, dirt scuffs, grass brushes, water slops."""
    t = times(0.3 if ground == "water" else 0.2)
    n = band(t, 100, 9000, 0.3)
    thud = np.sin(2 * np.pi * rng.uniform(80, 100) * t) * np.exp(-t * 48)
    if ground == "boards":
        f = rng.uniform(165, 205)
        x = sum(np.sin(2 * np.pi * f * r * t) * np.exp(-t * d) * a for r, d, a in ((1, 30, 0.8), (2.3, 48, 0.45), (4.1, 80, 0.2)))
        x += n * np.exp(-t * 170) * 0.22
    elif ground == "stone":
        x = thud * 0.55 + n * np.exp(-t * 130) * 0.3 + np.sin(2 * np.pi * rng.uniform(1100, 1500) * t) * np.exp(-t * 210) * 0.16
    elif ground == "dirt":
        x = thud * 0.7 + band(t, 250, 2800) * np.exp(-t * 34) * np.minimum(t / 0.012, 1) * 0.28
    elif ground == "grass":
        x = thud * 0.35 + band(t, 1200, 7000, 0.3) * np.sin(np.pi * np.minimum(t / 0.16, 1)) ** 1.3 * 0.3
    else:
        x = band(t, 300, 3200) * np.minimum(t / 0.015, 1) * np.exp(-t * 17) * 0.3
        x = drops(np.concatenate([x, np.zeros(1600)]), 9, 350, 1300, 0.6)[:t.size]
    return x * np.minimum(t / 0.002, 1) * np.clip((t[-1] - t) / 0.03, 0, 1)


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


if __name__ == "__main__":
    for name, make, rms in (("fountain", fountain, -21), ("trickle", trickle, -25), ("steam", steam, -23), ("reeds", reeds, -24),
                            ("leaves", leaves, -24), ("wind", wind, -24), ("kitchen", kitchen, -23), ("organ_asleep", organ, -20),
                            ("night_crickets", crickets, -26), ("marsh_frogs", frogs, -20)):
        save("places/%s.ogg" % name, make(), rms)
    for i, notes in enumerate(BIRDS):
        save("places/bird_%d.ogg" % (i + 1), song(notes), peak=-6.0)
    save("places/pigeon.ogg", pigeon(), peak=-6.0)
    save("places/owl.ogg", owl(), peak=-6.0)
    save("places/flutter.ogg", flutter(), peak=-6.0)
    for i in range(3):
        save("places/croak_%d.ogg" % (i + 1), croak((105, 140, 180)[i], (0.55, 0.42, 0.3)[i], (28, 34, 44)[i]), peak=-6.0)
    for ground in ("boards", "stone", "dirt", "grass", "water"):
        for i in range(1, 5):
            save("pip/step_%s_%d.ogg" % (ground, i), step(ground), peak=-5.0)
    save("places/pot_rings.ogg", pot(True), peak=-4.0)
    save("places/pot_thup.ogg", pot(False), peak=-6.0)
