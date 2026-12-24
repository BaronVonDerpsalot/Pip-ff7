#!/usr/bin/env python3
"""Plays a MIDI tune on a grand piano, in three pitch parts, for Pip's piano scene (docs/recipes/night-piano.md).

    sudo apt install fluidsynth fluid-soundfont-gm ffmpeg && pip install pretty_midi
    python tools/music/piano_stems_from_midi.py tune.mid local_music/choir [--low 55] [--high 72] [--loose]

Writes piano_low.ogg, piano_mid.ogg and piano_high.ogg: the same length, and mixed so that all three together peak at
-1.5 dB. The notes are first put back in time: a transcription hears each one up to a few hundredths of a second early or
late, which blurs the beat, so a note near a tick of the tune's own pulse is moved on to it and the ones on the beat are
struck a little harder. No note is dropped. `--loose` leaves the timing as it came. The MIDI and what it makes are private and never committed (docs/recipes/music.md, "Pip's tune as three parts").
"""
import argparse, os, re, subprocess, tempfile
import numpy as np
import pretty_midi

SF2 = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
PEAK_DB = -1.5
RING = 3.0   # seconds after the last note
STEP = 0.005          # seconds, how finely the pulse is followed
PULSE = (0.11, 0.24)  # seconds between ticks, from and to
NEAR = 0.034          # a note this near a tick belongs on it; one further off is an ornament and is left alone


def follow(worth, stride, firm, slack):
    """The best way through `worth` in strides of about `stride`: the indexes it lands on."""
    away = np.arange(max(1, round(stride) - slack), round(stride) + slack + 1)
    dear = firm * np.log(away / stride) ** 2
    total, before = np.array(worth, float), np.full(len(worth), -1)
    for i in range(len(worth)):
        ok = i - away >= 0
        if ok.any():
            t = total[i - away[ok]] - dear[ok]
            if t.max() > 0:
                total[i] += t.max()
                before[i] = i - away[ok][t.argmax()]
    i, out = len(worth) - int(4 * stride) + int(total[-int(4 * stride):].argmax()), []
    while i >= 0:
        out.append(i)
        i = before[i]
    return np.array(out[::-1])


def tighten(notes):
    """Puts the notes on the tune's own pulse, in place. Returns the ticks' times and which of them are beats."""
    start = np.array([n.start for n in notes])
    hard = np.array([n.velocity for n in notes], float)
    heard = np.zeros(int(start.max() / STEP) + 200)
    np.add.at(heard, np.round(start / STEP).astype(int), hard)
    heard = np.convolve(heard, np.hanning(9), "same")
    heard = (heard - heard.mean()) / heard.std()
    alike = lambda lag: float(np.mean(heard[lag:] * heard[:len(heard) - lag]))
    pulses = np.arange(*PULSE, 0.0005)
    sure = [np.mean([alike(round(p * k / STEP)) for k in range(1, 9)]) for p in pulses]
    pulse = pulses[int(np.argmax(sure))]
    ticks = follow(heard, pulse / STEP, 400.0, 6) * STEP
    # each tick goes to the middle of the notes round it, evened out with its neighbours
    on = np.array([np.average(np.append(start[near], t), weights=np.append(hard[near], 10.0))
                   for t in ticks for near in [np.abs(start - t) < 0.03]])
    ticks = np.array([on[i - r:i + r + 1].mean() for i in range(len(on)) for r in [min(4, i, len(on) - 1 - i)]])
    at = np.abs(start[:, None] - ticks[None, :]).argmin(1)
    off = start - ticks[at]
    near = np.abs(off) < NEAR
    worth = np.array([hard[near & (at == i)].sum() for i in range(len(ticks))])
    stressed = worth - 0.5 * np.append(worth[1:], 0)
    beats = set(follow((stressed - stressed.mean()) / stressed.std(), 4, 160.0, 1).tolist())
    for n, i, d, ok in zip(notes, at, off, near):
        if not ok:
            continue
        n.start -= d
        n.end = max(n.end - d, n.start + 0.05)
        n.velocity = int(np.clip(n.velocity * (1.15 if i in beats else 0.94), 1, 127))
    print("pulse %.4f s, %d ticks, %d beats; %d of %d notes moved on to it, by %.0f ms at the middle and %.0f at most" % (
        pulse, len(ticks), len(beats), near.sum(), len(notes), np.median(np.abs(off[near])) * 1000, np.abs(off[near]).max() * 1000))
    return ticks, beats


def peak(files):
    inputs = [a for f in files for a in ("-i", f)]
    log = subprocess.run(["ffmpeg", "-hide_banner", *inputs, "-filter_complex",
                          "amix=%d:normalize=0:duration=longest,volumedetect" % len(files), "-f", "null", "-"],
                         capture_output=True, text=True, check=True).stderr
    return float(re.search(r"max_volume: (-?[\d.]+) dB", log).group(1))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("midi")
    ap.add_argument("out")
    ap.add_argument("--low", type=int, default=55)
    ap.add_argument("--high", type=int, default=72)
    ap.add_argument("--loose", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    notes = [n for i in pretty_midi.PrettyMIDI(a.midi).instruments for n in i.notes]
    if not a.loose:
        tighten(notes)
    seconds = max(n.end for n in notes) + RING
    parts = {"low": [n for n in notes if n.pitch < a.low], "mid": [n for n in notes if a.low <= n.pitch < a.high],
             "high": [n for n in notes if n.pitch >= a.high]}
    with tempfile.TemporaryDirectory() as tmp:
        wavs = {}
        for name, part in parts.items():
            pm = pretty_midi.PrettyMIDI()
            piano = pretty_midi.Instrument(0)
            piano.notes = part
            pm.instruments.append(piano)
            mid, wavs[name] = os.path.join(tmp, name + ".mid"), os.path.join(tmp, name + ".wav")
            pm.write(mid)
            # quiet enough that no part clips on its own; the level is set below, for all three alike
            subprocess.run(["fluidsynth", "-ni", "-q", "-g", "1.0", "-r", "44100", "-o", "synth.polyphony=512", "-F", wavs[name], SF2, mid],
                           check=True, stdout=subprocess.DEVNULL)
        gain = PEAK_DB - peak(list(wavs.values()))
        for name, wav in wavs.items():
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-af", "volume=%.2fdB,apad" % gain, "-t", "%.3f" % seconds,
                            "-c:a", "libvorbis", "-q:a", "5", os.path.join(a.out, "piano_%s.ogg" % name)], check=True)
    print({k: len(v) for k, v in parts.items()}, "seconds %.1f" % seconds, "gain %.1f dB" % gain)


if __name__ == "__main__":
    main()
