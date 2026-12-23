"""Makes the two noises of a dustbin lid (scripts/bin_dweller.gd): the scrape as it comes up, and the clang as it drops. Made
from scratch, so nobody else's sound is in it.

    python3 tools/music/bin_lid.py assets/audio/town
"""
import subprocess
import sys

import numpy as np

RATE = 44100
# A tin disc's partials don't line up: frequency, loudness, seconds to die away.
PARTIALS = [(412, 1.0, 0.34), (655, 0.8, 0.3), (1013, 0.75, 0.26), (1390, 0.55, 0.2), (1877, 0.5, 0.17), (2610, 0.4, 0.12), (3540, 0.3, 0.09), (4720, 0.2, 0.06)]


def clang(at, loud, seconds, bend=1.0):
    t = np.arange(int(seconds * RATE)) / RATE
    ring = sum(a * np.sin(2 * np.pi * f * bend * t + i) * np.exp(-t / d) for i, (f, a, d) in enumerate(PARTIALS))
    knock = np.random.default_rng(3).normal(size=t.size) * np.exp(-t / 0.008) * 2.2
    out = np.zeros(int(at * RATE) + t.size)
    out[int(at * RATE):int(at * RATE) + t.size] = (ring + knock) * loud
    return out


def mix(*parts):
    out = np.zeros(max(p.size for p in parts))
    for p in parts:
        out[:p.size] += p
    return out


def save(sound, path, peak):
    data = (sound / np.abs(sound).max() * peak * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", path],
                   input=data, check=True)


def main(folder):
    # down: the drop, then it rattles round its rim, quicker and quieter
    save(mix(clang(0.13, 1.0, 1.0), clang(0.3, 0.32, 0.5, 1.04), clang(0.4, 0.2, 0.4, 0.98), clang(0.47, 0.12, 0.3, 1.03)), f"{folder}/bin_lid_down.ogg", 0.7)
    # up: tin dragged over tin, rising, with a small ring as it comes free
    t = np.arange(int(0.55 * RATE)) / RATE
    rng = np.random.default_rng(8)
    grit = (rng.random(t.size) < 0.004 + 0.012 * t).astype(float) * rng.normal(size=t.size)
    grain = np.exp(-np.arange(500) / 60) * np.sin(2 * np.pi * 1850 * np.arange(500) / RATE)
    scrape = np.convolve(grit, grain)[:t.size] * np.sin(np.pi * t / 0.55)
    save(mix(scrape, clang(0.42, 0.35, 0.6, 1.1)), f"{folder}/bin_lid_up.ogg", 0.45)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/town")
