"""Renders the two public-domain tunes the minigames play (assets/music/nursery/): "Frere Jacques" as a round in three
stems for The Frog Choir, and Brahms's Lullaby for Lullaby Tiptoe. The notes are typed in below, the sound is the
FluidR3 General MIDI soundfont (MIT licence), so both files may be shipped.

    sudo apt install fluidsynth fluid-soundfont-gm ffmpeg
    python3 tools/music/nursery_tunes.py assets/music/nursery

Each tune is played twice and the second pass is kept, so the last notes ring on over the loop.
"""
import os
import struct
import subprocess
import sys
import tempfile

SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
RATE = 44100
TICKS = 480


def midi(parts, bpm, beats, path):
    """parts: [(program, volume, pan, [(beat, length, key, velocity)])], one channel each, over two passes."""
    tracks = [b"\x00\xff\x51\x03" + struct.pack(">I", round(60_000_000 / bpm))[1:] + b"\x00\xff\x2f\x00"]
    for i, (program, volume, pan, notes) in enumerate(parts):
        ch = i if i < 9 else i + 1
        events = [(0, 0, bytes([0xC0 | ch, program])), (0, 0, bytes([0xB0 | ch, 7, volume])),
                  (0, 0, bytes([0xB0 | ch, 10, pan])), (0, 0, bytes([0xB0 | ch, 91, 70]))]
        for go in range(3):
            for beat, length, key, vel in notes:
                on = round((beat + go * beats) * TICKS)
                events.append((on, 2, bytes([0x90 | ch, key, vel])))
                events.append((on + max(round(length * TICKS) - 12, 24), 1, bytes([0x80 | ch, key, 0])))
        events.sort(key=lambda e: e[:2])
        data, last = b"", 0
        for t, _, msg in events:
            gap, last = t - last, t
            enc = bytes([gap & 0x7F])
            while gap := gap >> 7:
                enc = bytes([gap & 0x7F | 0x80]) + enc
            data += enc + msg
        tracks.append(data + b"\x00\xff\x2f\x00")
    with open(path, "wb") as f:
        f.write(b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), TICKS))
        for t in tracks:
            f.write(b"MTrk" + struct.pack(">I", len(t)) + t)


def render(parts, bpm, beats, out, gain, mono=False):
    seconds = beats * 60.0 / bpm
    with tempfile.TemporaryDirectory() as tmp:
        midi(parts, bpm, beats, tmp + "/t.mid")
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", str(gain), "-r", str(RATE), "-F", tmp + "/t.wav", SF2, tmp + "/t.mid"],
                       check=True, stdout=subprocess.DEVNULL)
        a, b = round(seconds * RATE), round(seconds * 2 * RATE)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp + "/t.wav", "-af", f"atrim=start_sample={a}:end_sample={b},asetpts=N/SR/TB",
                        "-ac", "1" if mono else "2", "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    print(out, "%.2f s" % seconds, os.path.getsize(out) // 1024, "KB")


NAMES = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}


def line(text, vel=80, up=0):
    """"f4 1 g4 1 r 2": note (s for sharp, b for flat after the letter), length in beats. Returns notes from beat 0."""
    out, at, words = [], 0.0, text.replace("|", " ").split()
    for name, length in zip(words[::2], words[1::2]):
        length = float(length)
        if name != "r":
            key = NAMES[name[0]] + (1 if "s" in name[1:] else -1 if "b" in name[1:] else 0) + 12 * (int(name[-1]) + 1) + up
            out.append((at, length, key, vel + (8 if at % 4 == 0 else 0)))
        at += length
    return out


def shift(notes, beats, up=0, vel=0, cut=None):
    return [(b + beats, l, k + up, v + vel) for b, l, k, v in notes if cut is None or b < cut]


