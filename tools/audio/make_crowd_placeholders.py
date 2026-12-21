#!/usr/bin/env python3 -I
"""Placeholder crowd ambience, synthesised so the game has something to play until real recordings are dropped in.
Writes assets/audio/ambience/crowd_murmur.ogg (a crowd talking, no words) and market_bustle.ogg (clatter, scrapes, coins,
a stall's hum). Both loop seamlessly. Replace either file with a real recording of the same name and the game uses it.
Needs numpy and ffmpeg.   python3 -I tools/audio/make_crowd_placeholders.py [out_dir]
"""
import subprocess, sys, os
import numpy as np

SR = 22050
LEN = 12.0
rng = np.random.default_rng(1971)
N = int(SR * LEN)


def bandpass(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(X, len(x))


def smooth_noise(rate, n=N):
    """slow random curve in 0..1 with about `rate` wiggles a second, periodic over the clip"""
    k = max(int(rate * LEN), 4)
    pts = rng.random(k)
    t = np.linspace(0, k, n, endpoint=False)
    i = t.astype(int) % k
    j = (i + 1) % k
    fr = t - np.floor(t)
    fr = fr * fr * (3 - 2 * fr)
    return pts[i] * (1 - fr) + pts[j] * fr


def murmur():
    out = np.zeros(N)
    for v in range(14):
        base = rng.uniform(110, 260) * (1.0 if v % 3 else 1.9)   # lower and higher voices
        n = rng.standard_normal(N)
        voice = bandpass(n, base * 2.0, base * 2.0 + rng.uniform(900, 1800))
        syll = smooth_noise(rng.uniform(2.5, 5.5)) ** 2.2        # talking: bursts of syllables with gaps
        phrase = (smooth_noise(rng.uniform(0.25, 0.7)) > 0.38).astype(float)
        phrase = np.convolve(phrase, np.ones(2000) / 2000, "same")
        out += voice * syll * phrase * rng.uniform(0.5, 1.0)
    out += 0.25 * bandpass(rng.standard_normal(N), 80, 600)      # room hum
    return out


def bustle():
    out = 0.5 * murmur()
    for _ in range(int(LEN * 5)):                                # clatter: short damped clicks and wooden knocks
        at = rng.integers(0, N - 4000)
        d = int(rng.uniform(300, 2500))
        env = np.exp(-np.arange(d) / rng.uniform(40, 500))
        f = rng.uniform(300, 3500)
        tone = np.sin(2 * np.pi * f * np.arange(d) / SR) * 0.6 + rng.standard_normal(d) * 0.4
        out[at:at + d] += tone * env * rng.uniform(0.2, 0.9)
    for _ in range(int(LEN * 0.7)):                              # a scrape or a cart wheel
        at = rng.integers(0, N - 20000)
        d = int(rng.uniform(8000, 18000))
        sc = bandpass(rng.standard_normal(d), 500, 2500) * np.hanning(d)
        out[at:at + d] += sc * rng.uniform(0.3, 0.7)
    return out


def loopable(x):
    """cross-fade the last second into the first so the clip loops without a click"""
    xf = SR
    head, tail = x[:xf].copy(), x[-xf:].copy()
    w = np.linspace(0, 1, xf)
    y = x[:-xf].copy()
    y[:xf] = head * w + tail * (1 - w)
    return y


def save(x, path):
    x = loopable(x)
    x = x / (np.abs(x).max() + 1e-9) * 0.8
    pcm = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", path], input=pcm, check=True)
    print("wrote", path, os.path.getsize(path) // 1024, "KB")


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/ambience"
    os.makedirs(out, exist_ok=True)
    save(murmur(), os.path.join(out, "crowd_murmur.ogg"))
    save(bustle(), os.path.join(out, "market_bustle.ogg"))
