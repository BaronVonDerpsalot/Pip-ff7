"""Makes the goslings' peeps (scripts/goslings.gd): short whistles that slide up and break, from scratch.

    python3 tools/music/peeps.py assets/audio/town
"""
import subprocess
import sys

import numpy as np

RATE = 44100
# From, to (Hz), seconds, how fast it wobbles.
PEEPS = [(2300, 3300, 0.1, 0), (2700, 2100, 0.13, 38), (2100, 3600, 0.16, 30), (3000, 3400, 0.07, 0)]


def main(folder):
    for i, (low, high, seconds, wobble) in enumerate(PEEPS):
        t = np.arange(int(seconds * RATE)) / RATE
        k = t / seconds
        hz = low + (high - low) * k ** 0.7 + (180 * np.sin(2 * np.pi * wobble * t) if wobble else 0)
        turn = 2 * np.pi * np.cumsum(hz) / RATE
        sound = (np.sin(turn) + 0.25 * np.sin(2 * turn) + 0.1 * np.sin(3 * turn)) * np.minimum(k * 12, 1) * (1 - k) ** 0.8
        sound = np.concatenate([sound, np.zeros(int(0.03 * RATE))])
        data = (sound / np.abs(sound).max() * 0.4 * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                        f"{folder}/peep_{i + 1}.ogg"], input=data, check=True)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/town")
