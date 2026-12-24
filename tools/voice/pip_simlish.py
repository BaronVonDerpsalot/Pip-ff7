"""Makes Pip's gibberish voice (assets/voice/pip/neutral.ogg + .json) out of the user's own studio takes.

    python tools/voice/pip_simlish.py [studio folder] [out folder]     (needs numpy, praat-parselmouth and ffmpeg)

His talking takes are cut into syllables, shuffled into made-up words, and each syllable is nudged (PSOLA) onto a
sentence tune so it sounds like one person chatting, not a pile of clips. Babble plays the result as whole phrases.
A line already in the game (assets/audio/pip, hello_snap) is used when the studio folder hasn't got it.
THE REPO IS PUBLIC: the user has agreed to his takes going in (2026-12-24).
"""
import json
import random
import sys
from pathlib import Path

import numpy as np
import parselmouth
from parselmouth.praat import call

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parent / "studio"))
from build_banks import syllables, write_bank  # noqa: E402
from use_takes import PIP, REPO, SNAP, clean, load  # noqa: E402

SR = 48000
# Talking, not shouting, grunting or singing.
WAV_LINES = ["game_count", "game_go", "game_ready", "open_who", "open_waking", "fart_warn", "fight_win", "fight_run",
             "fight_down", "food_icecream", "move_tiptoe", "react_okay", "react_wow", "react_huh", "react_eh",
             "react_hmm"]
GAME_LINES = ["hello_l1", "hello_l2", "hello_hi", "pip_name", "pip_mynameis", "hoi_short"]
PHRASES = 72
BASE_UP = 1.0  # semitones above the middle of his own talking voice
LOUD = -19.0   # dB RMS per syllable, near the rest of the cast


def takes(studio: Path) -> list[np.ndarray]:
    out = []
    for line in WAV_LINES + GAME_LINES:
        files = sorted((studio / line).glob("*.wav")) if (studio / line).is_dir() else []
        if not files:
            files = sorted(PIP.glob(f"{line}_[0-9]*.ogg"))
        out += [f for f in files]
    out += sorted(f for f in SNAP.glob("*.ogg") if not f.stem.startswith("bellow"))
    done = []
    for f in out:
        try:
            done.append(clean(load(f), -18.0))
        except ValueError:
            pass
    return done


def cut(audio: list[np.ndarray]) -> list[dict]:
    found = []
    for x in audio:
        snd = parselmouth.Sound(x, sampling_frequency=SR)
        for u in syllables(snd):
            s, e = max(0.0, u["s"]), min(snd.duration, u["e"])
            if not (0.09 <= e - s <= 0.36) or u["f0"] <= 0:
                continue
            clip = x[int(s * SR):int(e * SR)].copy()
            rms = np.sqrt(np.mean(clip ** 2))
            if rms < 10 ** (-38 / 20):
                continue
            clip *= min(10 ** (LOUD / 20) / rms, 6.0)
            found.append({"x": np.clip(clip, -0.95, 0.95), "f0": u["f0"]})
    return found


def tune(clip: np.ndarray, f0: float, target: float) -> np.ndarray:
    """The syllable moved to `target` Hz, no more than 6 semitones, keeping its own wobble."""
    ratio = float(np.clip(target / f0, 2 ** (-6 / 12), 2 ** (6 / 12)))
    snd = parselmouth.Sound(clip, sampling_frequency=SR)
    man = call(snd, "To Manipulation", 0.01, 75, 700)
    tier = call(man, "Extract pitch tier")
    if call(tier, "Get number of points") == 0:
        return clip
    call(tier, "Multiply frequencies", 0, snd.duration, ratio)
    call([tier, man], "Replace pitch tier")
    return call(man, "Get resynthesis (overlap-add)").values[0]


def join(out: np.ndarray, clip: np.ndarray, overlap: float) -> np.ndarray:
    n = min(int(overlap * SR), len(out), len(clip))
    ramp = np.sin(np.linspace(0, np.pi / 2, n)) ** 2
    clip = clip.copy()
    clip[:n] *= ramp
    out = out.copy()
    out[len(out) - n:] *= ramp[::-1]
    out[len(out) - n:] += clip[:n]
    return np.concatenate([out, clip[n:]])


def phrase(bag: list, units: list[dict], count: int, question: bool, base: float) -> np.ndarray:
    """`count` syllables as words of one to three, on a tune that falls, or lifts at the end for a question."""
    out = np.zeros(int(SR * 0.01))
    in_word, word = 0, random.randint(1, 3)
    lift = random.uniform(-1.0, 2.0)
    for i in range(count):
        if not bag:
            bag += random.sample(units, len(units))  # every syllable gets a turn before any comes round again
        u = bag.pop()
        at = i / max(1, count - 1)
        st = lift + 3.0 - 5.0 * at + random.uniform(-2.0, 2.0) + (2.0 if in_word == 0 else 0.0)
        if question and i >= count - 2:
            st = lift + (3.0 if i == count - 2 else 7.0)
        clip = tune(u["x"], u["f0"], base * 2 ** (st / 12))
        edge = min(len(clip) // 4, SR // 100)
        clip = clip.copy()
        clip[:edge] *= np.linspace(0, 1, edge)
        clip[-edge:] *= np.linspace(1, 0, edge)
        if in_word == word:
            out = np.concatenate([out, np.zeros(int(SR * random.uniform(0.03, 0.08)))])
            in_word, word = 0, random.randint(1, 3)
        out = join(out, clip, 0.03 if in_word else 0.008)
        in_word += 1
    return out


def main() -> None:
    studio = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO.parent / "kept-assets/voice/studio"
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else REPO / "assets/voice/pip"
    random.seed(7)
    units = cut(takes(studio))
    base = float(np.median([u["f0"] for u in units])) * 2 ** (BASE_UP / 12)
    # A shout or a squeak pulled that far would sound broken: keep what's within reach of his talking voice.
    units = [u for u in units if abs(12 * np.log2(u["f0"] / base)) <= 8]
    print(f"{len(units)} syllables, around {base:.0f} Hz")
    bag: list = []
    pieces, index, at = [], [], 0.0
    for n in range(PHRASES):
        question = n % 4 == 3
        count = [2, 3, 4, 5, 6, 8, 10, 12][(n // 4 + n) % 8]
        y = phrase(bag, units, count, question, base)
        index.append({"s": at, "e": at + len(y) / SR, "text": "", "question": question})
        pieces += [y, np.zeros(int(SR * 0.3))]
        at += len(y) / SR + 0.3
    joined = parselmouth.Sound(np.concatenate(pieces), sampling_frequency=SR)
    out.mkdir(parents=True, exist_ok=True)
    index = write_bank(joined, index, out / "neutral.ogg", gap=0.3, fade=0.008)
    (out / "neutral.json").write_text(json.dumps({"kind": "phrases", "units": index}, indent=0) + "\n")
    lengths = [u["e"] - u["s"] for u in index]
    print(f"{len(index)} phrases, {min(lengths):.2f} to {max(lengths):.2f} s")


if __name__ == "__main__":
    main()
