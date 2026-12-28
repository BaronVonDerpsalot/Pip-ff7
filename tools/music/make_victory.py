"""Make the tune a won fight plays (assets/music/victory/victory.ogg): a four-bar fanfare that ends on a parp, then
eight easy bars that go round while the player reads what he won. Synthesised here, our own tune, so no licence.

Run by hand (not used by the game). Needs numpy and ffmpeg on PATH.

    python tools/music/make_victory.py

120 bpm, 4/4, F major. The fanfare is exactly 8 seconds and the loop starts there: Combat.VICTORY_LOOP. The loop's own
tails wrap round to its start, so it goes round without a seam.
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 44100
SPB = 0.5
FANFARE = 16  # beats
LOOP = 32
OUT = Path(__file__).resolve().parents[2] / "assets/music/victory/victory.ogg"
RNG = np.random.default_rng(3)


def hz(m: float) -> float:
    return 440.0 * 2 ** ((m - 69) / 12)


def tone(m: float, seconds: float, partials: int, bright: float, attack=0.012, release=0.12, vibrato=0.0, decay=0.0) -> np.ndarray:
    """An additive note: `bright` is how slowly the partials fall away, and they open as the note starts, as brass does."""
    n = int((seconds + release * 4) * RATE)
    t = np.arange(n) / RATE
    env = np.minimum(1, t / attack) * np.where(t > seconds, np.exp(-(t - seconds) / release), 1.0)
    if decay:
        env *= np.exp(-t / decay)
    wob = 1 + vibrato * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - 0.2) * 4, 0, 1)
    phase = 2 * np.pi * np.cumsum(hz(m) * wob) / RATE
    out = np.zeros(n)
    for k in range(1, partials + 1):
        if hz(m) * k < 15000:
            opening = 1 - np.exp(-t / (0.008 * k))
            out += np.sin(phase * k) * k ** (-1 / bright) * opening
    return out * env


def brass(m, s): return tone(m, s, 14, 0.8, vibrato=0.004) * 0.5
def horn(m, s): return tone(m, s, 7, 0.55, attack=0.03) * 0.5
def tuba(m, s): return tone(m, s, 8, 0.6, attack=0.02, release=0.08) * 0.9
def pluck(m, s): return tone(m, s, 6, 0.5, attack=0.003, release=0.05, decay=0.16) * 0.5
def marimba(m, _s):
    body = tone(m, 0.5, 1, 1, attack=0.002, decay=0.28)
    knock = tone(m + 24, 0.2, 1, 1, attack=0.002, decay=0.06) * 0.35
    body[: len(knock)] += knock
    return body * 0.8


def parp(m: float, s: float) -> np.ndarray:
    """The tuba player has had beans: a sagging, fluttering reed."""
    n = int(s * RATE)
    t = np.arange(n) / RATE
    f = hz(m) * (1 + 0.10 * np.exp(-t / 0.05) - 0.12 * (t / s) ** 2) * (1 + 0.03 * np.sin(2 * np.pi * 23 * t))
    ph = np.cumsum(f) / RATE % 1.0
    buzz = np.clip(np.sin(2 * np.pi * ph) * 3 + 0.8 * np.sin(4 * np.pi * ph), -1, 1)
    flutter = 0.7 + 0.3 * np.sign(np.sin(2 * np.pi * np.cumsum(27 - 10 * t / s) / RATE))
    env = np.minimum(1, t / 0.01) * np.minimum(1, (s - t) / 0.06)
    out = np.convolve(buzz * flutter, np.ones(24) / 24, "same")
    return out * env


def drum(kind: str) -> np.ndarray:
    t = np.arange(int(0.35 * RATE)) / RATE
    if kind == "kick":
        return np.sin(2 * np.pi * np.cumsum(48 + 80 * np.exp(-t / 0.03)) / RATE) * np.exp(-t / 0.12)
    noise = np.diff(RNG.uniform(-1, 1, len(t) + 1))
    return noise * np.exp(-t / (0.09 if kind == "snare" else 0.025)) * (0.5 if kind == "snare" else 0.3)


def put(buf, beat, sound, vol, pan=0.0, wrap=0):
    """Adds a sound at a beat. Past the end it comes round to beat `wrap`."""
    i = int(round(beat * SPB * RATE)) + np.arange(len(sound))
    w = int(round(wrap * SPB * RATE))
    i = np.where(i >= len(buf), (i - w) % (len(buf) - w) + w, i)
    np.add.at(buf[:, 0], i, sound * vol * np.sqrt((1 - pan) / 2))
    np.add.at(buf[:, 1], i, sound * vol * np.sqrt((1 + pan) / 2))


CH = {"F": [53, 57, 60], "Bb": [53, 58, 62], "C": [52, 55, 60], "Dm": [53, 57, 62], "Gm": [55, 58, 62]}
ROOT = {"F": 41, "Bb": 46, "C": 36, "Dm": 38, "Gm": 43}


def main() -> None:
    buf = np.zeros((int((FANFARE + LOOP) * SPB * RATE), 2))
    say = lambda b, s, v, p=0.0: put(buf, b, s, v, p, FANFARE)
    # The fanfare: the tune climbs in three goes, and the tuba spoils the last chord.
    tune = [(0, .5, 65), (.5, .5, 69), (1, 1, 72), (2, .5, 69), (2.5, .5, 72), (3, 1, 77),
            (4, .75, 74), (4.75, .25, 72), (5, .5, 70), (5.5, .5, 74), (6, 1.5, 77), (7.5, .5, 74),
            (8, .5, 72), (8.5, .5, 74), (9, .5, 76), (9.5, .5, 77), (10, 1, 79), (11, .5, 76), (11.5, .5, 79), (12, 2, 81)]
    for b, d, m in tune:
        say(b, brass(m, d * SPB * .85), .20, .15)
        say(b, brass(m - (4 if m in (81, 76, 69) else 5), d * SPB * .85), .11, -.25)
    for b, d, c in [(0, 2, "F"), (2, 2, "F"), (4, 2, "Bb"), (6, 2, "Bb"), (8, 2, "C"), (10, 2, "C"), (12, 2, "F")]:
        for i, m in enumerate(CH[c]):
            say(b, horn(m, d * SPB * .9), .10, (i - 1) * .4)
        say(b, tuba(ROOT[c], d * SPB * .5), .22)
        say(b, drum("kick"), .35)
        say(b + 1, drum("snare"), .22, .1)
    for i in range(6):
        say(11 + i / 6, drum("snare"), .08 + .03 * i, .1)
    say(12, drum("kick"), .45)
    say(14.5, parp(36, .5), .20)
    # The easy bit: oom-pah underneath, marimba on top, one horn answering.
    bars = ["F", "F", "Bb", "C", "F", "Dm", "Gm", "C"]
    for i, c in enumerate(bars):
        b0 = FANFARE + i * 4
        for k in (0, 2):
            say(b0 + k, tuba(ROOT[c] + (7 if k and c != "Bb" else -5 if k else 0), .28), .19)
            say(b0 + k, drum("kick"), .16)
            for j, m in enumerate(CH[c]):
                say(b0 + k + 1, pluck(m + 12, .12), .10, (j - 1) * .5)
        for k in range(8):
            say(b0 + k / 2, drum("hat"), .05 if k % 2 else .025, .3)
    top = [(0, 77), (1, 81), (1.5, 79), (2, 77), (3, 72), (4.5, 74), (5, 77), (6, 81), (8, 82), (9, 81), (9.5, 79), (10, 77), (11, 74),
           (12, 76), (13, 79), (14, 72), (16, 77), (17, 81), (17.5, 79), (18, 77), (19, 84), (20.5, 81), (21, 77), (22, 74),
           (24, 79), (24.5, 77), (25, 74), (26, 70), (27, 74), (28, 76), (28.5, 74), (29, 72), (30, 76), (31, 79)]
    for b, m in top:
        say(FANFARE + b, marimba(m, 0), .26, .2)
    for b, d, m in [(6.5, 1.2, 69), (14.5, 1.2, 67), (22.5, 1.2, 65), (30.5, 1.0, 64)]:
        say(FANFARE + b, horn(m, d * SPB), .16, -.4)
    # A little room: a few quiet, late copies, the ears' idea of a bandstand.
    wet = np.zeros_like(buf)
    for ms, g in [(31, .16), (47, .13), (71, .10), (109, .07), (163, .05)]:
        d = int(ms * RATE / 1000)
        wet[d:, ::-1 if ms % 2 else 1] += buf[:-d] * g
    out = buf + wet
    out *= 0.8 / np.max(np.abs(out))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    wav = OUT.with_suffix(".wav")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(np.round(out * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5", str(OUT)], check=True)
    wav.unlink()
    print(f"wrote {OUT} ({len(out) / RATE:.1f} s)")


if __name__ == "__main__":
    main()
