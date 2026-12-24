#!/usr/bin/env python3
"""Turns the piano MIDI of Pip's song into a grand piano and a village band (docs/recipes/night-piano.md, "The band").

    sudo apt install ffmpeg && pip install numpy scipy soundfile mido
    mkdir samples && cd samples      # everything it plays is a recording of somebody playing it, from npm and Freesound
    get() { mkdir -p $2; npm pack $1 && tar xzf $(ls -t *.tgz | head -1) -C $2; }
    for v in 3 5 7 9 11 13 15; do get @audio-samples/piano-velocity$v v$v; done
    get @minicut/music-samples-1 brass; get @minicut/music-samples-2 strings; get tiny-orchestra tiny
    # and the crowd: Freesound 763910 as crowd/ahh.mp3, 763914 as crowd/uh.mp3, 763890 as crowd/mmm.mp3
    python tools/music/band_from_midi.py tune.mid local_music/choir --samples <that folder> [--only solo|band|score]

Writes night_love.ogg (the whole song, piano alone), the band's parts (band_tune, band_under, band_bass, band_cello, band_drum,
band_viola, band_flute, band_choir, band_organ), all the same length and mixed to play together, band_plonks.ogg (wrong keys) and
band_song.json: what the player is asked to play and when. `--only score` makes just those last two. The MIDI and all of these are
private and never committed (docs/recipes/music.md).
Nothing here holds the tune: every part is worked out from the MIDI, bar by bar. Who plays when is PLAN.
Everything but the drum is long and bowed, blown or sung, on the beat and joined up: no plucking, nothing between the beats. The user
turned down the first go, a General MIDI band with chords off the beat, as "super cheesy" and "quite reggae", for "a super powerful,
beautiful, meaningful track", and asked for the drums to be a "strong beat keeper, but not much more".
The piano is the Salamander Grand Piano V3 by Alexander Holm (CC BY 3.0). The strings, woodwind, horns, bells and drum are the VSCO 2 Community
Edition by Versilian Studios, and the crowd was recorded by Shane Vincent (both CC0).
"""
import argparse, glob, json, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor
import mido
import numpy as np
import scipy.signal as sig
import soundfile as sf

RATE = 44100
BAR = 2.4            # seconds: 100 beats a minute, four to the bar
BEAT = 0.6
RING = 3.5           # seconds after the last note
NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
LAYERS = {3: 34, 5: 46, 7: 58, 9: 70, 11: 84, 13: 98, 15: 114}   # the piano's recordings, and how hard each was struck

# From which bar, and how hard (0 to 1) each part plays. A bar not listed keeps the one before it. 0 is silence.
PLAN = {
    "bass":  {0: 0, 8: .45, 24: .55, 44: .7, 48: .85, 64: .5, 72: .6, 80: .8, 88: 1, 96: 0, 104: .5, 108: 1, 116: .7, 120: .9, 124: .35, 126: 0},
    "cello": {0: 0, 16: .55, 24: .65, 44: .8, 48: .9, 64: .55, 72: .65, 80: .85, 88: 1, 96: 0, 102: .5, 108: 1, 116: .75, 120: .9, 124: .4, 128: 0},
    "drum":  {0: 0, 24: .45, 44: .6, 48: .8, 64: .45, 72: .6, 80: .8, 88: 1, 96: 0, 108: 1, 116: .65, 120: .85, 124: 0},
    "viola": {0: 0, 32: .5, 44: .7, 48: .85, 64: .5, 72: .6, 80: .85, 88: 1, 96: 0, 104: .55, 108: 1, 116: .7, 120: .85, 124: .3, 126: 0},
    "flute": {0: 0, 40: .7, 48: .75, 64: .45, 72: .55, 80: .8, 88: 1, 96: 0, 108: 1, 116: .65, 120: .8, 124: 0},
    "choir": {0: 0, 48: .8, 56: .95, 64: .3, 72: .45, 80: .8, 88: 1, 96: 0, 100: .25, 104: .4, 108: 1, 116: .7, 120: .9, 124: .3, 128: 0},
    "organ": {0: 0, 80: .5, 84: .7, 88: 1, 96: 0, 108: .9, 116: .45, 120: .8, 124: 0},
}
# How loud each part is beside the piano, in dB, where it sits (-1 left, 1 right), and how much of the hall is on it.
MIX = {"bass": (-7.0, 0.15, .2), "cello": (-6.0, 0.2, .24), "drum": (-6.0, 0.0, .25), "viola": (-11.0, -0.15, .24), "flute": (-5.5, -0.25, .28),
       "choir": (-7.4, 0.0, .3), "organ": (-8.5, 0.1, .3)}
