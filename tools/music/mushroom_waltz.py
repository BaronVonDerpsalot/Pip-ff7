"""Renders Mushroom Snake's own music (LPR-26): a giddy fairground waltz written for it, 32 bars at 138. Our own notes, played by
the FluidR3 General MIDI soundfont (MIT licence), so the file may be shipped. Same set-up as nursery_tunes.py.

    python3 tools/music/mushroom_waltz.py assets/music/mushroom
"""
import os
import sys

from nursery_tunes import line, render, shift

# One bar each. The tune never quite goes where the last bar said it would: F and the G above it, then a slide off into flats.
CHORDS = {
    "F": ("f2", "a3 c4 f4"), "G": ("g2", "b3 d4 f4"), "B": ("bb2", "bb3 d4 f4"), "C": ("c3", "bb3 c4 e4"),
    "D": ("db3", "ab3 db4 f4"), "E": ("eb3", "g3 bb3 db4"), "A": ("ab2", "ab3 c4 eb4"), "V": ("c3", "ab3 c4 e4"),
}
BARS = "FFGGBBCC" + "FFGGBVFF" + "DDEEAADD" + "FFGGBCFF"
TUNE = ("c5 1 a4 1 b4 1 | c5 2 a4 1 | d5 1 b4 1 cs5 1 | d5 2 g5 1 | f5 1 d5 1 e5 1 | f5 2 d5 1 | e5 .5 f5 .5 e5 .5 d5 .5 c5 .5 bb4 .5 | c5 3 |"
        "c5 1 a4 1 b4 1 | c5 2 a4 1 | d5 1 b4 1 cs5 1 | d5 2 g5 1 | bb5 1 a5 1 f5 1 | e5 1 ab5 1 e5 1 | f5 2 c5 1 | f5 1 r 2 |"
        "ab5 1.5 g5 .5 ab5 1 | f5 2 db5 1 | g5 1.5 fs5 .5 g5 1 | eb5 2 bb4 1 | c5 1 eb5 1 ab5 1 | c6 2 ab5 1 | bb5 .5 ab5 .5 f5 .5 db5 .5 bb4 .5 ab4 .5 | db5 3 |"
        "c5 1 a4 1 b4 1 | c5 2 a4 1 | d5 1 b4 1 cs5 1 | d5 2 g5 1 | f5 .5 g5 .5 f5 .5 d5 .5 bb4 .5 d5 .5 | c5 .5 d5 .5 e5 .5 g5 .5 bb5 .5 e5 .5 | f5 1 c5 1 a4 1 | f4 1 r 2")


def waltz(folder):
    bpm, beats = 138, 96
    tune = line(TUNE, 80)
    tuba, chords, bubbles = [], [], []
    for i, c in enumerate(BARS):
        low, rest = CHORDS[c]
        tuba += shift(line(low + " .8", 84), i * 3, 0 if i % 2 == 0 else -5)
        for n, key in enumerate(rest.split()):
            chords += shift(line(key + " .4", 56), i * 3 + 1) + shift(line(key + " .4", 48), i * 3 + 2)
            bubbles += shift(line(key + " .5", 54), i * 3 + (n * 0.5 + (1.5 if i % 2 else 0.0)), 12)
    answer = [(b, l, k + 12, v - 20) for b, l, k, v in tune if 48 <= b < 72]
    wobble = [(b, l, k, v - 14) for b, l, k, v in tune if not 48 <= b < 72]
    # tuba, plucked strings, marimba bubbles, ocarina and a detuned fairground lead for the tune, music box in the flat bit
    render([(58, 104, 60, tuba), (45, 96, 44, chords), (12, 84, 88, bubbles), (79, 100, 60, tune), (82, 52, 72, wobble), (10, 92, 70, answer)],
           bpm, beats, f"{folder}/mushroom_waltz.ogg", 1.1)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/music/mushroom"
    os.makedirs(out, exist_ok=True)
    waltz(out)
