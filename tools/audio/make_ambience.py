#!/usr/bin/env python3 -I
"""Cuts the game's crowd, lake and stone-skimming sounds from CC0 Freesound recordings (sources and licences:
docs/audio/sources.md). Loops are crossfaded end into start; one-shots are trimmed and faded.
Needs numpy and ffmpeg.   python3 -I tools/audio/make_ambience.py <folder with <freesound id>.mp3> [out_root]
"""
import os, subprocess, sys
import numpy as np

SR = 32000
SRC = sys.argv[1]
ROOT = sys.argv[2] if len(sys.argv) > 2 else "assets/audio"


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


def shot(x, fade_in=0.004, fade_out=0.06):
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 0.04)[0]
    x = x[max(loud[0] - 64, 0):loud[-1] + int(0.05 * SR)].copy()
    a, b = int(fade_in * SR), min(int(fade_out * SR), len(x))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x * (10 ** (-3 / 20) / np.abs(x).max())


def save(x, path):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=x.astype(np.float32).tobytes(), check=True)
    print("%s  %.2f s  rms %.1f dB" % (path, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2)))))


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
