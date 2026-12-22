"""The game's banks now come from tools/voice/pack_voices.py (THE-246); running this would replace them.

Turn Mike's raw voice takes into babble banks for the game (Sims-style gibberish).

Run by hand, not used by the game:
    python tools/voice/build_banks.py ../kept-assets/voice/raw [../kept-assets/voice/gibberish] assets/voice

With several raw folders, a bank found in a later folder replaces the same bank from an earlier one
(so newer takes replace older ones of the same mood, and the noises carry over).

A folder with a manifest.json (made by tools/voice/recorder.html) holds one phrase per file. Its tones
become phrase banks, played whole by Babble, and its "keep" words a bank of words that stay unmangled.

For every character in assets/voice/presets.json it pitch- and formant-shifts each take
(Praat's "Change gender", via parselmouth), cuts it into syllables (speech moods) or into
single noises (laughs, gasps...), and writes one .ogg per bank plus an index .json that
scripts/babble.gd reads. Needs: pip install praat-parselmouth soundfile numpy, and ffmpeg.
How the takes were recorded: docs/audio/voice-scripts.md.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
import parselmouth
import soundfile as sf
from parselmouth.praat import call

SR = 32000  # banks are speech only; 32 kHz keeps them small
# A take's bank is chosen by a word in its file name. Speech moods are cut into syllables,
# noise takes into whole noises.
MOODS = {"neutral": "neutral", "happy": "happy", "grumpy": "grumpy", "angry": "grumpy", "sad": "sad",
         "scared": "scared", "sly": "sly", "sneaky": "sly", "sleepy": "sleepy", "surprised": "surprised"}
NOISES = {"laugh": "laughs", "gasp": "gasps", "sigh": "sighs", "hmm": "hmms", "effort": "effort",
          "pain": "pain", "little": "reactions", "body": "body"}


def bank_for(name: str) -> tuple[str, bool]:
    low = name.lower()
    for key, bank in NOISES.items():
        if key in low:
            return bank, False
    for key, bank in MOODS.items():
        if key in low:
            return bank, True
    raise SystemExit(f"Can't tell which bank '{name}' is: put a mood or noise word in its name")


def load(path: Path) -> parselmouth.Sound:
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "in.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(path), "-ac", "1", "-ar", "48000", str(wav)],
                       check=True)
        snd = parselmouth.Sound(str(wav))
    snd = call(snd, "Filter (stop Hann band)", 0, 70, 20)  # rumble
    return snd


def frames_db(snd: parselmouth.Sound, step: float = 0.01) -> tuple[np.ndarray, np.ndarray]:
    x = snd.values[0]
    sr = int(snd.sampling_frequency)
    hop, win = int(sr * step), int(sr * 0.03)
    n = max(1, (len(x) - win) // hop)
    db = np.array([20 * np.log10(np.sqrt(np.mean(x[i * hop:i * hop + win] ** 2)) + 1e-9) for i in range(n)])
    db = np.convolve(db, np.ones(3) / 3, mode="same")
    t = np.arange(n) * step + 0.015
    return t, db


def speech_regions(t: np.ndarray, db: np.ndarray, merge_gap: float, min_len: float) -> list[tuple[float, float]]:
    floor = np.percentile(db, 10)
    loud = np.percentile(db, 98)
    thresh = max(floor + 12, loud - 32)
    on = db > thresh
    regions, start = [], None
    for i, v in enumerate(on):
        if v and start is None:
            start = t[i]
        if not v and start is not None:
            regions.append([start, t[i]])
            start = None
    if start is not None:
        regions.append([start, t[-1]])
    merged = []
    for r in regions:
        if merged and r[0] - merged[-1][1] < merge_gap:
            merged[-1][1] = r[1]
        else:
            merged.append(r)
    return [(a - 0.03, b + 0.05) for a, b in merged if b - a >= min_len]


def syllables(snd: parselmouth.Sound) -> list[dict]:
    """Syllable-sized units: intensity peaks that are voiced, split at the dips between them."""
    t, db = frames_db(snd)
    pitch = snd.to_pitch_ac(time_step=0.01, pitch_floor=70, pitch_ceiling=700)
    units = []
    for phrase, (a, b) in enumerate(speech_regions(t, db, merge_gap=0.18, min_len=0.08)):
        idx = np.where((t >= a) & (t <= b))[0]
        if len(idx) < 3:
            continue
        seg = db[idx]
        peaks = [i for i in range(1, len(seg) - 1) if seg[i] >= seg[i - 1] and seg[i] > seg[i + 1]
                 and seg[i] > seg.max() - 25]
        # keep peaks standing at least 2 dB above the dip to the previous kept peak
        kept = []
        for p in peaks:
            if kept and seg[kept[-1]:p + 1].min() > min(seg[kept[-1]], seg[p]) - 2.0:
                if seg[p] > seg[kept[-1]]:
                    kept[-1] = p
                continue
            kept.append(p)
        kept = [p for p in kept if pitch.get_value_at_time(t[idx[p]]) == pitch.get_value_at_time(t[idx[p]])]
        if not kept:
            continue
        cuts = [a] + [t[idx[kept[k] + int(np.argmin(seg[kept[k]:kept[k + 1] + 1]))]] for k in range(len(kept) - 1)] + [b]
        for k in range(len(kept)):
            s, e = cuts[k], cuts[k + 1]
            if e - s < 0.06:
                continue
            if e - s > 0.42:  # long vowel or a missed split: keep the part around the peak
                c = t[idx[kept[k]]]
                s, e = max(s, c - 0.18), min(e, c + 0.24)
            f0 = [pitch.get_value_at_time(x) for x in np.linspace(s, e, 8)]
            f0 = [f for f in f0 if f == f]
            slope = float(np.polyfit(range(len(f0)), np.log2(f0), 1)[0] * len(f0)) if len(f0) >= 3 else 0.0
            units.append({"s": s, "e": e, "phrase": phrase, "first": k == 0, "last": k == len(kept) - 1,
                          "f0": float(np.median(f0)) if f0 else 0.0, "slope": round(slope, 3)})
    return units


def noises(snd: parselmouth.Sound) -> list[dict]:
    t, db = frames_db(snd)
    return [{"s": a, "e": b} for a, b in speech_regions(t, db, merge_gap=0.35, min_len=0.12)]


def shift(snd: parselmouth.Sound, preset: dict) -> parselmouth.Sound:
    if preset.get("formant", 1.0) == 1.0 and preset.get("pitch", 1.0) == 1.0:
        return snd
    median = call(snd.to_pitch_ac(pitch_floor=70, pitch_ceiling=700), "Get quantile", 0, 0, 0.5, "Hertz")
    return call(snd, "Change gender", 70, 700, preset.get("formant", 1.0), median * preset.get("pitch", 1.0),
                preset.get("range", 1.0), 1.0)


def write_speech_bank(snd: parselmouth.Sound, units: list[dict], ogg: Path) -> list[dict]:
    """Writes each recorded phrase whole, so a run of neighbouring units plays as continuous speech.
    Units index into it; the game fades the edges of each run."""
    phrases: dict[int, list[dict]] = {}
    for u in units:
        phrases.setdefault(u["phrase"], []).append(u)
    spans = [{"s": us[0]["s"] - 0.02, "e": us[-1]["e"] + 0.08, "units": us} for us in phrases.values()]
    index, clips = [], []
    for sp in spans:
        clips.append({"s": sp["s"], "e": sp["e"]})
    written = write_bank(snd, clips, ogg, gap=0.4, fade=0.02)
    for sp, w in zip(spans, written):
        for u in sp["units"]:
            entry = dict(u)
            entry["s"] = round(w["s"] + u["s"] - sp["s"], 4)
            entry["e"] = round(w["s"] + u["e"] - sp["s"], 4)
            entry["phrase_end"] = w["e"]
            index.append(entry)
    return index


def write_bank(snd: parselmouth.Sound, units: list[dict], ogg: Path, gap: float = 0.3,
               fade: float = 0.03) -> list[dict]:
    sr = int(snd.sampling_frequency)
    x = snd.values[0]
    fade = int(sr * fade)
    ramp = np.sin(np.linspace(0, np.pi / 2, fade)) ** 2
    out, index, at = [], [], 0
    for u in units:
        clip = x[int(u["s"] * sr):int(u["e"] * sr)].copy()
        if len(clip) < 2 * fade:
            continue
        clip[:fade] *= ramp
        clip[-fade:] *= ramp[::-1]
        entry = dict(u)
        entry["s"], entry["e"] = round(at / sr, 4), round((at + len(clip)) / sr, 4)
        index.append(entry)
        out += [clip, np.zeros(int(sr * gap))]
        at += len(clip) + int(sr * gap)
    y = np.concatenate(out)
    y = y / max(1e-6, np.abs(y).max()) * 0.89  # -1 dBFS
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "b.wav"
        sf.write(wav, y, sr)
        # resample here, so the index times stay true (they're in seconds)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-ar", str(SR), "-c:a", "libvorbis",
                        "-q:a", "4", str(ogg)], check=True)
    return index


def phrase_folder(raw: Path) -> dict[str, list]:
    """Banks from a recorder.html folder: {bank: [(Sound, units, kind)]}, one Sound per bank with the
    phrases laid end to end, so the shift and the writing work as for long takes."""
    takes = json.loads((raw / "manifest.json").read_text())["takes"]
    by_tone: dict[str, list[dict]] = {}
    for take in takes:
        if take["tone"] != "roomtone" and (raw / take["file"]).exists():
            by_tone.setdefault(take["tone"], []).append(take)
    out = {}
    for tone, items in by_tone.items():
        pieces, units, at, sr = [], [], 0.0, 48000
        for take in items:
            snd = load(raw / take["file"])
            sr = int(snd.sampling_frequency)
            t, db = frames_db(snd)
            loud = np.where(db > db.max() - 35)[0] if len(t) else []  # a short clip has no noise floor to measure
            s, e = (max(0.0, t[loud[0]] - 0.03), min(snd.duration, t[loud[-1]] + 0.06)) if len(loud) else (0.0, snd.duration)
            unit = {"s": at + s, "e": at + e, "text": take["text"], "question": "?" in take["text"]}
            if tone == "keep":
                unit["word"] = "".join(c for c in take["text"].lower() if c.isalnum())
            units.append(unit)
            pieces += [snd.values[0], np.zeros(int(sr * 0.3))]
            at += snd.duration + 0.3
        joined = parselmouth.Sound(np.concatenate(pieces), sampling_frequency=sr)
        out[tone] = [(joined, units, "keep" if tone == "keep" else "phrases")]
        print(f"{raw.name}: {tone} -> {len(units)} phrases")
    return out


def main() -> None:
    raws, out = [Path(a) for a in sys.argv[1:-1]], Path(sys.argv[-1])
    presets = json.loads((out / "presets.json").read_text())["characters"]
    sounds, cuts = {}, {}
    for raw in raws:
        if (raw / "manifest.json").exists():
            sounds.update(phrase_folder(raw))
            continue
        found: dict[str, list] = {}
        for p in sorted(p for p in raw.iterdir() if p.suffix.lower() in (".m4a", ".wav", ".mp3", ".flac", ".ogg")):
            bank, speech = bank_for(p.stem)
            found.setdefault(bank, []).append((load(p), speech))
            print(f"{raw.name}/{p.name} -> {bank}")
        sounds.update(found)
    for name, preset in presets.items():
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        summary = {"preset": preset, "banks": {}}
        for bank, takes_in_bank in sounds.items():
            if len(takes_in_bank[0]) == 3:  # a phrase folder's bank, laid out already
                snd, units, kind = takes_in_bank[0]
                index = write_bank(shift(snd, preset), units, folder / f"{bank}.ogg", gap=0.3, fade=0.01)
                (folder / f"{bank}.json").write_text(json.dumps({"kind": kind, "units": index}, indent=0))
                summary["banks"][bank] = len(index)
                continue
            units_all, parts = [], []
            for n, (snd, speech) in enumerate(takes_in_bank):
                key = (bank, n)
                if key not in cuts:  # cut on the unshifted take, so every character shares the same units
                    cuts[key] = syllables(snd) if speech else noises(snd)
                parts.append((shift(snd, preset), cuts[key]))
            writer = write_speech_bank if takes_in_bank[0][1] else write_bank
            if len(parts) == 1:
                index = writer(parts[0][0], parts[0][1], folder / f"{bank}.ogg")
            else:  # several takes of one bank: join them before writing
                joined = parselmouth.Sound(np.concatenate([p[0].values[0] for p in parts]),
                                           sampling_frequency=parts[0][0].sampling_frequency)
                offset, units = 0.0, []
                for n, (snd, us) in enumerate(parts):
                    units += [dict(u, s=u["s"] + offset, e=u["e"] + offset, phrase=n * 10000 + u.get("phrase", 0))
                              for u in us]
                    offset += snd.duration
                index = writer(joined, units, folder / f"{bank}.ogg")
            (folder / f"{bank}.json").write_text(json.dumps({"kind": "speech" if takes_in_bank[0][1] else "noise",
                                                             "units": index}, indent=0))
            summary["banks"][bank] = len(index)
        print(name, summary["banks"])


if __name__ == "__main__":
    main()
