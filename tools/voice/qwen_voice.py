"""Babble banks from Qwen3-TTS copies of real voices (THE-375). Run by hand, not used by the game.
The steps, and what to install: docs/recipes/babble-voices.md.

    python -I tools/voice/qwen_voice.py find <folder> old male raspy drawl       # downloads candidate clips to listen to
    python -I tools/voice/qwen_voice.py record <clips folder> [name ...]         # Qwen reads made-up words in the voice
    python -I tools/voice/qwen_voice.py build <clips folder> assets/voice [name ...]

record: Qwen clones the reference clip and reads made-up words, so no real word can reach the game. It runs on a CPU,
about a minute a clip. build: cuts the clips into runs of 2 or 3 syllables, keeps them near the voice's own pitch (so
the gravel survives) and joins them into the phrases scripts/babble.gd picks from. Details: docs/audio/voice-packs.md.
"""
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

# speaker name (lower case) -> clip: a CC0 row's file_name in the dataset below (LibriVox readers). pitch, formant and
# range are Praat "Change gender" factors: 1.0 leaves the voice as it is, which keeps gravel; higher sounds smaller.
VOICES = {
    "tad": {"clip": "data/t5O3B66P93KsDdy1DJ1MW.wav", "pitch": 1.05, "formant": 1.0, "range": 1.25},  # Tommy Hersant
}
DATASET = "https://huggingface.co/datasets/RPGForgeAI/librivox-character-voices/resolve/main/"
CLIPS = 34
# (runs, is a question). More and longer than the pack voices' phrases, so Tad repeats himself less.
PHRASES = [(n, False) for n in (1, 2, 3, 4, 5, 6) for _ in range(3)] + [(n, True) for n in (1, 2, 4) for _ in range(2)]


def gibber(rng: random.Random) -> str:
    onsets = ["b", "d", "g", "m", "n", "l", "v", "z", "p", "k", "br", "fl", "gw", "sn", "y", "w", "h", "th"]
    vowels = ["a", "o", "u", "i", "e", "oo", "ee", "ai", "ou", "ay"]
    codas = ["", "", "", "m", "n", "l", "b", "p", "k", "ff", "zz"]

    def word() -> str:
        return "".join(rng.choice(onsets) + rng.choice(vowels) + rng.choice(codas) for _ in range(rng.choice([1, 2, 2, 3])))

    said = [" ".join(word() for _ in range(rng.randint(2, 4))) + end for end in ["!", ",", ".", "?", "!"]]
    return " ".join(said).capitalize()


def metadata() -> list[dict]:
    import requests

    return [json.loads(line) for line in requests.get(DATASET + "metadata.jsonl", timeout=120).text.splitlines()]


def find(folder: Path, words: list[str], count: int = 6) -> None:
    """Downloads the CC0 clips that best match `words` (gender and age match exactly, the rest search descriptions)."""
    import requests

    exact = {"male": "gender", "female": "gender", "old": "age", "adult": "age", "young": "age", "child": "age"}
    scored = []
    for r in metadata():
        text = f"{r.get('description')} {r.get('style')} {r.get('character')}".lower()
        if r.get("license") != "cc0-1.0" or r["duration_s"] < 7 or any(r.get(exact[w]) != w for w in words if w in exact):
            continue
        scored.append((sum(w in text for w in words if w not in exact), r))
    folder.mkdir(parents=True, exist_ok=True)
    seen: set = set()
    for _, r in sorted(scored, key=lambda x: -x[0]):
        if r["reader"] in seen:
            continue
        seen.add(r["reader"])
        path = folder / Path(r["file_name"]).name
        path.write_bytes(requests.get(DATASET + r["file_name"], timeout=60).content)
        print(f"{r['file_name']}  {r['pitch_hz']} Hz  {r['reader']}: {r['description']}")
        if len(seen) == count:
            break


def record(folder: Path, names: list[str]) -> None:
    import requests
    import soundfile as sf
    import torch
    from huggingface_hub import snapshot_download
    from qwen_tts import Qwen3TTSModel

    folder.mkdir(parents=True, exist_ok=True)
    model = Qwen3TTSModel.from_pretrained(snapshot_download("Qwen/Qwen3-TTS-12Hz-1.7B-Base"), device_map="cpu",
                                          dtype=torch.float32)
    torch.manual_seed(3)
    said = {r["file_name"]: r["transcript"] for r in metadata()}
    for name in names:
        clip = VOICES[name]["clip"]
        ref = folder / f"ref_{name}.wav"
        ref.write_bytes(requests.get(DATASET + clip, timeout=60).content)
        prompt = model.create_voice_clone_prompt(ref_audio=str(ref), ref_text=said[clip])
        rng = random.Random(21)
        for k in range(CLIPS):
            text, path = gibber(rng), folder / f"{name}_{k:02}.ogg"
            if path.exists():
                continue
            wavs, sr = model.generate_voice_clone(text=text, language="English", voice_clone_prompt=prompt,
                                                  max_new_tokens=160)
            sf.write(path, wavs[0], sr)
            print(path.name, flush=True)


