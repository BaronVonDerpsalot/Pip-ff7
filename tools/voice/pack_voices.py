"""Babble banks for the cast, made from free CC0 packs: chopped into syllables, shuffled, then treated
per species and person (pitch, formant, cadence, timbre). Run by hand:

    python -I tools/voice/pack_voices.py <folder of unzipped packs> assets/voice [name ...]

With names, only those voices are made, and only their packs are needed; the rest of presets.json stays as it is.

Each bank holds whole phrases built here (kind "phrases" in scripts/babble.gd), so the cadence is as
designed and the game never joins scraps back into a word. It also rewrites presets.json.

The packs and where they come from are in docs/audio/voice-packs.md.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
import parselmouth
import soundfile as sf
from parselmouth.praat import call
from scipy.signal import butter, sosfilt

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_banks import load, syllables, write_bank  # noqa: E402
from qwen_voice import VOICES  # noqa: E402  (voices built there: listed in presets, never overwritten here)

SR = 48000
NOISY = ("hurt", "death", "damage", "scream", "gasp", "laugh", "attack", "jump", "sigh", "cry", "giggle")

# source -> where its speech clips are, under the packs folder
SOURCES = {
    "kenney_f": "Voiceover_Pack/Female/*.ogg",
    "kenney_m": "Voiceover_Pack/Male/*.ogg",
    "fighter": "kenney_voiceoverFighter/Audio/*.ogg",
    "adventurer": "RPG_Male_Adventurer/*/*.wav",
    "rts": "rts_commands_0.mp3",
    "cute": "RPG_Voice_Starter_Pack/*/Type 1/*.wav",
    "medium": "RPG_Voice_Starter_Pack/*/Type 2/*.wav",
    "bright": "Free_Voice_Clips_Pack_-_Bright_Female_0/*/*.wav",
}

# f0: typical pitch in Hz. formant: above 1 sounds smaller, below 1 bigger. range: how far pitch moves.
# dur: stretch of each syllable. gap: seconds between syllables. tune: semitones per syllable, looped (the cadence).
CAST = [
    # speaker name (lower case), source, f0, formant, range, dur, gap, tune, timbre
    ("firefly", "kenney_f", 390, 1.28, 0.9, 1.00, 0.050, [0, -1, 1, -2], {"lowpass": 7000}),
    ("mistle", "cute", 500, 1.35, 1.5, 0.80, 0.010, [0, 2, 4, 2, 5], {"wobble": (9.0, 0.6)}),
    ("nutley", "kenney_m", 280, 1.30, 1.6, 1.10, 0.040, [2, 4, 5, 2, -2], {}),
    ("pellicott", "bright", 370, 1.30, 0.8, 0.65, 0.012, [0, 0, 3, -2], {}),
    ("twitch", "medium", 430, 1.40, 0.4, 0.70, 0.070, [0, 0, -1], {"gain": 0.55}),
    ("bulratha", "medium", 190, 0.92, 1.5, 1.20, 0.040, [0, 4, 2, -3], {"croak": (32.0, 0.65)}),
    ("drummer", "adventurer", 140, 0.95, 0.8, 0.85, 0.110, [0, -4, 0, 3], {"croak": (26.0, 0.8), "beat": 0.24}),
    ("toad", "fighter", 85, 0.82, 0.25, 1.15, 0.090, [0, 0, -1, -3], {"croak": (21.0, 0.5), "gravel": 2.5}),
    ("mole", "rts", 115, 0.86, 0.7, 1.05, 0.035, [0, 1, -2], {"lowpass": 2400, "nasal": 700}),
    ("fennick", "kenney_m", 250, 1.15, 1.9, 0.80, 0.030, [0, 7, -5, 3, -7], {"nasal": 1900}),
    ("teeterlow", "rts", 170, 0.90, 1.2, 1.30, 0.130, [3, 1, 4, 0, -1], {"wobble": (5.5, 0.5), "nasal": 1100}),
    ("hobb", "fighter", 75, 0.76, 0.5, 1.60, 0.130, [0, -2, -3], {"lowpass": 1800}),
    ("pim", "cute", 420, 1.25, 1.2, 0.60, 0.008, [0, 2, -1, 3], {}),
    ("ottoline", "bright", 230, 1.02, 0.9, 2.10, 0.200, [0, 1, 2, 1, -1], {"lowpass": 4500}),
    ("marshal", "fighter", 210, 1.00, 1.1, 0.90, 0.030, [5, 0, 4, -2], {"nasal": 1500}),  # goose
    ("dorrit", "medium", 300, 1.05, 1.3, 0.90, 0.025, [0, 5, 1, -1], {"nasal": 1600}),  # goose
    ("wendle", "kenney_m", 180, 1.00, 0.8, 1.10, 0.040, [0, 1, 0, -2], {"wobble": (7.0, 1.2)}),  # goat
    ("tamsin", "kenney_f", 170, 0.90, 0.9, 1.05, 0.050, [0, -1, 2, -3], {"gravel": 1.6, "lowpass": 4000}),  # badger
    ("tadpole", "cute", 520, 1.45, 1.3, 0.60, 0.010, [0, 4, 1, 6], {"croak": (38.0, 0.4)}),
    ("lamplighter", "kenney_f", 460, 1.30, 1.3, 0.85, 0.020, [0, 3, 1, 4], {"wobble": (6.0, 0.3)}),  # fairy
    ("stallholder", "bright", 230, 0.95, 1.4, 1.00, 0.030, [0, 3, -1, 2], {"croak": (30.0, 0.5)}),  # frog
    ("sign painter", "kenney_m", 110, 0.85, 0.5, 1.10, 0.070, [0, 0, -2], {"croak": (21.0, 0.45)}),  # toad
    ("squirrel", "bright", 450, 1.35, 1.2, 0.55, 0.008, [0, 2, 4, 1, -2], {}),  # the post-runner
    ("villager", "kenney_f", 260, 1.05, 1.0, 1.00, 0.030, [0, 2, -1], {}),
    ("fenwick", "rts", 290, 1.20, 0.6, 0.75, 0.030, [0, 0, 2, -1], {"nasal": 2400, "croak": (55.0, 0.35)}),  # beetle
    ("barnaby", "kenney_m", 105, 0.84, 1.6, 1.55, 0.110, [0, 6, -4, 1, -5], {"gravel": 1.8, "nasal": 800}),  # donkey
    ("tuppence", "cute", 340, 1.18, 1.3, 0.75, 0.020, [0, 3, -2, 4], {"croak": (34.0, 0.55), "gain": 0.6}),  # frog
    ("vesper", "medium", 560, 1.38, 1.1, 0.65, 0.060, [0, 5, -2, 7], {"lowpass": 6500, "wobble": (11.0, 0.4), "gain": 0.6}),  # bat
    ("gideon", "rts", 145, 0.94, 0.9, 1.20, 0.060, [0, 1, -1, -3], {"wobble": (6.5, 1.3)}),  # goat, older and deeper than Wendle
]

# Speakers with no voice of their own. Anyone in neither list (Pip) stays silent.
ALIASES = {name: "villager" for name in ("walker", "neighbour", "shopper", "seller", "sitter", "visitor")}
# The minigame hosts nobody has named (lines/minigame_hosts.txt) borrow from one of their own kind
ALIASES |= {"frog": "drummer", "badger": "tamsin", "market badger": "tamsin", "beetle": "fenwick", "donkey": "barnaby", "snail": "hobb"}
# and so do the keepers of the walk-in rooms (lines/rooms.txt)
ALIASES |= {"moth": "ottoline", "hedgehog": "dorrit", "newt": "fenwick", "owl": "teeterlow", "otter": "barnaby", "goat": "wendle", "ox": "hobb"}
# and the storyteller on the soap box (lines/nanny_thrupp.txt)
ALIASES |= {"nanny thrupp": "bulratha"}
# and the post box (lines/pokes.txt)
ALIASES |= {"post box": "teeterlow"}
# and the people of The Divide (lines/divide.txt)
ALIASES |= {"archduke": "marshal", "duchess": "tamsin", "tolliver": "teeterlow", "tansley": "wendle", "pobble": "ottoline", "dilly": "barnaby", "orrin": "toad", "maudie": "dorrit"}
ALIASES |= {"nettle": "tuppence", "plashett": "fenwick", "captain oakes": "hobb", "pell": "squirrel", "cuthbert": "drummer", "mudge": "tadpole"}
ALIASES |= {"another mudge": "tadpole", "smallest mudge": "pim", "behind the door": "villager", "behind the next door": "villager"}
ALIASES |= {"anatole": "fenwick", "odile": "dorrit", "bastien": "hobb", "mr anand": "gideon", "mrs pillai": "ottoline", "kamala": "bulratha"}

# and the people of Spawnbury's Strand (lines/strand.txt)
ALIASES |= {"pennick": "hobb", "larkin": "gideon", "twill": "tuppence", "tuffet": "ottoline", "mossop": "toad", "burridge": "bulratha", "bix": "fenwick"}

# and the people of Bell Tower Quay (lines/quay.txt)
ALIASES |= {"mr peel": "mole", "mr plumb": "teeterlow", "mrs plumb": "ottoline", "hesper": "pellicott", "mrs keel": "bulratha", "frog": "drummer", "second frog": "dorrit", "third frog": "pim", "neighbour": "villager", "second neighbour": "squirrel"}

# and the ones in trouble on both (THE-494)
ALIASES |= {"mr bunting": "fenwick", "mr wadley": "gideon", "dot": "bulratha", "mr hobday": "hobb", "captain pugh": "marshal", "small bat": "tuppence", "other pip": "tuppence"}

# and the ones in trouble in the other five districts (THE-495)
ALIASES |= {"tibbs": "fenwick", "desmond": "drummer", "mr pellow": "fennick", "mrs joist": "ottoline", "inspector grice": "pellicott", "miss treadle": "twitch", "mr bundle": "barnaby", "ern": "hobb", "stan": "mole", "mrs tidewell": "bulratha", "bartle": "teeterlow"}

# and the ones out in the wilds (THE-497)
ALIASES |= {"ted": "toad", "olive": "dorrit", "tortoise": "bulratha", "painter": "sign painter", "first snail": "hobb", "second snail": "pellicott", "somebody": "villager", "echo": "drummer"}

# and Posy Pockett of the travelling shop (lines/posy.txt)
ALIASES |= {"posy": "dorrit"}

# mood: semitones, syllable length, gap between syllables, all relative to the character
MOODS = {"neutral": (0, 1.0, 1.0), "happy": (2, 0.9, 0.8), "grumpy": (-2, 1.05, 1.2),
         "scared": (3, 0.8, 0.6), "sly": (-1, 1.15, 1.4)}
# (syllables, is a question): the game picks among these to fill a line
PHRASES = [(n, False) for n in (2, 3, 4, 5, 6, 8)] + [(n, True) for n in (2, 4, 6)]


def pieces(packs: Path, pattern: str, rng: np.random.Generator) -> list[np.ndarray]:
    """Syllable scraps of 0.1 to 0.22 s. Words of a single syllable are left out, so no scrap is a whole word."""
    out = []
    for path in sorted(packs.glob(pattern)):
        if any(w in path.stem.lower() for w in NOISY):
            continue
        snd = load(path)
        units = syllables(snd)
        per_phrase: dict[int, int] = {}
        for u in units:
            per_phrase[u["phrase"]] = per_phrase.get(u["phrase"], 0) + 1
        sr = int(snd.sampling_frequency)
        for u in units:
            if per_phrase[u["phrase"]] < 2 or u["f0"] <= 0:
                continue
            length = min(u["e"] - u["s"], 0.22)
            if length < 0.1:
                continue
            mid = (u["s"] + u["e"]) / 2
            clip = snd.values[0][max(0, int((mid - length / 2) * sr)):int((mid + length / 2) * sr)]
            rms = np.sqrt(np.mean(clip ** 2))
            if rms > 0.01:
                out.append(clip * (0.12 / rms))
    rng.shuffle(out)
    return out


def edges(x: np.ndarray, seconds: float = 0.018) -> np.ndarray:
    n = min(int(SR * seconds), len(x) // 2)
    ramp = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    x = x.copy()
    x[:n] *= ramp
    x[-n:] *= ramp[::-1]
    return x


def syllable(clip: np.ndarray, f0: float, formant: float, rng_: float, dur: float) -> np.ndarray:
    snd = parselmouth.Sound(clip, sampling_frequency=SR)
    out = call(snd, "Change gender", 75, 700, formant, f0, rng_, dur)
    return edges(np.nan_to_num(out.values[0]))


def timbre(y: np.ndarray, fx: dict) -> np.ndarray:
    t = np.arange(len(y)) / SR
    if "wobble" in fx:  # pitch shiver: read the sound through a swaying delay
        rate, semis = fx["wobble"]
        depth = (2 ** (semis / 12) - 1) / (2 * np.pi * rate)
        y = np.interp(t + depth * np.sin(2 * np.pi * rate * t), t, y)
    if "croak" in fx:  # throat flutter
        rate, depth = fx["croak"]
        y = y * (1 - depth * (0.5 + 0.5 * np.sin(2 * np.pi * rate * t)) ** 2)
    if "gravel" in fx:
        peak = np.abs(y).max() + 1e-9
        y = np.tanh(fx["gravel"] * y / peak) * peak
    if "nasal" in fx:
        f = fx["nasal"]
        y = y + 1.2 * sosfilt(butter(2, [f * 0.8, f * 1.25], "bandpass", fs=SR, output="sos"), y)
    if "lowpass" in fx:
        y = sosfilt(butter(4, fx["lowpass"], "lowpass", fs=SR, output="sos"), y)
    return y


def phrase(bank, used, count, question, f0, formant, rng_, dur, gap, tune, fx, rng) -> np.ndarray:
    out = []
    end = 5 if question else -4
    for k in range(count):
        step = tune[(used + k) % len(tune)] + (end if k == count - 1 else 0) + rng.uniform(-0.6, 0.6)
        length = dur * rng.uniform(0.9, 1.1)
        for skip in range(len(bank)):  # Praat can't re-pitch some scraps (too short or breathy): try the next
            try:
                s = syllable(bank[(used + k + skip) % len(bank)], f0 * 2 ** (step / 12), formant, rng_, length)
                break
            except parselmouth.PraatError:
                continue
        else:
            raise SystemExit("no scrap in this source can be re-pitched")
        if "beat" in fx:  # every syllable lands on a drum beat
            slot = int(SR * fx["beat"])
            out.append(np.pad(edges(s[:slot]), (0, max(0, slot - len(s)))))
        else:
            out += [s, np.zeros(int(SR * gap * rng.uniform(0.7, 1.3)) if k < count - 1 else 0)]
    return timbre(np.concatenate(out + [np.zeros(int(SR * 0.06))]), fx)


def main() -> None:
    packs, out, only = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:]
    scraps: dict[str, list[np.ndarray]] = {}
    for n, (name, source, f0, formant, rng_, dur, gap, tune, fx) in enumerate(CAST):
        if only and name not in only:
            continue
        if name in VOICES:
            continue
        rng = np.random.default_rng(n + 1)
        if source not in scraps:
            scraps[source] = pieces(packs, SOURCES[source], np.random.default_rng(list(SOURCES).index(source)))
            print(source, len(scraps[source]), "scraps")
        bank = list(scraps[source])
        rng.shuffle(bank)
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        for mood, (semis, length, space) in MOODS.items():
            parts, units, at, used = [], [], 0.0, 0
            for count, question in PHRASES:
                y = phrase(bank, used, count, question, f0 * 2 ** (semis / 12), formant, rng_, dur * length,
                           gap * space, tune, fx, rng)
                used += count
                units.append({"s": at, "e": at + len(y) / SR, "question": question})
                parts += [y, np.zeros(int(SR * 0.1))]
                at += len(y) / SR + 0.1
            y = np.concatenate(parts)
            y = y / (np.abs(y).max() + 1e-9)
            index = write_bank(parselmouth.Sound(y, sampling_frequency=SR), units, folder / f"{mood}.ogg",
                               gap=0.3, fade=0.01)
            if fx.get("gain", 1.0) != 1.0:  # write_bank normalises, so a quiet voice is turned down afterwards
                quiet = folder / "quiet.ogg"
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(folder / f"{mood}.ogg"), "-af",
                                f"volume={fx['gain']}", "-c:a", "libvorbis", "-q:a", "4", str(quiet)], check=True)
                quiet.replace(folder / f"{mood}.ogg")
            (folder / f"{mood}.json").write_text(json.dumps({"kind": "phrases", "units": index}, indent=0))
        print(name)

    if only:
        presets = json.loads((out / "presets.json").read_text())
        presets["characters"] |= {name: {"rate": 1.0, "mood": "neutral"} for name in only}
        (out / "presets.json").write_text(json.dumps(presets, indent=2) + "\n")
        return
    # names given a voice straight in the file keep it: a full run used to leave 27 people mute (2027-01-02)
    was = json.loads((out / "presets.json").read_text()).get("aliases", {}) if (out / "presets.json").exists() else {}
    presets = {"_how": "Written by tools/voice/pack_voices.py (change the cast there). rate: speaking speed in game. "
                       "mood: the bank used when a line gives none.",
               "characters": {n: {"rate": 1.0, "mood": "neutral"} for n in dict.fromkeys([c[0] for c in CAST] + list(VOICES))},
               "_aliases_how": "Speaker names that borrow a voice above (scripts/babble.gd voice_of).",
               "aliases": was | ALIASES}
    (out / "presets.json").write_text(json.dumps(presets, indent=2) + "\n")


if __name__ == "__main__":
    main()
