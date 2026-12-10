"""Cut the slice music's four Filmstro states into matching seamless loops and encode them as OGG.

Run by hand (not used by the game). Needs numpy and ffmpeg on PATH.

    python tools/music/make_loops.py <ambient.wav> <uneasy.wav> <alert.wav> <full.wav> <out_dir>

Another track passes its own numbers and names (Gisa, the band minigame's four stems):

    python tools/music/make_loops.py --track gisa --start 1.75 --len 2580500 \
        --names percussion,plucked,strings,tuned <percussion.wav> <plucked.wav> <strings.wav> <tuned.wav> <out_dir>

Every state is cut at the same samples, so the loops stay locked together in Godot's
AudioStreamSynchronized: the loop is LOOP_LEN samples starting at START, and the last XFADE samples
fade into the music that followed START, so the end runs straight back into the start.
The numbers were found for Olympus (62 bpm, 64 beats) by matching the four renders against
themselves; another track needs its own (see docs/recipes/music.md).
"""
import argparse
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
    ap = argparse.ArgumentParser()
    ap.add_argument("--track", default="olympus", help="file prefix: <track>_<name>.ogg")
    ap.add_argument("--start", type=float, default=START / RATE, help="seconds where the loop's crossfade starts")
    ap.add_argument("--len", type=int, default=LOOP_LEN, help="loop length in samples")
    ap.add_argument("--names", default=",".join(NAMES), help="one name per WAV, comma-separated")
    ap.add_argument("files", nargs="+", help="the WAVs, then the output folder")
    args = ap.parse_args()
    *wavs, out_dir = args.files
    names = args.names.split(",")
    start, loop_len = int(round(args.start * RATE)), args.len
    assert len(wavs) == len(names), f"{len(names)} WAVs expected: {names}"
    data = [load(p) for p in wavs]
    lengths = {len(d) for d in data}
    assert len(lengths) == 1, f"the renders differ in length: {lengths}"
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    t = np.linspace(0, 1, XFADE, endpoint=False)[:, None]
    fade_out, fade_in = np.cos(t * np.pi / 2) ** 2, np.sin(t * np.pi / 2) ** 2
    for name, d in zip(names, data):
        loop = d[start + XFADE : start + loop_len + XFADE].copy()
        loop[-XFADE:] = d[start + loop_len : start + loop_len + XFADE] * fade_out + d[start : start + XFADE] * fade_in
        tmp = out / f"_{name}.wav"
        with wave.open(str(tmp), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(np.clip(np.round(loop), -32768, 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis",
                        "-q:a", QUALITY, str(out / f"{args.track}_{name}.ogg")], check=True)
        tmp.unlink()
        print("wrote", out / f"{args.track}_{name}.ogg")


if __name__ == "__main__":
    main()
