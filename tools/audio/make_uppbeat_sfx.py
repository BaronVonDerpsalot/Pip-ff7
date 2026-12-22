"""Cuts and levels the private Uppbeat downloads into local_music/sfx/ (docs/recipes/music.md).
Usage: python make_uppbeat_sfx.py <folder with the Uppbeat mp3s> <repo>/local_music/sfx
Needs numpy and ffmpeg. The audio is never committed."""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 48000


def load(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def save(path: Path, x: np.ndarray) -> None:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(path)], input=x.astype(np.float32).tobytes(), check=True)


def peak(x: np.ndarray, db: float) -> np.ndarray:
    return x * (10 ** (db / 20) / max(float(np.abs(x).max()), 1e-6))


def rms(x: np.ndarray, db: float) -> np.ndarray:
    """Levels to an average loudness, holding the peaks under full scale with a soft knee."""
    y = x * (10 ** (db / 20) / max(float(np.sqrt(np.mean(x * x))), 1e-6))
    return np.tanh(y / 0.9) * 0.9


def fade(x: np.ndarray, in_s: float, out_s: float) -> np.ndarray:
    a, b = max(int(in_s * SR), 1), max(int(out_s * SR), 1)
    x[:a] *= np.linspace(0, 1, a)[:, None]
    x[-b:] *= np.linspace(1, 0, b)[:, None]
    return x


def trim(x: np.ndarray) -> np.ndarray:
    loud = np.flatnonzero(np.abs(x).max(axis=1) > np.abs(x).max() * 0.02)
    return x[max(loud[0] - 240, 0):loud[-1] + 2400].copy()


def looped(x: np.ndarray, cross_s: float) -> np.ndarray:
    """A seamless loop: the tail is laid over the head at equal power."""
    n = int(cross_s * SR)
    k = np.linspace(0, np.pi / 2, n)[:, None]
    out = x[:-n].copy()
    out[:n] = out[:n] * np.sin(k) + x[-n:] * np.cos(k)
    return out


def footfalls(x: np.ndarray, count: int) -> list[np.ndarray]:
    """Up to `count` single steps: the loudest onsets at least 0.35 s apart."""
    mono = np.abs(x).max(axis=1)
    hop = SR // 200
    env = np.array([mono[i:i + hop].max() for i in range(0, len(mono) - hop, hop)])
    taken: list[int] = []
    for i in np.argsort(env)[::-1]:
        if all(abs(int(i) - j) > 70 for j in taken):
            taken.append(int(i))
        if len(taken) == count:
            break
    out = []
    for i in sorted(taken):
        # back from the loudest moment to where the step begins
        start = i
        while start > 0 and i - start < 24 and env[start - 1] > env[i] * 0.12:
            start -= 1
        a = max(start * hop - hop, 0)
        out.append(fade(x[a:a + int(0.32 * SR)].copy(), 0.004, 0.08))
    return out


def main(src: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)

    def one(pattern: str) -> np.ndarray:
        found = sorted(src.glob(pattern))
        if not found:
            sys.exit("missing %s in %s" % (pattern, src))
        return load(found[0])

    save(out / "fart.ogg", fade(peak(trim(one("fart-hearty-bwomp*.mp3")), -1.0), 0.002, 0.03))
    save(out / "fart_2.ogg", fade(peak(trim(one("fart-quick-squeak*.mp3")), -1.0), 0.002, 0.03))
    save(out / "menu_click.ogg", peak(trim(one("survival-game-ui-menu-click*.mp3")), -3.0))
    save(out / "quest_complete.ogg", peak(one("game-ui-quest-complete*.mp3"), -3.0))
    save(out / "fireworks.ogg", peak(one("fireworks-display*.mp3"), -1.0))
    save(out / "marsh_frogs.ogg", looped(rms(one("frogs-croaking*.mp3"), -18.0), 1.0))
    save(out / "night_crickets.ogg", looped(rms(one("rural-meadow-ambience*.mp3"), -26.0), 3.0))
    for kind, pattern in (("wood", "footsteps-walk-on-wooden*.mp3"), ("grass", "footsteps-walking-through*.mp3")):
        for i, take in enumerate(footfalls(one(pattern), 6)):
            name = "step_%s.ogg" % kind if i == 0 else "step_%s_%d.ogg" % (kind, i + 1)
            save(out / name, peak(take, -3.0))
    print(sorted(p.name for p in out.glob("*.ogg")))


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
