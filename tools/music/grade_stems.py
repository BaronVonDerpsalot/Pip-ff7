#!/usr/bin/env python3
"""Says how much a pack of stems gives the layered music to work with (docs/plans/stems.md, "Picking tracks").

  python3 -I tools/music/grade_stems.py <folder of stem packs: zips, or folders of mp3/wav/ogg stems> [name to match]

Uppbeat's packs always hold six files, but the ones with nothing in them are silent. For each track this prints the
layers that really play and how loud, whether the tempo is steady enough to change on the beat, and the longest
stretch where every layer plays, which is what to loop. Needs numpy, scipy and ffmpeg. It only reads; nothing is kept.
"""
import os, subprocess, sys, tempfile, zipfile
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from scipy.signal import stft

RATE = 22050
AUDIO = {".mp3", ".wav", ".ogg"}
QUIET_DB = -45.0      # a layer below this, over the whole track or a stretch of it, isn't playing
STEADY = 0.3          # how well the pulse lines up with itself up to 32 beats later


def db(x):
    return 20 * np.log10(max(float(np.sqrt(np.mean(np.square(x)))), 1e-9)) if len(x) else -180.0


def read(path):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32)


def tempo(mix):
    """(beats a minute, how steady 0..1): the onsets compared with themselves 1 to 32 beats on."""
    _, _, z = stft(mix, RATE, nperseg=1024, noverlap=768)
    o = np.maximum(np.diff(np.log1p(100 * np.abs(z)), axis=1), 0).sum(0)
    o -= np.convolve(o, np.ones(43) / 43, "same")
    ac = np.fft.irfft(np.abs(np.fft.rfft(o, 2 * len(o))) ** 2)[:len(o)]
    ac /= max(ac[0], 1e-9)
    at, frames = np.arange(len(ac)), 60 * RATE / 256
    return max(((sum(np.interp(frames / b * k, at, ac) for k in (1, 2, 4, 8, 16, 32)) / 6, b)
                for b in np.arange(70, 140, 0.1)))[::-1]


def grade(source):
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(source)
        if folder.suffix == ".zip":
            with zipfile.ZipFile(folder) as z:
                for n in z.namelist():
                    if Path(n).suffix.lower() in AUDIO:
                        (Path(tmp) / Path(n).name).write_bytes(z.read(n))
            folder = Path(tmp)
        files = sorted(p for p in folder.iterdir() if p.suffix.lower() in AUDIO)
        parts = {p.stem.split("_")[-1]: read(p) for p in files}
    if not parts:
        return f"{Path(source).name}: no stems in it"
    n = min(map(len, parts.values()))
    parts = {k: v[:n] for k, v in parts.items()}
    playing = {k: v for k, v in parts.items() if db(v) > QUIET_DB}
    bpm, steady = tempo(sum(parts.values()))
    step = RATE * 2
    full = [all(db(v[i:i + step]) > QUIET_DB for v in playing.values()) for i in range(0, n - step, step)]
    best, run = (0, 0), 0
    for i, on in enumerate(full + [False]):
        if on:
            run += 1
        else:
            best, run = max(best, (run, i - run)), 0
    name = Path(source).name.split("-main-version")[0]
    loud = ", ".join(f"{k} {db(v):.0f}" for k, v in sorted(playing.items(), key=lambda kv: -db(kv[1])))
    beat = f"steady {bpm:.1f} bpm" if steady >= STEADY else f"no steady beat ({steady:.2f})"
    whole = f"all together {best[1] * 2}-{(best[1] + best[0]) * 2} s" if best[0] else "never all together"
    return f"{name}: {len(playing)} layers, {beat}, {whole}\n    dB: {loud}"


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    want = sys.argv[2].lower() if len(sys.argv) > 2 else ""
    found = sorted(str(p) for p in Path(sys.argv[1]).iterdir()
                   if (p.is_dir() or "stems" in p.name and p.suffix == ".zip") and want in p.name.lower())
    with Pool(min(4, os.cpu_count() or 1)) as pool:
        for line in pool.imap(grade, found):
            print(line, flush=True)
