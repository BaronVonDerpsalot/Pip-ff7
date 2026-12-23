"""Renders what the market clock plays (scripts/clock_strikes.gd): one bong, and the jig the whole square dances to, 12 bars of
four at 138 with a last chord. Our own notes, played by the FluidR3 General MIDI soundfont (MIT licence), so both may be shipped.
Same set-up as nursery_tunes.py.

    python3 tools/music/clock_jig.py assets/audio/town
"""
import os
import sys

from nursery_tunes import line, render, shift

BPM = 138
# One chord a half bar: low note, then the notes of the "pah".
CHORDS = {"G": ("g2", "b3 d4 g4"), "D": ("d2", "a3 c4 fs4"), "C": ("c3", "c4 e4 g4"), "E": ("e2", "b3 e4 g4"), "A": ("a2", "a3 cs4 g4")}
BARS = "GG CG GG DD" + " GG CG AD GG" + " CC GG AA DD"
TUNE = ("d5 .5 g5 .5 g5 .5 a5 .5 b5 .5 g5 .5 d5 1 | e5 .5 c6 .5 b5 .5 a5 .5 g5 1 d5 1 | d5 .5 g5 .5 b5 .5 g5 .5 d5 .5 g5 .5 b5 1 | a5 .5 fs5 .5 d5 .5 fs5 .5 a5 1 r 1 |"
        "d5 .5 g5 .5 g5 .5 a5 .5 b5 .5 g5 .5 d5 1 | e5 .5 c6 .5 b5 .5 a5 .5 g5 1 b5 1 | a5 .5 cs6 .5 e6 .5 cs6 .5 d6 .5 c6 .5 a5 .5 fs5 .5 | g5 1 b5 1 g5 1 r 1 |"
        "e6 1 c6 .5 e6 .5 g6 1 e6 1 | d6 1 b5 .5 d6 .5 g6 1 d6 1 | cs6 .5 e6 .5 cs6 .5 a5 .5 e6 .5 cs6 .5 a5 .5 g5 .5 | fs5 .5 a5 .5 d6 .5 c6 .5 b5 .5 a5 .5 g5 .5 fs5 .5 |"
        "g5 .5 d5 .5 g5 1")


def jig(folder):
    tune = line(TUNE, 88)
    tuba, pah, claps = [], [], []
    for i, c in enumerate(BARS.replace(" ", "")):
        low, rest = CHORDS[c]
        at = i * 2
        tuba += shift(line(low + " .7", 100), at, 0 if i % 2 == 0 else -5 if c in "GCA" else 7)
        for key in rest.split():
            pah += shift(line(key + " .35", 66), at + 1) + (shift(line(key + " .3", 50), at + 0.5) if i >= 16 else [])
        claps += shift(line("e5 .2", 96), at + 1)
    for part, keys in ((tuba, "g2"), (pah, "g3 b3 d4 g4")):   # the last chord, on the beat after the run up to it
        for key in keys.split():
            part += shift(line(key + " .4", 108), 48) + shift(line(key + " .6", 118), 49)
    high = [(b, l, k + 12, v - 26) for b, l, k, v in tune if b >= 16]
    # tuba, accordion for the "pah" and the tune, a clarinet with it, xylophone from the second time round, woodblock claps
    render([(58, 118, 60, tuba), (21, 84, 40, pah), (21, 96, 78, tune), (71, 88, 64, tune), (13, 96, 88, high), (115, 90, 50, claps)],
           BPM, 58, f"{folder}/clock_jig.ogg", 0.9)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/town"
    os.makedirs(out, exist_ok=True)
    jig(out)
    render([(14, 120, 64, line("g3 6", 110)), (14, 70, 64, line("d4 6", 70))], 60, 6, f"{out}/clock_bong.ogg", 1.2, True)
