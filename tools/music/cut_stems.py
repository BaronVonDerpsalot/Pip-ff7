"""Cut a pack of separated stems (Uppbeat, Demucs) into one loop the Music engine can play as layers.

    python3 -I tools/music/cut_stems.py <unpacked pack> local_music/tracks/<id> --start 57.699 --bpm 105 --beats 64 \
        --gain drums=.7,bass=1.05

Every stem is cut at the same samples: `beats` long from `start` (seconds, on a downbeat), with the last 30 ms faded into
what came before the start, so the end runs into the beginning. `--gain` evens the stems out by ear or by meter; then the
lot is turned down together if they would clip. Drums and bass are saved in mono. Needs ffmpeg and numpy. It leaves
track.json alone if there is one, else writes one to edit. Uppbeat audio stays in local_music/, never in the repo.
"""
import argparse
import json
import subprocess
from pathlib import Path

import numpy as np

RATE = 44100
NAMES = ["drums", "bass", "guitar", "piano", "other", "vocals"]
MONO = ["drums", "bass"]
SEAM = int(0.03 * RATE)
PEAK = 0.89  # the loudest sample of all the stems together: 1 dB of room
JOBS = {"beat": ["drums"], "low": ["bass"], "body": ["guitar", "piano"], "tune": ["other", "vocals"]}


def load(path: Path) -> np.ndarray:
    cmd = ["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("pack")
    ap.add_argument("out")
    ap.add_argument("--start", type=float, required=True)
    ap.add_argument("--bpm", type=float, required=True)
    ap.add_argument("--beats", type=int, required=True)
    ap.add_argument("--gain", default="", help="name=number, comma-separated; 1 for the rest")
    ap.add_argument("--stems", default=",".join(NAMES), help="leave the empty ones out: a silent layer costs as much as a loud one")
    args = ap.parse_args()
    gain = {k: float(v) for k, v in (g.split("=") for g in args.gain.split(",") if g)}
    start, long = round(args.start * RATE), round(args.beats * 60 / args.bpm * RATE)
    fade = np.linspace(0, np.pi / 2, SEAM)[:, None]
    loops = {}
    for name in args.stems.split(","):
        found = sorted(Path(args.pack).glob(f"*_{name}.*"))
        assert len(found) == 1, f"{name}: {len(found)} files in {args.pack}"
        x = load(found[0])
        assert len(x) >= start + long and start >= SEAM, f"{name} is too short for that loop"
        loop = x[start : start + long].copy()
        loop[-SEAM:] = loop[-SEAM:] * np.cos(fade) ** 2 + x[start - SEAM : start] * np.sin(fade) ** 2
        if name in MONO:  # by hand: ffmpeg's own mono comes out 3 dB louder when it is fed floats
            loop = loop.mean(axis=1, keepdims=True)
        loops[name] = loop * gain.get(name, 1.0)
    peak = np.abs(sum(loops.values())).max()
    down = min(1.0, PEAK / peak)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for name, loop in loops.items():
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(loop.shape[1]), "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", str(out / f"{name}.ogg")],
                       input=(loop * down).astype("<f4").tobytes(), check=True)
    print(f"{len(loops)} stems, {long / RATE:.4f} s each, together they peaked at {peak:.2f} and were turned to {down:.2f}")
    info = out / "track.json"
    if not info.exists():
        every = {name: 1.0 for name in loops}
        info.write_text(json.dumps({
            "name": out.name, "bpm": args.bpm, "beats_per_bar": 4, "loop_beats": args.beats, "first_beat": 0.0, "fade_beats": 2,
            "stems": {name: f"{name}.ogg" for name in loops},
            "parts": {job: [s for s in who if s in loops] for job, who in JOBS.items()},
            "back_in": [s for s in ["guitar", "bass", "drums", "vocals", "piano", "other"] if s in loops],
            "moods": [{"name": m, "mix": every} for m in ("explore", "tension", "battle")],
        }, indent="\t") + "\n")
        print("wrote", info)


if __name__ == "__main__":
    main()
