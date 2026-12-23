"""Makes the noise of a street lamp catching something it shouldn't (scripts/lamp_flare.gd): a soft gas whumph, from scratch.

    python3 tools/music/whumph.py assets/audio/town
"""
import subprocess
import sys

import numpy as np

RATE = 44100
SECONDS = 0.75


def main(folder):
    rng = np.random.default_rng(8)
    t = np.arange(int(SECONDS * RATE)) / RATE
    spectrum = np.fft.rfft(rng.normal(size=t.size))
    hz = np.fft.rfftfreq(t.size, 1 / RATE)
    roar = np.fft.irfft(spectrum * np.exp(-((np.log(np.maximum(hz, 1)) - np.log(260)) / 0.9) ** 2), t.size)
    roar /= np.abs(roar).max()
    swell = np.minimum(t / 0.05, 1) * np.exp(-t * 6.5)
    thump = np.sin(2 * np.pi * np.cumsum(55 + 90 * np.exp(-t * 22)) / RATE) * np.minimum(t / 0.008, 1) * np.exp(-t * 11)
    sound = 0.75 * roar * swell + 0.7 * thump
    sound *= np.minimum((SECONDS - t) / 0.05, 1)
    data = (sound / np.abs(sound).max() * 0.6 * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    f"{folder}/whumph.ogg"], input=data, check=True)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/town")
