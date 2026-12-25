#!/usr/bin/env python3
"""Makes the dev log's obnoxious anime tracks and its bonks from nothing, so there is no licence to worry about (THE-179).

    python3 tools/devlog_credits/make_music.py [track ...]      # needs numpy, scipy and ffmpeg

Writes audio/<track>.ogg, audio/<track>.json (the tempo and where the drop is, read by devlog_credits.gd) and
audio/sfx_*.ogg. All tracks share one song: the drop at bar 36, up a tone because of course it is, up a bit
more every 16 bars for as long as there are mistakes to get through (MORE_BARS), then a whole chorus of "Jingle Bells" (James Lord Pierpont, 1857, long out of copyright), up another, and a music box to finish.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "assets/devlog/audio"
RNG = np.random.default_rng(179)
MORE_BARS = 0   # 0, 16 or 32: extra drop, at about 2 bars a mistake
FIRST_BAR, DROP_BAR, END_BAR = 4, 36, 52 + MORE_BARS  # headbutts from, head off at, dropkick at
CREDITS_BAR, SOON_BAR, PILOT_BAR, BARS = END_BAR + 16, END_BAR + 32, END_BAR + 35, END_BAR + 42  # stomping stops at CREDITS_BAR

TRACKS = {
    "denpa": {"bpm": 178, "title": "Denpa: happy hardcore with piano stabs"},
    "kawaii": {"bpm": 160, "title": "Kawaii future bass: wobbling chords and bells"},
    "chiptune": {"bpm": 170, "title": "Chiptune eurobeat: a games console having a breakdown"},
}
# The chords every anime ending owes money to: IV V iii vi, IV V I I (in F).
CHORDS = [[58, 62, 65, 69], [60, 64, 67, 70], [57, 60, 64, 67], [62, 65, 69, 72],
          [58, 62, 65, 69], [60, 64, 67, 70], [53, 57, 60, 64], [53, 57, 60, 65]]
_ = None
HOOK = [81, _, 81, 79, _, 77, 79, _, 79, _, 79, 76, _, 72, 74, 76, 76, _, 81, _, 79, 76, _, 72, 74, _, _, 77, 81, _, 84, _,
        86, _, 86, 84, _, 81, 84, _, 84, _, 79, _, 81, 82, 81, 79, 81, _, 77, _, 72, 77, 81, 84, 81, _, 79, _, 77, _, _, _]

JINGLE = """A.A.A... A.A.A... A.C.F..G A....... B.B.B..B B.A.A.AA A.G.G.A. G...C...
            A.A.A... A.A.A... A.C.F..G A....... B.B.B..B B.A.A.AA C.C.B.G. F......."""
JINGLE_NOTES = {"F": 77, "G": 79, "A": 81, "B": 82, "C": 84, ".": None}
F, BB, G7, C7 = [53, 57, 60, 65], [58, 62, 65, 70], [55, 59, 62, 65], [60, 64, 67, 70]
JINGLE_CHORDS = [F, F, F, F, BB, F, G7, C7, F, F, F, F, BB, F, C7, F]


def hz(note: float) -> float:
    return 440.0 * 2 ** ((note - 69) / 12)


def filt(x: np.ndarray, freq, kind: str) -> np.ndarray:
    return sosfilt(butter(2, freq, kind, fs=SR, output="sos"), x, axis=0)


def env(n: int, attack: float, decay: float, release: float = 0.02) -> np.ndarray:
    t = np.arange(n) / SR
    e = np.minimum(t / attack, 1.0) * np.exp(-t / decay)
    r = min(n, int(release * SR))
    e[n - r:] *= np.linspace(1, 0, r)
    return e


def saw(freq: float, n: int, phase: float = 0.0) -> np.ndarray:
    """A band-limited saw: 24 harmonics, fewer if they would pass 15 kHz."""
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k in range(1, min(24, int(15000 / freq)) + 1):
        out += np.sin(2 * np.pi * (k * freq * t + k * phase)) / k
    return out * 0.6


def supersaw(note: float, n: int) -> np.ndarray:
    left, right = np.zeros(n), np.zeros(n)
    for i, cents in enumerate((-17, -9, 0, 8, 16)):
        s = saw(hz(note + cents / 100), n, RNG.random())
        pan = i / 4
        left += s * (1 - pan * 0.8)
        right += s * (0.2 + pan * 0.8)
    return np.stack([left, right], 1) * 0.3


def square(note: float, n: int, duty: float = 0.5) -> np.ndarray:
    p = (hz(note) * np.arange(n) / SR) % 1.0
    return np.where(p < duty, 0.5, -0.5)


def bell(note: float, n: int) -> np.ndarray:
    t = np.arange(n) / SR
    f = hz(note)
    return np.sin(2 * np.pi * f * t + 1.8 * np.sin(2 * np.pi * f * 3.01 * t) * np.exp(-t * 14)) * np.exp(-t * 5)


def piano(note: float, n: int) -> np.ndarray:
    t = np.arange(n) / SR
    f = hz(note)
    return sum(np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) * np.exp(-t * (3 + 2.2 * k)) / k ** 0.8
               for k in range(1, 9)) * 0.5


def shout(n: int, base: float = 430.0, up: float = 1.25) -> np.ndarray:
    """A tiny cartoon person shouting "hai!". Nobody was recorded, or harmed."""
    t = np.arange(n) / SR
    f = base * (1 + (up - 1) * np.minimum(t / 0.09, 1)) * (1 + 0.012 * np.sin(2 * np.pi * 7 * t))
    src = 2 * ((np.cumsum(f) / SR) % 1.0) - 1
    a = sum(filt(src, (c * 0.88, c * 1.12), "bandpass") * g for c, g in ((950, 1), (1500, .8), (3300, .35)))
    i = sum(filt(src, (c * 0.88, c * 1.12), "bandpass") * g for c, g in ((430, .9), (2800, .9), (3700, .45)))
    mix = np.clip((t - 0.07) / 0.08, 0, 1)
    out = a * (1 - mix) + i * mix
    breath = filt(RNG.standard_normal(n), 2500, "highpass") * np.exp(-t * 60) * 0.25
    return (out * 1.6 + breath) * np.minimum(t / 0.012, 1) * np.exp(-np.maximum(t - 0.12, 0) * 16)


def kick(hard: bool) -> np.ndarray:
    n = int(0.26 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * (48 * t + (240 if hard else 150) / 32 * (1 - np.exp(-32 * t)))) * np.exp(-t * 11)
    return np.tanh(body * (4.5 if hard else 1.8)) * 0.8


def clap() -> np.ndarray:
    n = int(0.2 * SR)
    t = np.arange(n) / SR
    e = np.exp(-t * 24) + 0.7 * np.exp(-np.abs(t - 0.012) * 500) + 0.6 * np.exp(-np.abs(t - 0.024) * 500)
    return filt(RNG.standard_normal(n), (900, 6500), "bandpass") * e * 0.75


def sleigh() -> np.ndarray:
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    ring = sum(np.sin(2 * np.pi * f * t + f) for f in (4210, 5130, 6370, 7450, 8890)) / 5
    return (ring + filt(RNG.standard_normal(n), 6000, "highpass") * 0.5) * np.exp(-t * 32) * np.minimum(t / 0.004, 1)


def hat(length: float = 0.05) -> np.ndarray:
    n = int(length * SR)
    return filt(RNG.standard_normal(n), 8000, "highpass") * np.exp(-np.arange(n) / SR * 3.2 / length) * 0.4


class Song:
    def __init__(self, bpm: float) -> None:
        self.beat = 60.0 / bpm
        n = int((BARS * 4 * self.beat + 1.5) * SR)
        self.dry, self.ducked, self.wet = (np.zeros((n, 2)) for _i in range(3))
        self.kicks: list[float] = []

    def n(self, beats: float) -> int:
        return int(beats * self.beat * SR)

    def put(self, bus: np.ndarray, beat: float, x: np.ndarray, gain: float = 1.0, pan: float = 0.0) -> None:
        if x.ndim == 1:
            x = np.stack([x * (1 - max(pan, 0)), x * (1 + min(pan, 0))], 1)
        at = int(beat * self.beat * SR)
        x = x[:len(bus) - at]
        bus[at:at + len(x)] += x * gain

    def mix(self) -> np.ndarray:
        duck = np.ones(len(self.dry))
        for k in self.kicks:
            at = int(k * self.beat * SR)
            m = min(int(self.beat * SR * 0.8), len(duck) - at)
            duck[at:at + m] = np.minimum(duck[at:at + m], 0.15 + 0.85 * np.linspace(0, 1, m) ** 0.7)
        send = self.wet + self.ducked * 0.12
        echo = np.zeros_like(send)
        for i, (beats, g) in enumerate(((0.75, .34), (1.5, .2), (2.25, .11), (0.09, .3), (0.17, .22), (0.29, .16))):
            d = self.n(beats)
            echo[d:] += (send[:-d][:, ::-1] if i % 2 else send[:-d]) * g
        x = self.dry + (self.ducked + self.wet + filt(echo, 300, "highpass")) * duck[:, None]
        x = np.tanh(x * 0.85)
        return x / np.abs(x).max() * 0.89


def make_track(name: str) -> None:
    bpm = TRACKS[name]["bpm"]
    s = Song(bpm)
    chip, denpa, kawaii = name == "chiptune", name == "denpa", name == "kawaii"
    kicks, claps, hats, opens = kick(not kawaii), clap(), hat(), hat(0.16)

    bells = sleigh()
    jingle = [JINGLE_NOTES[c] for c in "".join(JINGLE.split())]

    for bar in range(BARS):
        b = bar * 4.0
        key = 2 + (bar - DROP_BAR) // 16 if DROP_BAR <= bar < END_BAR else 3 + (END_BAR - DROP_BAR) // 16 if END_BAR <= bar < CREDITS_BAR else 0
        carol = bar < FIRST_BAR or END_BAR <= bar
        verse = (bar if bar < FIRST_BAR else bar - END_BAR) % 16
        chord = [c + key for c in (JINGLE_CHORDS[verse] if carol else CHORDS[bar % 8])]
        tune = jingle[verse * 8:verse * 8 + 8] if carol else HOOK[(bar % 8) * 8:(bar % 8) * 8 + 8]
        hook = [h + key if h else None for h in tune]
        intro, outro = bar < FIRST_BAR, bar >= CREDITS_BAR
        if not outro:
            for i in range(8):
                s.put(s.dry, b + i / 2, bells, 0.34 if i % 2 == 0 else 0.2, 0.25)
        build = 28 <= bar < DROP_BAR
        full = 20 <= bar < 28 or DROP_BAR <= bar < CREDITS_BAR
        drop = DROP_BAR <= bar < CREDITS_BAR
        last_of_build = bar == DROP_BAR - 1

        if intro or outro:  # a music box, for the good times
            if bar >= SOON_BAR:  # slower and slower: a bar of tune, then a held chord
                hook = hook if bar in (PILOT_BAR, PILOT_BAR + 2) else [chord[0] + 24] + [None] * 7
            if bar < BARS - 1:
                for i, h in enumerate(hook):
                    if h:
                        s.put(s.wet, b + i / 2, bell(h, s.n(2)), 0.22, 0.3 * (-1) ** i)
                for c in chord:
                    s.put(s.wet, b, piano(c, s.n(4)) * env(s.n(4), .01, 2), 0.13)
                    if outro:
                        s.put(s.ducked, b, supersaw(c, s.n(4)) * env(s.n(4), .3, 9, .3)[:, None], 0.035)
            if bar == FIRST_BAR - 1:
                s.put(s.dry, b + 3, shout(s.n(1)), 0.8)
            if bar == CREDITS_BAR:
                s.put(s.dry, b, kicks, 0.9)
            continue

        # drums
        if not last_of_build:
            for beat in range(4):
                half_time = kawaii and full and beat not in (0,)
                if (not build or bar < 32 or beat % 2 == 0) and not half_time:
                    s.put(s.dry, b + beat, kicks, 0.85 if full else 0.62)
                    s.kicks.append(b + beat)
                if kawaii and full and beat == 2:
                    s.put(s.dry, b + 2.5, kicks, 0.8)
                    s.kicks.append(b + 2.5)
                if (beat % 2 == 1 and bar >= 12 and not kawaii) or (kawaii and bar >= 12 and beat == 2):
                    s.put(s.dry, b + beat, claps, 0.8 if full else 0.5)
                if bar >= 8 and not build:
                    s.put(s.dry, b + beat + 0.5, opens, 0.55 if full else 0.3)
                if full or (12 <= bar and not build):
                    for q in (0, .25, .75):
                        s.put(s.dry, b + beat + q, hats, 0.4, 0.3)
        if bar >= 32 and build:  # the snare roll, which gets faster because it is worried
            step = {32: 1.0, 33: 0.5, 34: 0.25, 35: 0.125}[bar]
            for i in range(int((3 if last_of_build else 4) / step)):
                s.put(s.dry, b + i * step, claps, 0.25 + 0.12 * (bar - 32) + 0.1 * i * step / 4)
        if bar == 32:
            n = s.n(15)
            t = np.linspace(0, 1, n)
            noise = filt(RNG.standard_normal(n), 3000, "highpass") * t ** 2
            siren = np.sin(2 * np.pi * np.cumsum(300 + 1500 * t ** 2) / SR) * t ** 2
            s.put(s.dry, b, noise * 0.16 + siren * 0.13)
        if last_of_build:
            s.put(s.dry, b + 3, shout(s.n(1), 470, 1.4), 1.1)
            continue  # the last beat is silent, so the head has time to think about what it is about to do
        if bar == 20 or drop and (bar - DROP_BAR) % 8 == 0:
            n = s.n(6)
            crash = filt(RNG.standard_normal((n, 2)), 4000, "highpass") * np.exp(-np.arange(n) / SR * 2.4)[:, None]
            s.put(s.dry, b, crash, 0.3)
        if full and bar % 2 == 1:
            s.put(s.dry, b + 3, shout(s.n(1), 400 + 40 * (bar % 4)), 0.62, 0.35)
            if drop:
                s.put(s.dry, b + 3.5, shout(s.n(1), 500), 0.62, -0.35)

        # bass
        root = chord[0] - 24 if chord[0] > 57 else chord[0] - 12
        if kawaii and full:
            n = s.n(4)
            s.put(s.ducked, b, np.tanh(np.sin(2 * np.pi * hz(root) * np.arange(n) / SR) * 2.5) * env(n, .005, 3), 0.42)
        else:
            for i in range(8):
                if denpa and i % 2 == 0:
                    continue
                n = s.n(0.45)
                note = root + (12 if chip and i % 2 else 0)
                x = square(note, n, .25) if chip else filt(saw(hz(note), n) + saw(hz(note + .1), n), 1100, "lowpass")
                s.put(s.ducked, b + i / 2, x * env(n, .003, .25), 0.4 if full else 0.3)

        # chords
        if chip:
            for i in range(32):  # arpeggios, the only chord a 1985 sound chip can afford
                n = s.n(0.125)
                s.put(s.ducked, b + i / 8, square(chord[i % 4] + 12, n, .25) * env(n, .001, .09, .004),
                      0.2 if full else 0.13, 0.4 * (-1) ** i)
        elif kawaii and full:
            for start, length, lfo in ((0, 1.5, 3), (1.5, 1, 4), (2.5, .5, 4), (3, 1, 6)):
                n = s.n(length)
                wob = 0.35 + 0.65 * np.abs(np.sin(np.pi * lfo * np.arange(n) / n * length)) ** 1.4
                x = sum(supersaw(c, n) for c in chord + [chord[0] + 12, chord[1] + 12])
                s.put(s.ducked, b + start, x * (wob * env(n, .008, 3))[:, None], 0.17)
        elif denpa and bar >= 12:
            for start in (0, .75, 1.5, 2.5, 3.25):
                n = s.n(.6)
                for c in chord + [chord[0] + 12]:
                    s.put(s.ducked, b + start, piano(c, n) * env(n, .002, .5), 0.3 if full else 0.2)
        if build or (not chip and bar < 12):
            for c in chord:
                s.put(s.ducked, b, supersaw(c, s.n(4)) * env(s.n(4), .08, 6)[:, None], 0.09)

        # the tune
        if bar >= 12 or bar % 2 == 0:
            for i, h in enumerate(hook):
                if not h:
                    continue
                n = s.n(0.5 if i < 7 and hook[i + 1] else 0.95)
                if full and chip:
                    s.put(s.wet, b + i / 2, square(h, n) * env(n, .002, .4), 0.3)
                    s.put(s.wet, b + i / 2, square(h - 5, n, .125) * env(n, .002, .3), 0.1)
                elif full:
                    s.put(s.wet, b + i / 2, supersaw(h, n) * env(n, .004, .6)[:, None], 0.36 if denpa else 0.24)
                    s.put(s.wet, b + i / 2, bell(h + 12, n), 0.16)
                else:
                    x = square(h, n, .125) * .7 if chip else bell(h, n)
                    s.put(s.wet, b + i / 2, x * env(n, .002, .3), 0.27)
        if drop:  # sparkles
            for i in range(16):
                n = s.n(.25)
                note = chord[(i * 3) % 4] + 24
                x = square(note, n, .125) * .5 if chip else bell(note, n)
                s.put(s.wet, b + i / 4, x * env(n, .002, .12), 0.09, 0.6 * (-1) ** i)

    save(name, s.mix(), 5)
    (OUT / f"{name}.json").write_text(json.dumps({
        "title": TRACKS[name]["title"], "file": f"{name}.ogg", "bpm": bpm, "first_beat": 0.0, "first_bar": FIRST_BAR,
        "drop_bar": DROP_BAR, "end_bar": END_BAR, "credits_bar": CREDITS_BAR, "soon_bar": SOON_BAR,
        "pilot_bar": PILOT_BAR, "bars": BARS}, indent="\t") + "\n")


def save(name: str, x: np.ndarray, quality: int) -> None:
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), str(OUT / f"{name}.ogg")],
                   input=x.astype("<f4").tobytes(), check=True)


def make_sfx() -> None:
    def t_(length: float) -> np.ndarray:
        return np.arange(int(length * SR)) / SR

    def noise(t: np.ndarray, lo: float, hi: float) -> np.ndarray:
        return filt(RNG.standard_normal(len(t)), (lo, hi), "bandpass")

    def norm(x: np.ndarray, peak: float = 0.9) -> np.ndarray:
        return x / np.abs(x).max() * peak

    t = t_(0.3)  # skull on plaster, hollow
    save("sfx_bonk", norm(np.sin(2 * np.pi * (190 * t + 2.5 * (1 - np.exp(-40 * t)))) * np.exp(-t * 22)
                          + 0.5 * np.sin(2 * np.pi * 610 * t) * np.exp(-t * 45) + noise(t, 800, 4000) * np.exp(-t * 120)), 4)
    t = t_(0.6)  # the same, with consequences
    save("sfx_crack", norm(np.tanh(3 * np.sin(2 * np.pi * (75 * t + 4 * (1 - np.exp(-30 * t)))) * np.exp(-t * 12))
                           + noise(t, 1500, 9000) * (np.exp(-t * 60) + .7 * np.exp(-np.abs(t - .05) * 200)
                                                     + .5 * np.exp(-np.abs(t - .11) * 160)) * 1.4
                           + noise(t, 300, 2500) * np.exp(-t * 9) * .25), 4)
    t = t_(0.35)  # wet
    save("sfx_squelch", norm(np.sin(2 * np.pi * (110 * t + 2 * (1 - np.exp(-25 * t)))) * np.exp(-t * 16)
                             + noise(t, 300, 1400) * np.exp(-t * 18) * (1 + np.sin(2 * np.pi * 42 * t)) * .8), 4)
    t = t_(0.25)  # something leaving
    save("sfx_pop", norm(np.sin(2 * np.pi * np.cumsum(300 + 900 * np.minimum(t / .05, 1)) / SR) * np.exp(-t * 26)), 4)
    t = t_(1.3)  # a head, in flight, reconsidering
    save("sfx_whistle", norm(np.sin(2 * np.pi * np.cumsum(500 + 1300 * np.sin(np.pi * np.minimum(t / 1.15, 1)) ** .8
                                                         + 25 * np.sin(2 * np.pi * 9 * t)) / SR)
                             * np.minimum(t / .03, 1) * np.clip((1.25 - t) / .1, 0, 1), .5), 4)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    make_sfx()
    for track in sys.argv[1:] or TRACKS:
        make_track(track)
        print("made", track)
