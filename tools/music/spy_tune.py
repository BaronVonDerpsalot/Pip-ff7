"""Writes and renders our own spy tune for the Cypress Banks sneak (assets/music/spy/): five stems of one 16-bar loop, and three
stingers. Every note is made up here; the sound is the FluidR3 General MIDI soundfont (MIT licence), so it may all be shipped.

    sudo apt install fluidsynth fluid-soundfont-gm ffmpeg
    python3 tools/music/spy_tune.py assets/music/spy

D minor, swung, 112 to the minute. The bass tiptoes down and trips over the flat second; the tune is four notes that keep nearly
arriving. Stems: bass, brushes (kit), vibes, guitar, brass. SneakMusic decides who plays.
"""
import os
import subprocess
import sys
import tempfile

from nursery_tunes import RATE, SF2, line, midi, shift

BPM, BEATS = 112, 64
SWING = 2 / 3


def swung(notes):
    """Anything on the half beat waits for the last third of it."""
    return [(b + (SWING - 0.5) if abs(b % 1 - 0.5) < 0.01 else b, l, k, v) for b, l, k, v in notes]


def bass():
    a = line("d2 1 r .5 d2 .5 f2 1 eb2 1 | d2 1 r .5 a1 .5 c2 1 cs2 1 |"
             "d2 1 r .5 d2 .5 ab2 1 g2 1 | f2 1 r .5 eb2 .5 d2 1 cs2 1", 96)
    b = line("g2 1 r .5 g2 .5 bb2 1 ab2 1 | g2 1 r .5 d2 .5 f2 1 fs2 1 |"
             "d2 1 r .5 d2 .5 ab2 1 g2 1 | f2 1 eb2 1 a1 1 cs2 1", 96)
    return shift(a, 0) + shift(a, 16) + shift(b, 32) + shift(a, 48)


def vibes():
    """Two-note sighs off the beat, high and dry."""
    out = []
    for bar, (x, y) in enumerate([("f5", "a5"), ("e5", "g5"), ("f5", "b5"), ("eb5", "a5")] * 2
                                 + [("bb4", "f5"), ("bb4", "e5"), ("f5", "b5"), ("eb5", "g5")] + [("f5", "a5"), ("e5", "g5"), ("f5", "b5"), ("eb5", "a5")]):
        for at, vel in ((1.5, 62), (3.5, 48)):
            out += shift(line(f"{x} 1", vel), bar * 4 + at) + shift(line(f"{y} 1", vel), bar * 4 + at)
    return out


def guitar():
    """The tune, low and twangy."""
    a = line("r 1 a3 .5 d4 .5 f4 1 e4 1 | r .5 eb4 .5 e4 2 r 1 | r 1 a3 .5 d4 .5 ab4 1 g4 .5 f4 .5 | e4 .5 eb4 .5 d4 2 r 1", 92)
    b = line("r 1 d4 .5 g4 .5 bb4 1 a4 1 | r .5 ab4 .5 a4 2 r 1 | f4 .5 e4 .5 eb4 .5 d4 .5 b3 1 bb3 1 | a3 3 cs4 1", 92)
    return shift(a, 0) + shift(a, 16) + shift(b, 32) + shift(a, 48)


def brass():
    """Muted stabs where nobody wants them."""
    out = []
    for bar in range(16):
        chord = "g3 bb3 f4" if 8 <= bar < 10 else "f3 b3 e4" if bar % 4 == 2 else "f3 a3 e4"
        hits = ((0.5, 0.4, 104), (2.5, 0.4, 92)) if bar % 2 == 0 else ((1.5, 0.4, 96), (3, 0.9, 110))
        for at, length, vel in hits:
            for key in chord.split():
                out += shift(line(f"{key} {length}", vel), bar * 4 + at)
    return out


KICK, STICK, BRUSH, HAT, RIDE, CLICK = 36, 37, 38, 44, 51, 76


def brushes():
    out = []
    for bar in range(16):
        b = bar * 4
        out += [(b + k, .2, HAT, 70) for k in (1, 3)] + [(b + k, .2, RIDE, 58) for k in (0, 1, 2, 3)] + [(b + k, .2, RIDE, 44) for k in (1.5, 3.5)]
        out += [(b + 2.5, .2, STICK, 52)] + ([(b + 3.5, .2, CLICK, 60)] if bar % 4 == 3 else [])
    return out