# The crowd, beside the violins and bells it is with: behind them, never in front.
CROWD = .22
# The piano is the star ("everything supports the piano, never overshadows it"): the whole band together is kept this many dB under it.
UNDER = 2.5
BACK_IN_THE_DARK = (100, 108)   # bars


def level(part, bar):
    plan = PLAN[part]
    return plan[max(b for b in plan if b <= bar)]


def read(path):
    """Every note: (start, end, pitch, velocity, hand), in seconds, the ends held by the pedal; and the length."""
    mid = mido.MidiFile(path)
    tempo = [m.tempo for t in mid.tracks for m in t if m.type == "set_tempo"]
    tick = tempo[0] / 1e6 / mid.ticks_per_beat
    assert len(tempo) == 1 and abs(tempo[0] / 1e6 - BEAT) < 1e-6, "made for a steady 100 beats a minute"
    notes, pedal = [], []
    for hand, track in enumerate(t for t in mid.tracks if any(m.type == "note_on" for m in t)):
        at, on = 0, {}
        for m in track:
            at += m.time
            if m.type == "control_change" and m.control == 64:
                pedal.append((at * tick, m.value >= 64))
            elif m.type == "note_on" and m.velocity:
                on.setdefault(m.note, []).append((at * tick, m.velocity))
            elif m.type in ("note_on", "note_off") and on.get(m.note):
                s, v = on[m.note].pop(0)
                notes.append([s, at * tick, m.note, v, hand])
    pedal.sort()
    down = None
    spans = []
    for t, d in pedal:
        if d and down is None:
            down = t
        elif not d and down is not None:
            spans.append((down, t))
            down = None
    for n in notes:
        for a, b in spans:
            if a <= n[1] < b:
                n[1] = b
                break
    notes.sort(key=lambda n: (n[0], n[2]))
    return notes


# --- The piano -------------------------------------------------------------------------------------------------

def phrase(notes):
    """Plays it like someone who means it: the top line sings, what is under it stays under, and each four bars rise and fall."""
    rng = np.random.default_rng(287)
    out = []
    starts = np.array([n[0] for n in notes])
    for s, e, p, v, hand in notes:
        together = [m for m in notes[np.searchsorted(starts, s - 0.02):np.searchsorted(starts, s + 0.02)]]
        top = hand == 0 and p == max(m[2] for m in together)
        low = p == min(m[2] for m in together) and p < 52
        x = (s / BAR) % 4 / 4
        swell = 7.0 * np.sin(np.pi * min(1.0, x * 1.15)) - 3.0
        beat = (s / BEAT) % 4
        weight = 3.0 if beat < 0.05 else (-2.5 if (beat % 1) > 0.05 else 0.0)
        hard = v * 0.92 + swell + weight + (11 if top else (1 if low else -9)) + rng.normal(0, 2.0)
        # a chord is rolled by a hair, from the bottom; the top of it is where the beat is
        rank = sum(m[2] > p for m in together)
        late = -0.004 * min(rank, 3) + rng.normal(0, 0.003)
        out.append((max(0.0, s + late), e, p, float(np.clip(hard, 14, 122)), hand, top))
    return out


