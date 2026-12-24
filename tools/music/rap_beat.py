"""Renders the Backstage Tent's own music (THE-310): a hip-hop beat with a tuba in it, written for Pip. The drums, sub and scratches
are made here from sines and noise; the tuba, plucks, bells and brass are the FluidR3 General MIDI soundfont (MIT licence). So
everything it writes may be shipped. Same set-up as nursery_tunes.py, plus numpy.

    python3 tools/music/rap_beat.py assets/music/rap

- rap_drums, rap_bass, rap_plucks, rap_bells: four parts of 8 bars that lock together, for the decks and while he plays for time.
- rap_0 to rap_9: one verse (4 bars) each for the rap itself. Every one is quicker, higher and busier than the last: they are
  separate takes, not one sped up, so his band doesn't turn into chipmunks. SPEEDS and UP in scripts/rooms/backstage_tent.gd are the same numbers.
- rap_word: one "wah" on a muted trumpet, G4, which the game plays for each syllable (he has no voice of his own).
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

from nursery_tunes import RATE, SF2, line, midi, shift

BPMS = [84, 88, 94, 101, 109, 118, 128, 139, 150, 162]
UP = [0, 0, 0, 1, 1, 2, 2, 3, 4, 5]          # semitones
DECKS = 88
SWING = 0.16                                  # how late the off sixteenths come, as a share of an eighth
RNG = np.random.default_rng(3)

# C minor, a bar each. The tuba is the tune he walks about to; the plucks answer it.
TUBA = ("c2 .7 r .05 c2 .5 r .25 g2 .5 bb2 .5 c3 .4 r .1 g2 .5 r .5 | c2 .7 r .05 c2 .5 r .25 eb2 .5 f2 .5 g2 .4 r .1 bb1 .5 r .5 |"
        "ab1 .7 r .05 ab1 .5 r .25 eb2 .5 ab2 .5 c3 .4 r .1 ab2 .5 r .5 | g1 .7 r .05 g1 .5 r .25 d2 .5 f2 .5 g2 .4 r .1 b1 .5 d2 .5")
PLUCKS = ("r .5 g4 .25 r .25 c5 .25 r .25 eb5 .25 d5 .25 c5 .25 r .25 g4 .25 r .25 bb4 .25 r .25 c5 .25 r .25 |"
          "r .5 g4 .25 r .25 c5 .25 r .25 eb5 .25 f5 .25 g5 .25 r .25 eb5 .25 r .25 c5 .25 r .25 bb4 .25 r .25 |"
          "r .5 ab4 .25 r .25 c5 .25 r .25 eb5 .25 d5 .25 c5 .25 r .25 ab4 .25 r .25 c5 .25 r .25 eb5 .25 r .25 |"
          "r .5 g4 .25 r .25 b4 .25 r .25 d5 .25 f5 .25 d5 .25 r .25 b4 .25 r .25 g4 .25 r .25 b4 .25 d5 .25")
BELLS = ("c6 1 r .5 g5 .5 eb6 1 d6 1 | c6 1 r .5 bb5 .5 g5 2 | ab5 1 r .5 c6 .5 eb6 1 c6 1 | b5 1 r .5 d6 .5 g6 1 f6 .5 d6 .5")
CHORDS = ["c4 eb4 g4 bb4", "c4 eb4 g4 bb4", "ab3 c4 eb4 g4", "g3 b3 d4 f4"]
STABS = [(1.5, .3), (3.5, .3)]
KICKS = [[0, .75, 2.5], [0, 1.75, 2.5], [0, .75, 2.5], [0, 1.75, 2.25, 2.75]]


def swung(b):
    six = round(b * 4)
    return b + (SWING / 2 if six % 2 and abs(b * 4 - six) < 0.01 else 0)


def stabs(at_beats, length, vel):
    out = []
    for bar, chord in enumerate(CHORDS):
        for at in at_beats:
            out += [(bar * 4 + at, length, n[2], vel) for n in sum((line(k + " 1") for k in chord.split()), [])]
    return out


# --- What the drums are made of -----------------------------------------------------------------------------------------------

def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def band(x, lo, hi):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / RATE)
    f *= 1 / (1 + (lo / np.maximum(hz, 1)) ** 6) * 1 / (1 + (hz / hi) ** 6)
    return np.fft.irfft(f, len(x))


def noise(seconds, lo, hi):
    x = band(RNG.standard_normal(int(seconds * RATE)), lo, hi)
    return x / np.abs(x).max()


def kick():
    s = t(.34)
    return np.sin(2 * np.pi * (48 * s + 5.2 * (1 - np.exp(-s * 34)))) * np.exp(-s * 9) + .35 * noise(.34, 1500, 6000) * np.exp(-s * 260)


def snare():
    s = t(.24)
    return .55 * np.sin(2 * np.pi * (185 * s + 1.2 * (1 - np.exp(-s * 50)))) * np.exp(-s * 24) + .8 * noise(.24, 900, 9000) * np.exp(-s * 19)


def clap():
    s = t(.26)
    env = sum(np.where(s >= d, np.exp(-(s - d) * k), 0) for d, k in [(0, 130), (.011, 130), (.022, 130), (.03, 20)])
    return .7 * noise(.26, 900, 3800) * np.minimum(env, 1)


def hat(open_=False):
    s = t(.28 if open_ else .06)
    return .5 * noise(len(s) / RATE + 1e-6, 7000, 15000)[:len(s)] * np.exp(-s * (13 if open_ else 75))


def crash():
    s = t(1.6)
    return .6 * noise(1.6, 3000, 14000)[:len(s)] * np.exp(-s * 2.8)


def scratch(seconds, up=True):
    """A record pushed under the needle: a buzz whose pitch goes with the hand."""
    s = t(seconds)
    k = s / seconds
    hand = np.sin(np.pi * k) ** .7
    phase = np.cumsum(180 + 900 * (hand if up else hand * (1 - .5 * k))) / RATE
    x = np.sign(np.sin(2 * np.pi * phase)) * .35 + noise(seconds, 600, 5000)[:len(s)] * .65
    return band(x, 500, 5200) * hand


KICK, SNARE, CLAP, HAT, OPEN, CRASH = kick(), snare(), clap(), hat(), hat(True), crash()


class Take:
    """A loop: what rings past its end comes round to its start."""

    def __init__(self, bpm, bars):
        self.beat = 60 / bpm * RATE
        self.n = round(bars * 4 * self.beat)
        self.x = np.zeros((self.n, 2))

    def hit(self, sound, beat, level=1.0, pan=0.0):
        at = (round(swung(beat) * self.beat) + np.arange(len(sound))) % self.n
        np.add.at(self.x, at, np.stack([sound * level * (1 - max(pan, 0)), sound * level * (1 + min(pan, 0))], 1))

    def sub(self, notes, level):
        for beat, length, key, _ in notes:
            s = t(length * self.beat / RATE)
            env = np.minimum(s / .006, 1) * np.minimum((s[-1] - s) / .02, 1) * np.exp(-s * 1.2)
            hz = 440 * 2 ** ((key - 69) / 12)
            self.hit(np.tanh(1.6 * np.sin(2 * np.pi * hz * s)) * env, beat, level)

    def played(self, parts, bpm, level):
        beats = round(self.n / self.beat)
        parts = [(p, v, pan, [(swung(b), l, k, vel) for b, l, k, vel in notes]) for p, v, pan, notes in parts]
        with tempfile.TemporaryDirectory() as tmp:
            midi(parts, bpm, beats, tmp + "/t.mid")
            subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.8", "-r", str(RATE), "-F", tmp + "/t.wav", SF2, tmp + "/t.mid"],
                           check=True, stdout=subprocess.DEVNULL)
            with wave.open(tmp + "/t.wav") as w:
                data = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, 2) / 32768
        self.x += data[self.n:self.n * 2] * level

    def write(self, out, loud):
        x = self.x / np.sqrt(np.mean(self.x ** 2)) * loud
        x = np.tanh(x * 1.1)
        raw = np.round(np.clip(x, -1, 1) * 32000).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "4", out], input=raw, check=True)
        print(out, "%.2f s" % (self.n / RATE), os.path.getsize(out) // 1024, "KB")


def drums(take, bars, busy, first=0):
    """busy 0 to 9: what a verse this far in has going."""
    for bar in range(bars):
        at = bar * 4
        for b in KICKS[(bar + first) % 4] + ([3.25] if busy >= 7 else []):
            take.hit(KICK, at + b, 1.0)
        for b in (1, 3):
            take.hit(SNARE, at + b, .75)
            if busy >= 4:
                take.hit(CLAP, at + b, .6)
        step = .25 if busy >= 6 else .5
        for i in range(int(4 / step)):
            b = i * step
            if busy >= 1:
                take.hit(HAT, at + b, .5 if b % 1 == .5 else (.3 if b % .5 else .38), .25)
        if busy >= 3:
            take.hit(OPEN, at + 1.5, .32, .25)
            take.hit(OPEN, at + 3.5, .32, .25)
        if bar % 4 == 3:   # round the corner into the next
            for i, b in enumerate([3.25, 3.5, 3.75] if busy < 5 else [2.5, 2.75, 3, 3.25, 3.5, 3.625, 3.75, 3.875]):
                take.hit(SNARE, at + b, .28 + .05 * i)


def scratches(take, at, level=.35):
    for b, long_, up in [(0, .22, True), (.5, .12, False), (.75, .12, True), (1, .26, False)]:
        take.hit(scratch(long_ * take.beat / RATE * 1.8, up), at + b, level, -.35)


def verse(i, folder):
    bpm, up = BPMS[i], UP[i]
    take = Take(bpm, 4)
    drums(take, 4, i)
    if i > 0:
        take.hit(CRASH, 0, .3)
    tuba = shift(line(TUBA, 96), 0, up)
    take.sub(shift(tuba, 0, 0), .5)
    parts = [(58, 112, 64, tuba)]
    if i >= 1:
        parts.append((45, 100, 40, shift(line(PLUCKS, 84), 0, up)))
    if i >= 2:
        parts.append((7, 74, 88, shift(stabs([1.5, 3.5], .22, 74), 0, up)))
    if i >= 4:
        parts.append((9, 78, 96, shift(line(BELLS, 70), 0, up)))
    if i >= 5:
        parts.append((48, 80, 50, shift(stabs([0], 3.6, 58), 0, up + 12)))
    if i >= 7:
        parts.append((61, 92, 76, shift(stabs([0, .75, 2.5], .3, 96), 0, up)))
    if i >= 8:
        parts.append((13, 86, 30, shift(line(PLUCKS, 84), 0, up + 12)))
    take.played(parts, bpm, 2.2)
    if i in (2, 3, 5, 7, 9):
        scratches(take, 14)
    take.write(f"{folder}/rap_{i}.ogg", .2 + .004 * i)


def decks(folder):
    def twice(text, vel, up=0):
        one = line(text, vel, up)
        return one + shift(one, 16)

    for name in ("drums", "bass", "plucks", "bells"):
        take = Take(DECKS, 8)
        if name == "drums":
            drums(take, 8, 4)
            scratches(take, 30, .3)
        elif name == "bass":
            take.sub(twice(TUBA, 96), .5)
            take.played([(58, 112, 64, twice(TUBA, 96))], DECKS, 2.2)
        elif name == "plucks":
            take.played([(45, 104, 44, twice(PLUCKS, 86)), (7, 76, 84, stabs([1.5, 3.5], .22, 74) + shift(stabs([1.5, 3.5], .22, 74), 16))], DECKS, 2.2)
        else:
            take.played([(9, 96, 84, twice(BELLS, 78)), (61, 70, 40, shift(stabs([0, .75, 2.5], .3, 78), 16))], DECKS, 2.2)
        take.write(f"{folder}/rap_{name}.ogg", {"drums": .13, "bass": .12, "plucks": .07, "bells": .06}[name])


def word(folder):
    take = Take(120, 1)
    take.played([(59, 118, 64, [(0, .3, 67, 112)])], 120, 1)
    take.x = take.x[:int(.34 * RATE)] * np.minimum((.34 * RATE - np.arange(int(.34 * RATE))) / (.06 * RATE), 1)[:, None]
    take.write(f"{folder}/rap_word.ogg", .16)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/music/rap"
    os.makedirs(out, exist_ok=True)
    decks(out)
    word(out)
    for n in range(len(BPMS)):
        verse(n, out)