def drums():
    """What the chase adds: a kick that hurries and a snare."""
    out = []
    for bar in range(16):
        b = bar * 4
        out += [(b + k, .2, KICK, 104) for k in (0, 1.5, 2)] + [(b + k, .2, BRUSH, 92) for k in (1, 3)] + [(b + 3.5, .2, BRUSH, 60)]
    return out


def to_drums(path):
    """midi() never uses channel 10, where the drums are: put the first part there."""
    data = open(path, "rb").read()
    head, rest = data[:14], data[14:]
    chunks = []
    while rest:
        n = int.from_bytes(rest[4:8], "big")
        chunks.append(rest[8:8 + n])
        rest = rest[8 + n:]
    with open(path, "wb") as f:
        f.write(head)
        for i, c in enumerate(chunks):
            if i > 0:
                c = recast(c, 9)
            f.write(b"MTrk" + len(c).to_bytes(4, "big") + c)


def recast(track, channel):
    out, at = bytearray(), 0
    while at < len(track):
        while track[at] & 0x80:
            out.append(track[at])
            at += 1
        out.append(track[at])
        at += 1
        status = track[at]
        if status == 0xFF:
            n = 3 + track[at + 2]
            out += track[at:at + n]
        else:
            n = 2 if status & 0xF0 == 0xC0 else 3
            out.append(status & 0xF0 | channel)
            out += track[at + 1:at + n]
        at += n
    return bytes(out)


def render(parts, beats, out, level, drum=False, once=False):
    """The second time through, so that what rings on rings over the loop; a stinger is played once, with its tail.
    `level` is how loud it comes out on average, in dB: the instruments differ by 25."""
    with tempfile.TemporaryDirectory() as tmp:
        mid, wav = tmp + "/t.mid", tmp + "/t.wav"
        midi(parts, BPM, beats, mid)
        if drum:
            to_drums(mid)
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", "0.8", "-r", str(RATE), "-F", wav, SF2, mid], check=True, stdout=subprocess.DEVNULL)
        long = round(beats * 60.0 / BPM * RATE)
        cut = f"atrim=start_sample=0:end_sample={long},afade=t=out:st={long / RATE - 0.5}:d=0.5" if once else f"atrim=start_sample={long}:end_sample={long * 2},asetpts=N/SR/TB"
        heard = subprocess.run(["ffmpeg", "-i", wav, "-af", cut + ",volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
        mean, peak = (float(heard.split(w + "_volume: ")[1].split(" ")[0]) for w in ("mean", "max"))
        cut += f",volume={min(level - mean, -1.5 - peak)}dB"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-af", cut, "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    print(out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else "assets/music/spy"
    os.makedirs(folder, exist_ok=True)
    low = swung(bass())
    render([(32, 120, 60, low), (45, 84, 68, shift(low, 0, 12, -24))], BEATS, f"{folder}/spy_bass.ogg", -21)
    render([(0, 110, 64, swung(brushes()))], BEATS, f"{folder}/spy_brushes.ogg", -31, drum=True)
    render([(11, 96, 84, swung(vibes()))], BEATS, f"{folder}/spy_vibes.ogg", -29)
    tune = swung(guitar())
    render([(27, 112, 44, tune), (26, 70, 52, shift(tune, 0, -12, -10))], BEATS, f"{folder}/spy_guitar.ogg", -25)
    render([(59, 112, 80, swung(brass())), (57, 70, 48, swung(shift(brass(), 0, -12, -16)))], BEATS, f"{folder}/spy_brass.ogg", -26)
    render([(0, 118, 64, swung(drums()))], BEATS, f"{folder}/spy_drums.ogg", -26, drum=True)
    up = line("d4 .25 f4 .25 b4 1.5", 112)
    render([(59, 120, 64, up + shift(up, 0, -12)), (61, 90, 64, shift(up, 0, 6))], 6, f"{folder}/stinger_danger.ogg", -22, once=True)
    down = line("a4 .33 ab4 .33 g4 .34 cs4 2", 112)
    render([(59, 120, 64, down), (58, 110, 64, shift(down, 0, -24))], 7, f"{folder}/stinger_caught.ogg", -20, once=True)
    ghost = line("d5 .33 f5 .33 a5 .34 e6 2.5", 76)
    render([(11, 110, 64, ghost), (45, 80, 64, shift(ghost, 0, -24))], 7, f"{folder}/stinger_ghost.ogg", -24, once=True)
