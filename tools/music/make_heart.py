"""Make the heartbeat layer a fight plays when it could go either way (assets/music/olympus/olympus_heart.ogg). It is
exactly as long as Olympus's other stems, so it stays in step with them. Synthesised here, so no licence.

Run by hand (not used by the game). Needs numpy and ffmpeg on PATH.

    python tools/music/make_heart.py
"""
import subprocess
from pathlib import Path

import numpy as np

RATE = 48000
SAMPLES = 2972907  # olympus_full.ogg
BEATS = 64
OUT = Path(__file__).resolve().parents[2] / "assets/music/olympus/olympus_heart.ogg"


def thump(seconds: float, top: float, bottom: float) -> np.ndarray:
    """A soft drum: a sine that drops in pitch, with a little of its octave so small speakers hear it."""
    t = np.arange(int(seconds * RATE)) / RATE
    pitch = bottom + (top - bottom) * np.exp(-t * 28)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    body = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)
    return body * np.exp(-t * 11) * np.minimum(t / 0.004, 1.0)


def main() -> None:
    out = np.zeros(SAMPLES)
    beat = SAMPLES / BEATS
    lub, dub = thump(0.45, 120, 52), thump(0.35, 135, 62)
    for half in range(BEATS * 2):  # two heartbeats to a beat: 124 a minute
        for at, hit, loud in ((0.0, lub, 1.0), (0.17, dub, 0.6)):
            start = int((half * 0.5 + at) * beat)
            out[(start + np.arange(len(hit))) % SAMPLES] += hit * loud
    out *= 0.7 / np.abs(out).max()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT)], input=out.astype("<f4").tobytes(), check=True)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