def build(folder: Path, out: Path, names: list[str]) -> None:
    import numpy as np
    import parselmouth
    from parselmouth.praat import call

    from build_banks import load, syllables, write_bank
    from pack_voices import MOODS, SR, edges

    for name in names:
        voice = VOICES[name]
        rng = random.Random(4)
        runs = []  # (samples, pitch, rising), never overlapping
        for path in sorted(folder.glob(f"{name}_*.ogg")):
            snd = load(path)
            x = snd.values[0]
            phrases: dict[int, list[dict]] = {}
            for u in syllables(snd):
                phrases.setdefault(u["phrase"], []).append(u)
            for units in phrases.values():
                a = 0
                while a < len(units):
                    us = units[a:a + rng.choice([2, 3, 3])]
                    a += len(us)
                    y = x[int(us[0]["s"] * SR):int(us[-1]["e"] * SR)]
                    f0 = [u["f0"] for u in us if u["f0"] > 0]
                    if f0 and SR * 0.15 < len(y) < SR * 0.8 and np.sqrt(np.mean(y ** 2)) > 0.01:
                        runs.append((y, float(np.median(f0)), us[-1]["slope"] > 0.05))
        middle = float(np.median([r[1] for r in runs]))
        pool = [r for r in runs if abs(12 * np.log2(r[1] / middle)) <= 4]  # drop the squeaks and growls
        rng.shuffle(pool)
        print(name, round(middle), "Hz,", len(pool), "runs")
        (out / name).mkdir(parents=True, exist_ok=True)
        for mood, (semis, length, space) in MOODS.items():
            left = list(pool)
            parts, units, at = [], [], 0.0
            for count, question in PHRASES:
                said = []
                for k in range(count):
                    want = question if k == count - 1 else None
                    while True:
                        if not left:
                            left = list(pool)
                        n = next((n for n, r in enumerate(left) if want is None or r[2] == want), 0)
                        y, f0, _ = left.pop(n)
                        step = float(np.clip(12 * np.log2(f0 / middle), -2, 2)) + semis
                        try:
                            snd = parselmouth.Sound(y, sampling_frequency=SR)
                            y = call(snd, "Change gender", 75, 700, voice["formant"], middle * voice["pitch"] * 2 ** (step / 12),
                                     voice["range"], length)
                            break
                        except parselmouth.PraatError:
                            continue
                    y = np.nan_to_num(y.values[0])
                    said.append(edges(y * (0.11 / np.sqrt(np.mean(y ** 2))), 0.015))
                    if k < count - 1:
                        said.append(np.zeros(int(SR * 0.03 * space * rng.uniform(0.3, 1.7))))
                y = np.concatenate(said + [np.zeros(int(SR * 0.06))])
                units.append({"s": at, "e": at + len(y) / SR, "question": question})
                parts += [y, np.zeros(int(SR * 0.1))]
                at += len(y) / SR + 0.1
            y = np.concatenate(parts)
            y = y / (np.abs(y).max() + 1e-9)
            index = write_bank(parselmouth.Sound(y, sampling_frequency=SR), units, out / name / f"{mood}.ogg",
                               gap=0.3, fade=0.01)
            (out / name / f"{mood}.json").write_text(json.dumps({"kind": "phrases", "units": index}, indent=0))
            print(name, mood, round(at, 1), "s")
        presets = json.loads((out / "presets.json").read_text())
        if name not in presets["characters"]:  # a new speaker: babble.gd needs the entry
            presets["characters"][name] = {"rate": 1.0, "mood": "neutral"}
            (out / "presets.json").write_text(json.dumps(presets, indent=2) + "\n")


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) >= 3 and args[0] == "find":
        find(Path(args[1]), [w.lower() for w in args[2:]])
    elif len(args) >= 2 and args[0] == "record":
        record(Path(args[1]), args[2:] or list(VOICES))
    elif len(args) >= 3 and args[0] == "build":
        build(Path(args[1]), Path(args[2]), args[3:] or list(VOICES))
    else:
        raise SystemExit(__doc__)
