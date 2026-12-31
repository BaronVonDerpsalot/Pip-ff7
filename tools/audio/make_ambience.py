#!/usr/bin/env python3 -I
"""Cuts the game's crowd, lake, stone-skimming and place sounds and Pip's steps from CC0 Freesound recordings (sources and
licences: docs/audio/sources.md). Loops are crossfaded end into start; one-shots are trimmed and faded. Needs numpy and ffmpeg.
    python3 -I tools/audio/make_ambience.py <folder with <freesound id>.mp3> [out_root] [crowd|places|tide]     (crowd and places when left out)
"""
import os, subprocess, sys
import numpy as np

SR = 32000
SRC = sys.argv[1]
ROOT = sys.argv[2] if len(sys.argv) > 2 else "assets/audio"
WHAT = sys.argv[3:] or ["crowd", "places"]


def load(fsid, start=0.0, length=None, filt="highpass=f=70"):
    cmd = ["ffmpeg", "-v", "error", "-ss", str(start)]
    if length:
        cmd += ["-t", str(length)]
    cmd += ["-i", os.path.join(SRC, "%s.mp3" % fsid), "-af", filt, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(np.float64)


def level(x, rms_db, ceiling_db=-3.0):
    """Sets the loudness, then soft-limits spikes (a shout, a knock) under the ceiling."""
    x = x * (10 ** (rms_db / 20) / (np.sqrt(np.mean(x ** 2)) + 1e-12))
    c = 10 ** (ceiling_db / 20)
    return c * np.tanh(x / c)


def loop(x, fade=2.0):
    """The last `fade` seconds are blended into the first, so the end runs on into the start."""
    n = int(fade * SR)
    t = np.linspace(0.0, np.pi / 2, n)
    out = x[:-n].copy()
    out[:n] = out[:n] * np.sin(t) + x[-n:] * np.cos(t)
    return out


def shot(x, fade_in=0.004, fade_out=0.06, peak_db=-3.0):
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.04)[0]
    x = x[max(loud[0] - 64, 0):loud[-1] + int(0.05 * SR)].copy()
    a, b = int(fade_in * SR), min(int(fade_out * SR), len(x))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x * (10 ** (peak_db / 20) / np.abs(x).max())


def save(x, path):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=x.astype(np.float32).tobytes(), check=True)
    print("%s  %.2f s  rms %.1f dB" % (path, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)))))


def crowd_and_lake():
    # The crowd: two outdoor groups laid over each other (and over themselves, shifted), with the top taken off, so it
    # reads as many people a little way off and no one voice or word stands out.
    soft = "highpass=f=110,lowpass=f=3200"
    a = level(load(634880, 3, 24, soft), -22)
    b = level(load(834339, 5, 24, soft), -22)
    crowd = a + b + 0.7 * np.roll(a, 7 * SR) + 0.7 * np.roll(b, 11 * SR)
    save(level(loop(crowd), -18), "ambience/crowd_murmur.ogg")
    # The market: a village market in the south of France.
    save(level(loop(load(544338, 43, 34, "highpass=f=90")), -21), "ambience/market_bustle.ogg")
    # The lake: small waves lapping at boats on a beach.
    save(level(loop(load(637945, 33, 32, "highpass=f=60")), -24, -6.0), "ambience/lake_lapping.ogg")
    # Stone skimming.
    save(shot(load(737233, 0.0, 0.22, "highpass=f=200"), fade_out=0.05), "skim/skip_1.ogg")
    save(shot(load(737234, 0.0, 0.34, "highpass=f=200"), fade_out=0.1), "skim/skip_2.ogg")
    save(shot(load(404829), fade_out=0.25), "skim/plop.ogg")
    save(shot(load(427979, 3.4, 0.35, "highpass=f=150"), fade_in=0.02), "skim/throw.ogg")