class Piano:
    def __init__(self, folder):
        self.folder, self.cache = folder, {}

    def sample(self, layer, pitch):
        key = (layer, pitch)
        if key not in self.cache:
            root = 21 + 3 * round((pitch - 21) / 3)   # one was recorded every three semitones, from the lowest A
            root = min(max(root, 21), 108)
            path = os.path.join(self.folder, "v%d" % layer, "package", "audio", "%s%dv%d.ogg" % (NAMES[root % 12], root // 12 - 1, layer))
            wave, rate = sf.read(path, dtype="float32", always_2d=True)
            loud = np.abs(wave).max(1)
            wave = wave[max(0, int(np.argmax(loud > loud.max() * 0.05)) - 40):][:rate * 14]
            step = 2 ** ((pitch - root) / 12) * rate / RATE
            if abs(step - 1) > 1e-6:
                at = np.arange(0, len(wave) - 1, step)
                wave = np.stack([np.interp(at, np.arange(len(wave)), wave[:, c]) for c in range(wave.shape[1])], 1).astype("float32")
            self.cache[key] = wave / max(np.abs(wave[:RATE // 2]).max(), 1e-6)
        return self.cache[key]

    def play(self, notes, seconds):
        out = np.zeros((int(seconds * RATE) + RATE, 2), "float32")
        keys = sorted(LAYERS)
        for s, e, p, hard, *_ in notes:
            layer = min(keys, key=lambda k: abs(LAYERS[k] - hard))
            wave = self.sample(layer, p)
            n = min(len(wave), int((e - s + 0.35) * RATE), len(out) - int(s * RATE))
            if n <= 0:
                continue
            piece = wave[:n] * (10 ** ((hard - 122) * 0.2 / 20))
            gone = min(int(0.3 * RATE), n)   # the damper coming down
            piece[-gone:] *= (np.linspace(1, 0, gone, dtype="float32") ** 2)[:, None]
            at = int(s * RATE)
            out[at:at + n] += piece
        return out[:int(seconds * RATE)]


def hall(wave, wet, length=1.9):
    """A soft hall, `length` seconds to die away."""
    rng = np.random.default_rng(5)
    n = int(length * RATE)
    tail = rng.normal(0, 1, (n, 2)) * np.exp(-6.2 * np.arange(n) / n)[:, None]
    tail[:int(0.018 * RATE)] = 0
    tail = sig.sosfilt(sig.butter(2, [180, 4200], "bandpass", fs=RATE, output="sos"), tail, axis=0)
    tail /= np.sqrt((tail ** 2).sum(0))
    return wave + wet * np.stack([sig.oaconvolve(wave[:, c], tail[:, c])[:len(wave)] for c in range(2)], 1).astype("float32")


# --- The band --------------------------------------------------------------------------------------------------

def chords(notes, bars):
    """For each half bar: the lowest note's name and the three or four notes heard most."""
    out = []
    for h in range(bars * 2):
        a, b = h * BAR / 2, (h + 1) * BAR / 2
        worth, low = np.zeros(12), None
        for s, e, p, v, hand in notes:
            over = min(e, b) - max(s, a)
            if over > 0.05:
                worth[p % 12] += min(over, 0.6) * (1.6 if s >= a - 0.02 else 0.6) * (1.3 if p < 60 else 1.0)
                if s >= a - 0.02 and s < a + 0.35 * BAR and p < 57 and (low is None or p < low):
                    low = p
        if worth.sum() == 0:
            out.append(out[-1] if out else (4, [4, 7, 11]))
            continue
        root = low % 12 if low is not None else (out[-1][0] if out else int(worth.argmax()))
        worth[root] += 10
        kept = [int(i) for i in np.argsort(-worth) if worth[i] > 0.25][:4]
        out.append((root, kept))
    return out


def tune(notes):
    """The top line, without the running notes under it: (start, pitch), each until the next."""
    out = []
    right = [n for n in notes if n[4] == 0]
    at = sorted({round(n[0], 2) for n in right})
    for t in at:
        bar = t / BAR
        beat = (t / BEAT) % 4
        if 72 <= bar < 96 and beat % 1 > 0.05:   # the running part: only what is on the beat
            continue
        top = max(n[2] for n in right if abs(n[0] - t) < 0.02)
        if out and t - out[-1][0] < 0.1:   # a rolled chord is one note, its last
            out[-1] = (out[-1][0], top)
            continue
        if out and top < out[-1][1] - 9 and beat % 1 > 0.05:   # an inner note filling a gap
            continue
        out.append((t, top))
    return out


def near(pc, to):
    return min((p for p in range(24, 108) if p % 12 == pc), key=lambda p: abs(p - to))


def slow(line, bars):
    """The tune as a singer would take it: what it does on the beats, a note held until it moves. (start, end, pitch)"""
    out = []
    for h in range(bars * 2):
        a = h * BAR / 2
        for beat in (a, a + BEAT):
            on = [p for t, p in line if abs(t - beat) < 0.09]
            if on and not (out and out[-1][1] == on[-1] and beat % (2 * BAR) > 0.1):
                out.append((beat, on[-1]))
    return [(t, min(out[i + 1][0] if i + 1 < len(out) else t + BAR, t + 2 * BAR), p) for i, (t, p) in enumerate(out)]


def fold(p, low, high):
    while p < low:
        p += 12
    while p > high:
        p -= 12
    return p


def arrange(notes, bars):
    """Notes for each part: {name: [(instrument, start, end, pitch, share)]}, all of it held and joined up."""
    harmony, line = chords(notes, bars), slow(tune(notes), bars)
    parts = {k: [] for k in PLAN}
    held = {}   # a voice that doesn't move is one long note

    def hold(part, instrument, voice, s, p, share=1.0):
        key = (part, instrument, voice)
        last = held.get(key)
        if last is not None and last[3] == p and abs(last[2] - s) < 0.01 and s - last[1] < .9 * BAR and level(part, int(s / BAR + .01)) == level(part, int(last[1] / BAR + .01)):
            last[2] = s + BAR / 2
        else:
            held[key] = [instrument, s, s + BAR / 2, p, share]
            parts[part].append(held[key])

    inner = [55, 60, 64]
    sung = [53, 57]
    for h, (root, kept) in enumerate(harmony):
        t = h * BAR / 2
        bar = h // 2
        big = bar in range(48, 64) or bar in range(80, 96) or bar in range(108, 124)
        tones = [root] + [k for k in kept if k != root][:2]
        low = fold(near(root, 36), 28, 41)
        hold("bass", "basses", 0, t, low)
        hold("bass", "celli", 0, t, low + 12 if low < 36 else low, .6)
        for i in range(3):   # each inner voice goes to whichever note of the chord is nearest to it, and no two to the same one
            free = [pc for pc in tones if pc not in [v % 12 for v in inner[:i]]] or tones
            inner[i] = fold(min((near(pc, inner[i]) for pc in free), key=lambda p: abs(p - inner[i])), [50, 55, 60][i], [60, 66, 71][i])
            hold("viola", "celli", i, t, inner[i])
            if big:
                hold("choir", "violins", i, t, inner[i] + 12, .45)
        crowd = "mmm" if bar < 48 or bar in range(64, 72) or bar in range(96, 108) or bar >= 124 else ("ahh" if bar in range(56, 64) or bar in range(88, 96) or bar in range(108, 124) else "uh")
        for i, pc in enumerate([root, tones[1 % len(tones)]]):   # the crowd: the root, and the note over it that is nearest
            sung[i] = fold(near(pc, 53), 48, 59)
            hold("choir", crowd, i, t, sung[i], CROWD * [1.0, .7][i])
        hold("organ", "horns", 0, t, fold(near(root, 48), 43, 54), .9)
        hold("organ", "horns", 1, t, fold(near(tones[1 % len(tones)], 55), 50, 61), .7)
        hold("organ", "trombones", 0, t, fold(near(tones[-1], 55), 48, 59), .6)
        hold("organ", "tubas", 0, t, fold(near(root, 36), 34, 45), .8)
        if h % 2 == 0 or bar >= 72 or bar in range(48, 64):
            parts["drum"].append(["drum", t, t + 3.0, 36, 1.0 if h % 2 == 0 else .55])
        # the heron, before the tune is given to it: one note a bar, under everything
        if bar < 24:
            hold("cello", "celli", 0, t, fold(near(tones[1 % len(tones)], 52), 48, 59))
    for s, e, p in line:
        bar = int(s / BAR + 0.01)
        if bar >= 24:
            parts["cello"].append(["celli", s, e, fold(p, 52, 69), 1.0])
        # the woodwind sing it low, an oboe over a flute, with a bassoon under them on the first beat and the third
        parts["flute"].append(["oboe", s, e, fold(p, 62, 76), .8])
        parts["flute"].append(["flute", s, e, fold(p, 60, 71), 1.0])
        if s / BAR * 2 % 1 < .05:
            root, kept = harmony[min(int(s / BAR * 2 + .01), len(harmony) - 1)]
            parts["flute"].append(["bassoon", s, s + BAR / 2, fold(near(root, 48), 41, 52), .7])
        if BACK_IN_THE_DARK[0] <= bar < BACK_IN_THE_DARK[1]:   # bells only there: over a chorus they take the tune off the piano ("a pain")
            parts["choir"].append(["bells", s, s + 3, fold(p, 79, 96), .9])
        if bar >= 48:
            parts["choir"].append(["violins", s, e, fold(p, 67, 84), .9])
    return parts


class Players:
    """Everyone but the piano. An instrument is a folder of long notes, soft ones and loud ones, and plays between the two."""
    WHERE = {"celli": ("strings/package/VSCO-2-CE/Strings/Cello Section/susvib/susvib_%s_v1_1.wav", "v1", "v3"),
             "violins": ("strings/package/VSCO-2-CE/Strings/Violin Section/susVib/VlnEns_susVib_%s_v1.wav", "v1", "v2"),
             "horns": ("brass/package/VSCO-2-CE/Brass/F Horn/sus/MOHorn_sus_%s_v2_1.wav", "v2", "v3"),
             "trombones": ("brass/package/VSCO-2-CE/Brass/Tenor Trombone/sus/tenortbn_sus_%s_v2_1.wav", "v2", "v2"),
             "tubas": ("brass/package/VSCO-2-CE/Brass/Tuba/sus/Tuba3_sus_%s_v2_rr1_Mid.wav", "v2", "v2"),
             "basses": ("tiny/package/samples/basses/%s.mp3", "", ""), "flute": ("tiny/package/samples/flute/%s.mp3", "", ""),
             "oboe": ("tiny/package/samples/oboe/%s.mp3", "", ""), "bassoon": ("tiny/package/samples/bassoon/%s.mp3", "", ""),
             "bells": ("tiny/package/samples/glockenspiel/%s.mp3", "", "")}
    ATTACK = {"celli": .10, "violins": .10, "basses": .08, "flute": .05, "horns": .06, "trombones": .06, "tubas": .06,
              "oboe": .05, "bassoon": .05, "bells": 0.0}
    BLOWN = ("flute", "oboe", "bassoon")

    def __init__(self, folder):
        self.folder, self.notes, self.cache = folder, {}, {}

    def recorded(self, instrument):
        """{pitch: (soft file, loud file)}. Which octave they call middle differs, so it is measured."""
        if instrument not in self.notes:
            path, soft, loud = self.WHERE[instrument]
            before, after = (re.escape(x) for x in os.path.basename(path).split("%s"))
            found = []
            for f in sorted(glob.glob(os.path.join(glob.escape(self.folder), path.replace("%s", "*")))):
                name = re.fullmatch(before + r"([A-G])([#s]?)(\d)" + after, os.path.basename(f))
                wave, rate = sf.read(f, dtype="float32", always_2d=True)
                pc = NAMES.index(name[1] + ("#" if name[2] else ""))
                found.append((pc + 12 * int(name[3]), self.pitch(wave, rate, pc), f))
            off = [heard - named for named, heard, _ in found]
            off = max(set(off), key=off.count)   # one or two are heard an octave out; the folder is all named the same way
            self.notes[instrument] = {named + off: (f, f.replace("_%s" % soft, "_%s" % loud) if soft else f) for named, _, f in found}
        return self.notes[instrument]

    @staticmethod
    def pitch(wave, rate, pc):
        x = wave.mean(1)[int(.25 * len(wave)):][:int(1.2 * rate)]
        spectrum = np.abs(np.fft.rfft(x * np.hanning(len(x)), 2 ** 18)) ** 2
        same = np.fft.irfft(spectrum)
        lags = {p: rate / (440 * 2 ** ((p - 69) / 12)) for p in range(24, 100) if p % 12 == pc}
        best = max(lags, key=lambda p: same[max(1, int(lags[p] * .98)):int(lags[p] * 1.02) + 2].max() - .0002 * lags[p] * same[0] / 10)
        return best

    def wave(self, instrument, pitch, loud):
        key = (instrument, pitch, loud)
        if key in self.cache:
            return self.cache[key]
        if instrument in ("uh", "ahh", "mmm"):
            # a real crowd on an F, moved to the note without making giants or mice of them
            path = os.path.join(self.folder, "crowd", instrument + ".mp3")
            raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-af", "rubberband=pitch=%.6f:formant=preserved" % 2 ** ((pitch - 53) / 12),
                                  "-ar", str(RATE), "-ac", "2", "-f", "f32le", "-"], check=True, capture_output=True).stdout
            wave = np.frombuffer(raw, "<f4").reshape(-1, 2)[int(1.9 * RATE):int(6.0 * RATE)].copy()
            wave = self.longer(wave, int(.3 * RATE), int(3.6 * RATE))
        else:
            files = self.recorded(instrument)
            root = min(files, key=lambda r: abs(r - pitch))
            wave, rate = sf.read(files[root][1 if loud else 0], dtype="float32", always_2d=True)
            if wave.shape[1] == 1:
                wave = np.repeat(wave, 2, 1)
            top = np.abs(wave).max(1)
            wave = wave[max(0, int(np.argmax(top > top.max() * 0.04)) - 40):]
            at = np.arange(0, len(wave) - 1, 2 ** ((pitch - root) / 12) * rate / RATE)
            wave = np.stack([np.interp(at, np.arange(len(wave)), wave[:, c]) for c in range(2)], 1).astype("float32")
            if len(wave) < 5 * RATE and instrument != "bells":
                wave = self.longer(wave, int(1.0 * RATE), int(min(2.6, len(wave) / RATE - .3) * RATE))
        body = wave[:int(.4 * RATE)] if instrument == "bells" else wave[int(.6 * RATE):int(2.2 * RATE)]
        self.cache[key] = wave / max(np.sqrt((body ** 2).mean()), 1e-6) * 0.1
        return self.cache[key]

    @staticmethod
    def longer(wave, a, b):
        """Goes round from b back to a until there are 12 seconds of it, each time through a slow crossfade."""
        fade = min(int(.45 * RATE), (b - a) // 2)
        up = np.sqrt(np.linspace(0, 1, fade, dtype="float32"))[:, None]
        out = wave[:b].copy()
        while len(out) < 12 * RATE:
            again = wave[a:b].copy()
            out[-fade:] = out[-fade:] * up[::-1] + again[:fade] * up
            out = np.concatenate([out, again[fade:]])
        return out

    def play(self, part, notes, seconds):
        n = int(seconds * RATE)
        out = np.zeros((n + 4 * RATE, 2), "float32")
        rng = np.random.default_rng(12)
        drum = {}
        for instrument, s, e, p, share in notes:
            bar = int(s / BAR + 0.01)
            k = level(part, bar)
            if k <= 0:
                continue
            if instrument == "drum":
                f = "bdrum_%s_1.wav" % ("fff" if k * share > .7 else "ff" if k * share > .4 else "mp")
                if f not in drum:
                    w, r = sf.read(os.path.join(self.folder, "strings/package/VSCO-2-CE/VSCO 1 Percussion/drums/bass", f), dtype="float32", always_2d=True)
                    w = np.repeat(w, 2, 1) if w.shape[1] == 1 else w
                    w = w[max(0, int(np.argmax(np.abs(w).max(1) > np.abs(w).max() * .1)) - 40):][:3 * r]
                    drum[f] = sig.resample_poly(w, RATE, r, axis=0) / np.abs(w).max() if r != RATE else w / np.abs(w).max()
                wave, at = drum[f] * share, int(s * RATE)
            else:
                early = self.ATTACK.get(instrument, .12)
                until = min(e, next((b for b in sorted(PLAN[part]) if b > bar and PLAN[part][b] == 0), 999) * BAR)
                if instrument in self.BLOWN:
                    until = min(until, s + 1.0)   # a breath, not a drone
                # one note is gone as the next begins: the user heard them overlap when they rang on
                long = int((until - s + early + .04) * RATE)
                hard = np.clip((k - .35) / .65, 0, 1)
                soft, loud = self.wave(instrument, p, False)[:long], self.wave(instrument, p, True)[:long]
                m = min(len(soft), len(loud))
                wave = (soft[:m] * np.sqrt(1 - hard) + loud[:m] * np.sqrt(hard)) * share
                up, down = int((.35 if instrument in ("uh", "ahh", "mmm") else .07) * RATE), min(int((.6 if instrument == "bells" else .32) * RATE), m // 2)
                wave[:up] *= np.sin(np.linspace(0, np.pi / 2, up, dtype="float32"))[:, None]
                wave[-down:] *= np.cos(np.linspace(0, np.pi / 2, down, dtype="float32"))[:, None]
                at = max(0, int((s - early + rng.normal(0, .006)) * RATE))
            m = min(len(wave), len(out) - at)
            out[at:at + m] += wave[:m]
        return out[:n] * self.swell(part, n)

    @staticmethod
    def swell(part, n):
        """Each part grows into what comes next instead of stepping up to it, and leans into the middle of every four bars."""
        at, db = [], []
        last = 0
        for b, k in sorted(PLAN[part].items()):
            if last > 0 and k > 0:
                at.append(b - 1.5)
                db.append(24 * np.log10(last))
            at.append(b + .001)
            db.append(24 * np.log10(k) if k > 0 else (db[-1] if db else 0))
            last = k
        bars = np.arange(0, n, 256) / RATE / BAR
        gain = np.interp(bars, at, db) + (0 if part == "drum" else 1.6 * np.sin(np.pi * (bars % 4) / 4) - 1.0)
        return np.interp(np.arange(n), np.arange(0, n, 256), 10 ** (gain / 20)).astype("float32")[:, None]


def loudness(wave):
    """How loud it is where it plays at all, in dB."""
    hop = RATE // 2
    power = np.array([(wave[i:i + hop] ** 2).mean() for i in range(0, len(wave) - hop, hop)])
    return 10 * np.log10(np.percentile(power[power > 1e-9], 85))


def hold_down(whole, over=7.0):
    """The gain, moment by moment, that keeps the loudest strikes `over` dB nearer the rest, so the quiet parts can be heard."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    hop = 64
    n = len(whole) // hop + 1
    top = np.abs(np.pad(whole, ((0, n * hop - len(whole)), (0, 0)))).reshape(n, -1).max(1)
    want = np.minimum(1.0, top.max() * 10 ** (-over / 20) / np.maximum(top, 1e-9))
    slow = uniform_filter1d(minimum_filter1d(want, 41), 41)   # down before the strike and back after it, never in it
    return np.interp(np.arange(len(whole)), np.arange(n) * hop + hop / 2, slow).astype("float32")[:, None]


def with_piano(piano):
    """How loud the piano is round each moment, against its usual: the band comes down with it and up with it."""
    from scipy.ndimage import uniform_filter1d
    hop = RATE // 10
    n = len(piano) // hop
    power = uniform_filter1d((piano[:n * hop] ** 2).reshape(n, -1).mean(1), 96) + 1e-9
    db = np.clip(10 * np.log10(power / np.percentile(power, 70)) * 0.75, -12, 5)
    return (10 ** (np.interp(np.arange(len(piano)), np.arange(n) * hop, db) / 20)).astype("float32")[:, None]


def under_piano(piano, band):
    """The gain, moment by moment, that keeps the band under the piano, however many of them are playing."""
    from scipy.ndimage import uniform_filter1d
    hop = RATE // 10
    n = len(piano) // hop
    loud = [np.sqrt(uniform_filter1d((w[:n * hop] ** 2).reshape(n, -1).mean(1), 24) + 1e-12) for w in (piano, band)]
    gain = np.minimum(1.0, loud[0] * 10 ** (-UNDER / 20) / loud[1])
    return np.interp(np.arange(len(piano)), np.arange(n) * hop + hop / 2, uniform_filter1d(gain, 10)).astype("float32")[:, None]


def write(path, wave, quality="6"):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", quality, path],
                   input=wave.astype("<f4").tobytes(), check=True)


# --- What the player plays --------------------------------------------------------------------------------------

def score(notes, bars):
    """The notes to press: only ones the tune has. Two a bar at first and in the quiet parts, up to one a beat in the big ones, where
    each two running are the same press. Lanes follow the tune up and down, and stay in one hand for two bars at a time, so
    nobody has to look for their fingers."""
    line = tune(notes)
    out, last = [], None
    for bar in range(1, 124):
        beats = {round(s / BEAT) % 4: p for s, p in line if int(s / BAR + 0.01) == bar and abs(s / BEAT - round(s / BEAT)) < 0.05}
        full = bar in range(48, 64) or bar in range(72, 96) or bar in range(108, 116) or bar in range(120, 124)
        want = [0] if bar in range(96, 100) else ([0, 1, 2, 3] if full else [0, 2])
        hand = (bar // 2) % 2
        near_by = [p for s, p in line if abs(s / BAR - bar) < 2] or [72]
        lane = None
        for b in want:
            if b not in beats:
                continue
            p = beats[b]
            if bar in range(72, 80) or bar in range(88, 92):   # everybody stamps: one button, on the beat
                lane = [1, 5][(bar // 4) % 2]
            elif b % 2 == 0 or lane is None:
                k = (p - min(near_by)) / max(max(near_by) - min(near_by), 1)
                lane = hand * 4 + min(3, int(k * 4))
                if last is not None and lane == last[0] and p != last[1]:
                    lane = hand * 4 + min(3, max(0, lane % 4 + (1 if p > last[1] else -1)))
                last = (lane, p)
            out.append({"t": round(b * BEAT + bar * BAR, 3), "lane": lane})
    return out


def plonks(piano):
    """The noise of a wrong key: two neighbours at once, let go at once. Four of them, half a second each."""
    out = np.zeros((2 * RATE, 2), "float32")
    for i, p in enumerate([55, 60, 63, 67]):
        out[i * RATE // 2:(i + 1) * RATE // 2] = piano.play([(0.0, 0.05, p, 60), (0.0, 0.05, p + 1, 64)], 0.5)
    return out / np.abs(out).max() * 0.5


def band(notes, played, piano, samples, seconds, bars, out):
    # the player's part is the right hand's top line; the rest goes on whatever they do
    stems = {"tune": hall(piano.play([n for n in played if n[5]], seconds), 0.16),
             "under": hall(piano.play([n for n in played if not n[5]], seconds), 0.16)}
    base = loudness(stems["tune"] + stems["under"])
    follow_piano = with_piano(stems["tune"] + stems["under"])
    def one(item):
        name, part = item
        db, side, wet = MIX[name]
        wave = Players(samples).play(name, part, seconds)
        wave *= 10 ** ((base + db - loudness(wave)) / 20)
        wave *= follow_piano
        wave *= np.array([min(1, 1 - side), min(1, 1 + side)], "float32")
        return name, hall(wave, wet, 2.0)

    with ThreadPoolExecutor(4) as at_once:
        stems.update(at_once.map(one, arrange(notes, bars).items()))
    piano_alone = stems["tune"] + stems["under"]
    held = under_piano(piano_alone, sum(w for k, w in stems.items() if k not in ("tune", "under")))
    for k in PLAN:
        stems[k] = stems[k] * held
    whole = sum(stems.values())
    even = hold_down(whole)
    whole *= even
    for wave in stems.values():
        wave *= even
    gain = 10 ** (-1.0 / 20) / np.abs(whole).max()
    for name, wave in stems.items():
        write(os.path.join(out, "band_%s.ogg" % name), wave * gain, "5")
        print("band_%s: %.1f dB" % (name, loudness(wave * gain)))
    print("together %.1f dB" % loudness(whole * gain))
    write(os.path.join(out, "band_whole_for_listening.ogg"), whole * gain, "6")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("midi")
    ap.add_argument("out")
    ap.add_argument("--samples", required=True, help="the folder of recordings, as above")
    ap.add_argument("--only", choices=["solo", "band", "score"], help="score: only band_song.json and band_plonks.ogg")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    notes = read(a.midi)
    seconds = max(n[1] for n in notes) + RING
    bars = int(max(n[0] for n in notes) / BAR) + 1
    played, piano = phrase(notes), Piano(a.samples)
    if a.only != "band":
        solo = hall(piano.play(played, seconds), 0.2)
        solo *= hold_down(solo)
        solo *= 10 ** (-1.5 / 20) / np.abs(solo).max()
        write(os.path.join(a.out, "night_love.ogg"), solo, "7")
        print("night_love.ogg %.2f s, loud %.1f dB" % (seconds, loudness(solo)))
    if a.only == "solo":
        return
    if a.only != "score":
        band(notes, played, piano, a.samples, seconds, bars, a.out)
    presses = score(notes, bars)
    write(os.path.join(a.out, "band_plonks.ogg"), plonks(piano), "5")
    with open(os.path.join(a.out, "band_song.json"), "w") as f:
        json.dump({"bpm": 100, "bars": bars, "plays": {k: [[b, v] for b, v in plan.items()] for k, plan in PLAN.items()}, "seconds": round(seconds, 3), "notes": presses,
                   "strikes": [[round(n[0], 3), n[2], round(n[3] / 122, 2), n[4]] for n in played]}, f)
    print(len(presses), "notes to press")


if __name__ == "__main__":
    main()
