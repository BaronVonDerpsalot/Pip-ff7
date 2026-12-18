#!/usr/bin/env python3
"""Cuts a MIDI tune into three pitch parts (low, mid, high) and renders each as a stem for the frog-choir minigame.

    python tools/music/choir_stems_from_midi.py tune.mid local_music/choir [--low 55] [--high 72]

Needs: pip install pretty_midi numpy, and ffmpeg on the PATH.
Writes low.ogg, mid.ogg and high.ogg (same length, 44.1 kHz mono) and parts.json (notes per part, for checking).

The MIDI is a transcription of a recorded track, so it and the stems are NOT committed: `local_music/` is
git-ignored and the master copies live in the private Drive folder (docs/recipes/music.md, "Frog choir").
"""
import argparse, json, os, subprocess, tempfile, wave
import numpy as np
import pretty_midi

SR = 44100

# Each frog's voice: (harmonic ratios, harmonic gains, decay per second). The low frog is round, the mid frog
# plucks like a guitar, the high frog rings like a little bell.
VOICES = {
    "low": ([1, 2, 3], [1.0, 0.35, 0.1], 2.2),
    "mid": ([1, 2, 3, 4, 5, 6], [1.0, 0.55, 0.35, 0.2, 0.12, 0.07], 3.6),
    "high": ([1, 2.76, 5.4], [1.0, 0.3, 0.1], 3.0),
}


def render(notes, length_s, voice):
    ratios, gains, decay = VOICES[voice]
    out = np.zeros(int(length_s * SR) + SR, dtype=np.float32)
    for n in notes:
        hz = 440.0 * 2 ** ((n.pitch - 69) / 12)
        dur = max(0.08, n.end - n.start) + 0.25
        t = np.arange(int(dur * SR)) / SR
        env = np.exp(-decay * t) * np.minimum(1.0, t / 0.004) * np.minimum(1.0, (dur - t) / 0.2)
        s = np.zeros_like(t)
        for r, g in zip(ratios, gains):
            if hz * r < SR / 2.2:
                s += g * np.sin(2 * np.pi * hz * r * t)
        s *= env * (n.velocity / 80.0) * 0.12
        i = int(n.start * SR)
        out[i:i + len(s)] += s[: len(out) - i]
    return out[: int(length_s * SR)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("midi")
    ap.add_argument("outdir")
    ap.add_argument("--low", type=int, default=55, help="notes below this are the low part")
    ap.add_argument("--high", type=int, default=72, help="notes from this up are the high part")
    a = ap.parse_args()
    pm = pretty_midi.PrettyMIDI(a.midi)
    notes = sorted([n for i in pm.instruments for n in i.notes], key=lambda n: n.start)
    length = pm.get_end_time() + 1.5
    parts = {
        "low": [n for n in notes if n.pitch < a.low],
        "mid": [n for n in notes if a.low <= n.pitch < a.high],
        "high": [n for n in notes if n.pitch >= a.high],
    }
    os.makedirs(a.outdir, exist_ok=True)
    mixes = {k: render(v, length, k) for k, v in parts.items()}
    peak = max(float(np.abs(m).max()) for m in mixes.values())
    gain = 0.89 / peak  # one gain for all three, so their balance stays as written
    for k, m in mixes.items():
        pcm = (np.clip(m * gain, -1, 1) * 32767).astype(np.int16)
        with tempfile.TemporaryDirectory() as d:
            wav = os.path.join(d, k + ".wav")
            with wave.open(wav, "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5",
                            os.path.join(a.outdir, k + ".ogg")], check=True)
    json.dump({"seconds": length, "split": [a.low, a.high],
               "notes": {k: [[round(n.start, 3), round(n.end, 3), n.pitch] for n in v] for k, v in parts.items()}},
              open(os.path.join(a.outdir, "parts.json"), "w"))
    print({k: len(v) for k, v in parts.items()}, "seconds", round(length, 1))


if __name__ == "__main__":
    main()