def places():
    """The sounds of places (scripts/place_sounds.gd) and Pip's steps by ground (scripts/pip_sounds.gd)."""
    for name, fsid, start, length, filt, rms in (
            ("fountain", 817164, 4, 26, "highpass=f=90", -21),
            ("trickle", 677582, 60, 24, "highpass=f=150", -25),
            ("steam", 675575, 3, 20, "highpass=f=200,lowpass=f=7000", -23),
            ("reeds", 795323, 118, 40, "highpass=f=300", -24),
            ("leaves", 865353, 0.7, 8.6, "highpass=f=200", -24),
            ("kitchen", 456382, 5.3, 8.8, "highpass=f=80", -23)):
        save(level(loop(load(fsid, start, length, filt), 1.5), rms), "places/%s.ogg" % name)
    # Chaffinch, blackbird, sparrow, blackbird, chaffinch; a wood pigeon's five notes; a tawny owl calling twice; three frogs.
    for name, fsid, start, length, low in (
            ("bird_1", 332851, 0.35, 2.0, 1500), ("bird_2", 725332, 1.3, 2.5, 1000), ("bird_3", 404663, 6.4, 2.4, 1500),
            ("bird_4", 725332, 12.0, 3.1, 1000), ("bird_5", 122618, 0.4, 0.85, 1500),
            ("pigeon", 319512, 3.1, 4.15, 200), ("owl", 864872, 1.5, 7.2, 200),
            ("croak_1", 251938, 0, None, 80), ("croak_2", 536759, 0, None, 80), ("croak_3", 479833, 0.7, 0.42, 150)):
        save(shot(load(fsid, start, length, "highpass=f=%d" % low), 0.01, 0.12, -6.0), "places/%s.ogg" % name)
    # One bird's take-off, three times over at slightly different speeds.
    wings = load(543118, 0.15, 0.6, "highpass=f=120")
    x = np.zeros(int(1.2 * SR))
    for at, speed, loud in ((0.0, 1.0, 1.0), (0.11, 1.17, 0.7), (0.27, 0.9, 0.8)):
        y = np.interp(np.arange(0, len(wings) - 1, speed), np.arange(len(wings)), wings) * loud
        x[int(at * SR):int(at * SR) + len(y)] += y
    save(shot(x, 0.01, 0.12, -6.0), "places/flutter.ogg")
    for ground, fsid, length, filt, starts in (
            ("boards", 342543, 0.22, "highpass=f=60", (19.65, 19.98, 20.31, 20.62)),
            ("stone", 757207, 0.28, "highpass=f=80", (0.58, 1.22, 1.80, 2.40)),
            ("dirt", 854495, 0.22, "highpass=f=120,lowpass=f=4500", (0.24, 5.87, 8.12, 11.08)),
            ("grass", 846017, 0.30, "highpass=f=150,lowpass=f=7000", (4.66, 5.40, 16.21, 20.28)),
            ("water", 861369, 0.36, "highpass=f=100", (0.73, 1.33, 3.55, 4.47))):
        for i, start in enumerate(starts):
            save(level(shot(load(fsid, start, length, filt)), -22, -4), "pip/step_%s_%d.ogg" % (ground, i + 1))


def tide():
    """The sea coming back into the harbour (THE-434): the brook, and itself slowed down under it, coming up and dying away."""
    n = int(10.0 * SR)
    high = level(load(677582, 40, 11, "highpass=f=120,lowpass=f=6000"), -20)[:n]
    deep = level(load(677582, 90, 11, "asetrate=%d,aresample=%d,highpass=f=50,lowpass=f=900" % (48000 // 2, SR)), -18)[:n]
    t = np.arange(n) / SR
    swell = np.clip(t / 2.5, 0, 1) ** 1.5 * np.clip((10.0 - t) / 4.0, 0, 1) ** 1.5
    x = (high * (0.55 + 0.45 * np.clip(t / 5.0, 0, 1)) + deep) * swell
    save(x * (10 ** (-4 / 20) / np.abs(x).max()), "town/tide_rush.ogg")


if "crowd" in WHAT:
    crowd_and_lake()
if "places" in WHAT:
    places()
if "tide" in WHAT:
    tide()
