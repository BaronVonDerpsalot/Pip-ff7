"""Make the placeholder music for the layered music engine: four looping stems and three stingers, synthesised
here so they carry no licence. They stand in for Filmstro stems until those are licensed, and have the same
shape: one fixed tempo, every stem the same length and cut at the same sample, stingers that start on a beat.

Run by hand (not used by the game). Needs numpy and ffmpeg on PATH.

    python tools/music/make_placeholder_stems.py assets/music/placeholder

The music: 96 bpm, 4/4, 8 bars (32 beats, 20 s), A minor (Am F C G twice).
  pad     soft chords, the explore layer
  pulse   an eighth-note bass ostinato, added for tension
  drums   kick, snare and a fill, added for battle
  brass   stabs on the chords, added for battle
Stingers, each starting exactly where the engine starts it:
  discover  a rising bell arpeggio, hit on its first sample
  danger    one beat of rising noise, then a low hit on the downbeat (pickup_beats 1 in track.json)
  victory   a two-bar fanfare, hit on its first sample
Every attack is sharp and starts on its sample, so a recording of the game can be checked against the beat grid.
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
BPM = 96.0
BEATS = 32
SPB = 60.0 / BPM
LOOP = int(round(BEATS * SPB * RATE))  # 882000 samples, exactly 20 s
QUALITY = "4"
RNG = np.random.default_rng(7)

# Am F C G, as MIDI notes (root position, octave 3 to 4).
CHORDS = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]


def hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def t_of(n: int) -> np.ndarray:
    return np.arange(n) / RATE


def env(n: int, attack: float, release: float, hold: float | None = None) -> np.ndarray:
    """Linear attack, flat hold, exponential release, n samples long."""
    t = t_of(n)
    e = np.minimum(1.0, t / max(attack, 1e-4))
    if hold is not None:
        tail = np.clip(t - hold, 0.0, None)
        e = e * np.exp(-tail / max(release, 1e-4))
    else:
        e = e * np.exp(-t / max(release, 1e-4))
    return e


def saw(f: float, n: int, detune: float = 0.0) -> np.ndarray:
    ph = (t_of(n) * f * (1 + detune)) % 1.0
    return 2 * ph - 1


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    a = np.exp(-2 * np.pi * cutoff / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        y[i] = acc
    return y


def add(buf: np.ndarray, start: int, sound: np.ndarray, pan: float = 0.0) -> None:
    """Adds a mono sound into a stereo loop buffer, wrapping past the end, so the loop is seamless."""
    left, right = np.sqrt(0.5 * (1 - pan)), np.sqrt(0.5 * (1 + pan))
    idx = (start + np.arange(len(sound))) % len(buf)
    np.add.at(buf[:, 0], idx, sound * left)
    np.add.at(buf[:, 1], idx, sound * right)


def at(beat: float) -> int:
    return int(round(beat * SPB * RATE))


def pad() -> np.ndarray:
    buf = np.zeros((LOOP, 2))
    bar = at(4)
    for b in range(BEATS // 4):
        chord = CHORDS[b % 4]
        n = bar + int(0.4 * RATE)
        e = env(n, 0.02, 0.15, hold=bar / RATE)
        for i, m in enumerate(chord):
            tone = saw(hz(m), n, 0.003) + saw(hz(m), n, -0.004)
            add(buf, at(b * 4), lowpass(tone, 1400.0) * e * 0.07, pan=(i - 1) * 0.5)
    return buf


def pulse() -> np.ndarray:
    buf = np.zeros((LOOP, 2))
    for b in range(BEATS * 2):
        root = CHORDS[(b // 8) % 4][0] - 12
        m = root + (12 if b % 2 else 0)
        n = at(0.45)
        tone = np.sign(np.sin(2 * np.pi * hz(m) * t_of(n))) * 0.6 + saw(hz(m), n) * 0.4
        add(buf, at(b * 0.5), lowpass(tone, 900.0) * env(n, 0.003, 0.09) * 0.6)
    return buf


def kick(n: int) -> np.ndarray:
    t = t_of(n)
    f = 45 + 90 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t / 0.18)


def snare(n: int) -> np.ndarray:
    t = t_of(n)
    noise = lowpass(RNG.uniform(-1, 1, n), 6000.0)
    return (noise * 0.8 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t / 0.08)


def tom(n: int, f0: float) -> np.ndarray:
    t = t_of(n)
    return np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.5 * np.exp(-t / 0.05))) / RATE) * np.exp(-t / 0.15)


def drums() -> np.ndarray:
    buf = np.zeros((LOOP, 2))
    n = at(1)
    for beat in range(BEATS):
        if beat % 4 in (0, 2):
            add(buf, at(beat), kick(n) * 0.7)
        if beat % 4 in (1, 3) and beat < BEATS - 2:
            add(buf, at(beat), snare(n) * 0.35, pan=0.1)
    for i, f in enumerate([220, 200, 170, 150, 130, 110, 100, 90]):  # the fill into the loop
        add(buf, at(BEATS - 2 + i * 0.25), tom(at(0.5), f) * 0.4, pan=0.6 - i * 0.15)
    return buf


def brass() -> np.ndarray:
    buf = np.zeros((LOOP, 2))
    pattern = [0, 1.5, 3]  # stabs on 1, the and of 2, and 4
    for b in range(BEATS // 4):
        chord = CHORDS[b % 4]
        for p in pattern:
            n = at(0.4)
            e = env(n, 0.006, 0.12)
            for i, m in enumerate(chord):
                tone = saw(hz(m + 12), n, 0.002 * i)
                add(buf, at(b * 4 + p), lowpass(tone, 3000.0) * e * 0.14, pan=(i - 1) * 0.4)
    return buf


def bell(f: float, n: int) -> np.ndarray:
    t = t_of(n)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t)) * np.exp(-t / 0.5)


def one_shot(seconds: float) -> np.ndarray:
    return np.zeros((int(seconds * RATE), 2))


def place(buf: np.ndarray, start: int, sound: np.ndarray, pan: float = 0.0) -> None:
    left, right = np.sqrt(0.5 * (1 - pan)), np.sqrt(0.5 * (1 + pan))
    end = min(len(buf), start + len(sound))
    buf[start:end, 0] += sound[: end - start] * left
    buf[start:end, 1] += sound[: end - start] * right


def discover() -> np.ndarray:
    buf = one_shot(4 * SPB + 1.5)
    for i, m in enumerate([69, 72, 76, 81]):
        place(buf, at(i * 0.5), bell(hz(m + 12), int(1.5 * RATE)) * 0.18, pan=-0.4 + i * 0.25)
    return buf


def danger() -> np.ndarray:
    buf = one_shot(SPB + 2.5)
    swell = RNG.uniform(-1, 1, at(1))
    swell = lowpass(swell, 3000.0) * np.linspace(0, 1, len(swell)) ** 3 * 0.25
    place(buf, 0, swell)
    n = int(2.0 * RATE)
    hit = kick(n) * 0.8
    for m in [45, 46, 51]:  # A, Bb, Eb: a tritone cluster
        hit += saw(hz(m), n) * np.exp(-t_of(n) / 0.6) * 0.12
    place(buf, at(1), lowpass(hit, 2500.0))
    return buf


def victory() -> np.ndarray:
    buf = one_shot(8 * SPB + 1.0)
    notes = [(0, 0.5, 69), (0.5, 0.5, 72), (1, 0.5, 76), (1.5, 1.5, 81), (3, 0.5, 79), (3.5, 0.5, 81), (4, 4, 81)]
    for beat, length, m in notes:
        n = at(length) + int(0.3 * RATE)
        e = env(n, 0.005, 0.2, hold=length * SPB)
        for d in (0.0, 0.004):
            place(buf, at(beat), lowpass(saw(hz(m), n, d), 3500.0) * e * 0.09)
        place(buf, at(beat), lowpass(saw(hz(m - 12), n), 2000.0) * e * 0.06, pan=-0.3)
    place(buf, 0, kick(at(1)) * 0.5)
    place(buf, at(4), kick(at(1)) * 0.5)
    return buf


def write(path: Path, data: np.ndarray) -> None:
    peak = np.max(np.abs(data))
    assert peak < 1.0, f"{path.name} clips (peak {peak:.2f})"
    tmp = path.with_suffix(".wav")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(np.round(data * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(tmp), "-c:a", "libvorbis", "-q:a", QUALITY, str(path)], check=True)
    tmp.unlink()
    print(f"wrote {path} ({len(data) / RATE:.3f} s, peak {peak:.2f})")


def main() -> None:
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, make in [("pad", pad), ("pulse", pulse), ("drums", drums), ("brass", brass)]:
        write(out / f"{name}.ogg", make())
    for name, make in [("discover", discover), ("danger", danger), ("victory", victory)]:
        write(out / f"stinger_{name}.ogg", make())


if __name__ == "__main__":
    main()
