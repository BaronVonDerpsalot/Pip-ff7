"""How far the voices stand above everything else while somebody speaks, from the tapes measure.sh leaves.
   python3 tools/sound_mix/margin.py <folder with Voice.wav, Music.wav, Effects.wav> ..."""
import sys
import wave

import numpy as np

WINDOW = 0.2   # seconds
SPEAKS = -45   # dB: louder than this on the Voice bus is somebody speaking


def levels(path):
    with wave.open(path) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, w.getnchannels()) / 32768.0
        n = int(w.getframerate() * WINDOW)
    a = a[:len(a) // n * n].reshape(-1, n, a.shape[1])
    return (a ** 2).mean(axis=(1, 2)) + 1e-10


for folder in sys.argv[1:]:
    voice, music, effects = (levels(f"{folder}/{b}.wav") for b in ("Voice", "Music", "Effects"))
    n = min(map(len, (voice, music, effects)))
    db = 10 * np.log10(voice[:n])
    on = db > SPEAKS
    rest = 10 * np.log10(music[:n] + effects[:n])
    gap = (db - rest)[on]
    print(f"{folder}: a voice {on.mean():.0%} of the time, {np.median(gap):+.1f} dB over the rest (median); under it {np.mean(gap < 0):.0%} of that time; "
          f"music and effects {10 * np.log10(np.mean(10 ** (rest[~on] / 10))):.1f} dB with nobody speaking")
