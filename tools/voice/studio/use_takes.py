"""Puts the voice studio's takes into the game: trims the key clicks and dead air, evens the loudness, writes .ogg.

    python tools/voice/studio/use_takes.py [studio folder]     (needs numpy and ffmpeg)

Takes the ticked takes of a line, or every take still in its folder when none is ticked. Only the lines the game plays
(docs/recipes/voice-studio.md). THE REPO IS PUBLIC: ask the user before committing what this writes.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

REPO = Path(__file__).resolve().parents[3]
PIP = REPO / "assets/audio/pip"
SNAP = REPO / "assets/minigames/hello_snap"
RATE = 48000
# How loud each is meant to be (dB, voiced RMS): the cheekier the hello, the louder.
LOUD = {"hello_l1": -19.0, "hello_hi": -19.0, "hello_l2": -18.0, "hello_l3": -16.0, "snap_bellow": -15.0}


def load(path: Path) -> np.ndarray:
    cmd = ["ffmpeg", "-v", "error", "-i", str(path), "-af", "highpass=f=70", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(np.float64)


def clean(x: np.ndarray, target: float) -> np.ndarray:
    hop = RATE // 100
    n = len(x) // hop
    db = 10 * np.log10((x[: n * hop].reshape(n, hop) ** 2).mean(1) + 1e-12)
    on = db > max(db.max() - 35, -55)
    # Speech is sound lasting 40 ms or more; a key click is shorter.
    runs, start = [], None
    for i, v in enumerate([*on, False]):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start >= 4:
                runs.append((start, i))
            start = None
    if not runs:
        raise ValueError("no sound in it")
    a, b = max(0, runs[0][0] * hop - RATE // 33), min(len(x), runs[-1][1] * hop + RATE // 12)
    loud = 10 * np.log10(np.mean([10 ** (db[i] / 10) for s, e in runs for i in range(s, e)]))
    y = x[a:b] * 10 ** (min(target - loud, 16.0) / 20)
    over = np.abs(y) > 0.6  # soft knee, so a peaky take still comes up to level without clipping
    y[over] = np.sign(y[over]) * (0.6 + 0.28 * np.tanh((np.abs(y[over]) - 0.6) / 0.28))
    head, tail = RATE // 200, min(len(y), RATE // 14)  # a longer tail: some takes stop mid-note
    y[:head] *= np.linspace(0, 1, head)
    y[-tail:] *= np.linspace(1, 0, tail)
    return y


def save(y: np.ndarray, path: Path) -> None:
    cmd = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(RATE), "-i", "-",
           "-c:a", "libvorbis", "-q:a", "5", str(path)]
    subprocess.run(cmd, input=y.astype(np.float32).tobytes(), check=True)


def main() -> None:
    studio = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO.parent / "kept-assets/voice/studio"
    saved = studio / "studio.json"
    stars = json.loads(saved.read_text(encoding="utf-8")).get("stars", {}) if saved.exists() else {}
    for folder in sorted(studio.iterdir()):
        line = folder.name
        if re.fullmatch(r"hello_(l[123]|hi)|pip_name|pip_mynameis", line):
            out, stem, first = PIP, line, f"{line}_1"
        elif line.startswith("snap_"):
            out, stem = SNAP, line.removeprefix("snap_")
            first = stem
        else:
            continue
        ticked = stars.get(line, [])
        ticked = [ticked] if isinstance(ticked, str) else ticked
        takes = [folder / t for t in ticked if (folder / t).is_file()] or sorted(folder.glob("*.wav"))
        if not takes:
            continue
        out.mkdir(parents=True, exist_ok=True)
        keep = set()
        for i, take in enumerate(takes, 1):
            name = first if i == 1 else f"{stem}_{i}"
            save(clean(load(take), LOUD.get(line, -18.0)), out / f"{name}.ogg")
            keep.add(name)
        for old in out.glob(f"{stem}*.ogg"):  # takes dropped since last time
            if re.fullmatch(re.escape(stem) + r"(_\d+)?", old.stem) and old.stem not in keep:
                old.unlink()
                Path(f"{old}.import").unlink(missing_ok=True)
        print(f"{line}: {len(takes)}")


if __name__ == "__main__":
    main()
