"""Sample voices for the cast, made from free CC0 packs: chopped into syllables, shuffled, then treated
per species (pitch, formant, cadence, timbre). For choosing by ear; the game doesn't load any of this.

    python -I tools/voice/pack_samples.py <folder of unzipped packs> <out folder>

The packs and where they come from are in docs/audio/voice-packs.md.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
import parselmouth
import soundfile as sf
from parselmouth.praat import call
from scipy.signal import butter, sosfilt

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_banks import load, syllables  # noqa: E402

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
    # name, source, f0, formant, range, dur, gap, tune, timbre
    ("pip", "adventurer", 330, 1.30, 1.4, 0.90, 0.015, [0, 3, 1, 5, 2], {}),
    ("firefly", "kenney_f", 390, 1.28, 0.9, 1.00, 0.050, [0, -1, 1, -2], {"lowpass": 7000}),
    ("mistle_fairy", "cute", 500, 1.35, 1.5, 0.80, 0.010, [0, 2, 4, 2, 5], {"wobble": (9.0, 0.6)}),
    ("nutley_squirrel", "kenney_m", 280, 1.30, 1.6, 1.10, 0.040, [2, 4, 5, 2, -2], {}),
    ("pellicott_squirrel", "bright", 370, 1.30, 0.8, 0.65, 0.012, [0, 0, 3, -2], {}),
    ("twitch_squirrel", "medium", 430, 1.40, 0.4, 0.70, 0.070, [0, 0, -1], {"gain": 0.55}),
    ("bulratha_frog", "medium", 190, 0.92, 1.5, 1.20, 0.040, [0, 4, 2, -3], {"croak": (32.0, 0.65)}),
    ("drummer_frog", "adventurer", 140, 0.95, 0.8, 0.85, 0.110, [0, -4, 0, 3], {"croak": (26.0, 0.8), "beat": 0.24}),
    ("toad", "fighter", 85, 0.82, 0.25, 1.15, 0.090, [0, 0, -1, -3], {"croak": (21.0, 0.5), "gravel": 2.5}),
    ("mole", "rts", 115, 0.86, 0.7, 1.05, 0.035, [0, 1, -2], {"lowpass": 2400, "nasal": 700}),
    ("fennick_kingfisher", "kenney_m", 250, 1.15, 1.9, 0.80, 0.030, [0, 7, -5, 3, -7], {"nasal": 1900}),
    ("teeterlow_heron", "rts", 170, 0.90, 1.2, 1.30, 0.130, [3, 1, 4, 0, -1], {"wobble": (5.5, 0.5), "nasal": 1100}),
    ("hobb_ox", "fighter", 75, 0.76, 0.5, 1.60, 0.130, [0, -2, -3], {"lowpass": 1800}),
    ("pim_rabbit", "cute", 420, 1.25, 1.2, 0.60, 0.008, [0, 2, -1, 3], {}),
    ("ottoline_snail", "bright", 230, 1.02, 0.9, 2.10, 0.200, [0, 1, 2, 1, -1], {"lowpass": 4500}),
]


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


def speak(bank: list[np.ndarray], f0, formant, rng_, dur, gap, tune, fx, rng) -> np.ndarray:
    out, used = [np.zeros(int(SR * 0.1))], 0
    for count, end in ((5, -1), (3, 4), (6, -6)):  # a statement, a question, a closing fall
        for k in range(count):
            step = tune[used % len(tune)] + (end if k == count - 1 else 0) + rng.uniform(-0.6, 0.6)
            s = syllable(bank[used % len(bank)], f0 * 2 ** (step / 12), formant, rng_, dur * rng.uniform(0.9, 1.1))
            used += 1
            if "beat" in fx:  # every syllable lands on a drum beat
                slot = int(SR * fx["beat"])
                s = np.pad(edges(s[:slot]), (0, max(0, slot - len(s))))
                out.append(s)
            else:
                out += [s, np.zeros(int(SR * gap * rng.uniform(0.7, 1.3)))]
        out.append(np.zeros(int(SR * (0.22 + gap))))
    y = timbre(np.concatenate(out), fx)
    return y / (np.abs(y).max() + 1e-9) * 0.89 * fx.get("gain", 1.0)


def main() -> None:
    packs, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    banks: dict[str, list[np.ndarray]] = {}
    reel = []
    for n, (name, source, *how) in enumerate(CAST, 1):
        rng = np.random.default_rng(n)
        if source not in banks:
            banks[source] = pieces(packs, SOURCES[source], np.random.default_rng(len(banks)))
            print(source, len(banks[source]), "scraps")
        bank = list(banks[source])
        rng.shuffle(bank)
        y = speak(bank, *how, rng)
        wav = out / f"{n:02d}_{name}.wav"
        sf.write(wav, y, SR)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-q:a", "3",
                        str(wav.with_suffix(".mp3"))], check=True)
        wav.unlink()
        reel += [y, np.zeros(int(SR * 1.2))]
        print(f"{n:02d} {name}: {len(y) / SR:.1f} s")
    sf.write(out / "reel.wav", np.concatenate(reel), SR)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(out / "reel.wav"), "-q:a", "3",
                    str(out / "00_all_in_order.mp3")], check=True)
    (out / "reel.wav").unlink()


if __name__ == "__main__":
    main()