def jacques(folder):
    """32 bars of 4 at 100: the round, then sung together with bells and thirds, and again."""
    bpm, beats = 100, 128
    tune = line("f4 1 g4 1 a4 1 f4 1 | f4 1 g4 1 a4 1 f4 1 | a4 1 bb4 1 c5 2 | a4 1 bb4 1 c5 2 |"
                "c5 .5 d5 .5 c5 .5 bb4 .5 a4 1 f4 1 | c5 .5 d5 .5 c5 .5 bb4 .5 a4 1 f4 1 | f4 1 c4 1 f4 2 | f4 1 c4 1 f4 2")
    third = line("c4 1 e4 1 f4 1 c4 1 | c4 1 e4 1 f4 1 c4 1 | f4 1 g4 1 a4 2 | f4 1 g4 1 a4 2 |"
                 "a4 .5 bb4 .5 a4 .5 g4 .5 f4 1 c4 1 | a4 .5 bb4 .5 a4 .5 g4 .5 f4 1 c4 1 | a3 1 g3 1 a3 2 | a3 1 g3 1 a3 2")
    bell = line("f3 1 c3 1 f3 2 " * 8)

    def turned(notes, by):  # the round goes on for ever: each voice is the same tune, two bars behind the last
        return sorted([((b + by) % 32, l, k, v) for b, l, k, v in notes])

    voices = {
        "low": (53, 32, [(turned(tune, 0), -12), (bell, 0), (turned(tune, 0), -12), (bell, 0)]),
        "mid": (52, 43, [(turned(tune, 8), 0), (third, 0), (turned(tune, 8), 0), (third, 0)]),
        "high": (52, 73, [(turned(tune, 16), 12), (tune, 12), (turned(tune, 16), 12), (tune, 12)]),
    }
    for name, (program, double, parts) in voices.items():
        sung = []
        for i, (notes, up) in enumerate(parts):
            sung += shift(notes, i * 32, up)
        plucked = [(b, min(l, 1.0), k, v - 26) for b, l, k, v in sung]
        render([(program, 118, 64, sung), (double, 78, 64, plucked)], bpm, beats, f"{folder}/jacques_{name}.ogg", 0.9, True)


def lullaby(folder):
    """36 bars of 3 at 76, in E flat: four bars of harp, the tune on a music box, then on strings and flute over it."""
    bpm, beats = 76, 108
    tune = line("g4 .5 g4 .5 | bb4 1.5 g4 .5 g4 1 | bb4 2 g4 .5 bb4 .5 | eb5 1 d5 1.5 c5 .5 | c5 1 bb4 1 f4 .5 g4 .5 |"
                "ab4 1 f4 1 f4 .5 g4 .5 | ab4 2 f4 .5 ab4 .5 | d5 .5 c5 .5 bb4 1 d5 1 | eb5 2 eb4 .5 eb4 .5 |"
                "eb5 2 c5 .5 ab4 .5 | bb4 2 g4 .5 eb4 .5 | ab4 1 bb4 1 c5 1 | bb4 2 eb4 .5 eb4 .5 |"
                "eb5 2 c5 .5 ab4 .5 | bb4 2 g4 .5 eb4 .5 | ab4 1 g4 1 f4 1 | eb4 2", 74)
    chords = {"E": ("eb2", "g3 bb3 eb4"), "A": ("ab2", "ab3 c4 eb4"), "B": ("bb2", "ab3 bb3 d4")}
    bars = "EEEE" + "EEEEBBBEAEBEAEBE" * 2
    harp, pad = [], []
    for i, c in enumerate(bars):
        low, rest = chords[c]
        harp += shift(line(low + " 3", 66), i * 3)
        for n, key in enumerate(rest.split()):
            harp += shift(line(key + " 2", 46), i * 3 + 1 + n * 0.04)
            harp += shift(line(key + " 1", 40), i * 3 + 2 + n * 0.04)
            if i >= 20:
                pad += shift(line(key + " 3", 44), i * 3)
    box = shift(tune, 11, 12) + shift(tune, 59, 12, -26)
    strings = shift(tune, 59)
    render([(10, 112, 64, box), (46, 100, 50, harp), (48, 88, 78, pad), (73, 84, 58, strings), (49, 80, 70, strings)],
           bpm, beats, f"{folder}/brahms_lullaby.ogg", 1.5)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/music/nursery"
    os.makedirs(out, exist_ok=True)
    jacques(out)
    lullaby(out)
