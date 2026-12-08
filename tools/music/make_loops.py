"""Cut the slice music's four Filmstro states into matching seamless loops and encode them as OGG.

Run by hand (not used by the game). Needs numpy and ffmpeg on PATH.

    python tools/music/make_loops.py <ambient.wav> <uneasy.wav> <alert.wav> <full.wav> <out_dir>

Every state is cut at the same samples, so the loops stay locked together in Godot's
AudioStreamSynchronized: the loop is LOOP_LEN samples starting at START, and the last XFADE samples
fade into the music that followed START, so the end runs straight back into the start.
The numbers were found for Olympus (62 bpm, 64 beats) by matching the four renders against
themselves; another track needs its own (see docs/recipes/music.md).
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 48000
START = int(6.0 * RATE)  # after the render's fade-in
LOOP_LEN = 2972907  # 61.9356 s: 64 beats at 62 bpm, refined by waveform correlation
XFADE = RATE  # one second
NAMES = ["ambient", "uneasy", "alert", "full"]
QUALITY = "5"  # Vorbis quality, about 1 MB per state


def load(path: str) -> np.ndarray:
    with wave.open(path) as w:
        assert w.getframerate() == RATE and w.getnchannels() == 2 and w.getsampwidth() == 2, path
        return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).reshape(-1, 2).astype(np.float64)


def main() -> None:
    *wavs, out_dir = sys.argv[1:]
    assert len(wavs) == 4, "four WAVs: ambient, uneasy, alert, full"
    data = [load(p) for p in wavs]
    lengths = {len(d) for d in data}
    assert len(lengths) == 1, f"the four renders differ in length: {lengths}"
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    t = np.linspace(0, 1, XFADE, endpoint=False)[:, None]
    fade_out, fade_in = np.cos(t * np.pi / 2) ** 2, np.sin(t * np.pi / 2) ** 2
    for name, d in zip(NAMES, data):
        loop = d[START + XFADE : START + LOOP_LEN + XFADE].copy()
        loop[-XFADE:] = d[START + LOOP_LEN : START + LOOP_LEN + XFADE] * fade_out + d[START : START + XFADE] * fade_in
        tmp = out / f"_{name}.wav"
        with wave.open(str(tmp), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(np.clip(np.round(loop), -32768, 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis",
                        "-q:a", QUALITY, str(out / f"olympus_{name}.ogg")], check=True)
        tmp.unlink()
        print("wrote", out / f"olympus_{name}.ogg")


if __name__ == "__main__":
    main()
