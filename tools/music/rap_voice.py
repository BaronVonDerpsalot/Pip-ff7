"""Cuts Pip's rapping voice out of his own recordings (assets/audio/pip/, the user's takes): one syllable each, bent on to a note, so
that he can rap in tune (THE-310). Only the pitch is moved, not the size of his voice, so high notes don't squeak.

    pip install praat-parselmouth numpy
    python3 tools/music/rap_voice.py assets/music/rap/voice

Writes <syllable>_<note>.ogg, the note in semitones above middle C. The game plays the nearest note and stretches the rest
(scripts/rap/rap_voice.gd has the same list of notes). Run it again if the takes change; the cuts are in seconds.
"""
import os
import subprocess
import sys

import numpy as np
import parselmouth
from parselmouth.praat import call

TAKES = "assets/audio/pip"
RATE = 44100
NOTES = [2, 7, 12]
CUTS = {
    "hoy": ("hoi_short_2", .02, .44),
    "hel": ("hello_l1_1", .08, .27),
    "lo": ("hello_l1_1", .29, .55),
    "hi": ("hello_hi_1", .13, .34),
    "ya": ("hello_hi_1", .37, .63),
    "pip": ("pip_name_1", .05, .37),
    "oh": ("react_oh_2", .08, .44),
    "no": ("react_no_3", .07, .44),
    "yes": ("react_yes_3", .38, .80),
    "sor": ("react_sorry_3", .15, .37),
    "ree": ("react_sorry_3", .39, .73),
    "uh": ("react_uhoh_3", .02, .26),
    "ohh": ("react_uhoh_3", .33, .70),
    "yay": ("react_yay_3", .15, .50),
}


def bent(sound, note):
    """The syllable on a note: he slides up to it, sits on it, and lets it drop as he lets go."""
    change = call(sound, "To Manipulation", .005, 150, 900)
    tier = call(change, "Extract pitch tier")
    n = int(call(tier, "Get number of points"))
    if n == 0:
        raise SystemExit("nothing sung in this cut")
    first, last = (call(tier, "Get time from index", i) for i in (1, n))
    call(tier, "Remove points between", 0, sound.duration)
    hz = 261.63 * 2 ** (note / 12)
    for at, off in [(first, -3), (min(first + .06, last), 0), (max(last - .07, first + .061), 0), (max(last, first + .07), -2.5)]:
        call(tier, "Add point", at, hz * 2 ** (off / 12))
    call([change, tier], "Replace pitch tier")
    return call(change, "Get resynthesis (overlap-add)").values[0]


def main(out):
    os.makedirs(out, exist_ok=True)
    for name, (take, start, end) in CUTS.items():
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f"{TAKES}/{take}.ogg", "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"],
                             check=True, capture_output=True).stdout
        x = np.frombuffer(raw, np.int16)[int(start * RATE):int(end * RATE)] / 32768
        for note in NOTES:
            y = bent(parselmouth.Sound(x, RATE), note)
            y = y * np.minimum(np.arange(len(y)) / (.006 * RATE), 1) * np.minimum((len(y) - np.arange(len(y))) / (.05 * RATE), 1)
            y = np.tanh(y / np.sqrt(np.mean(y ** 2)) * .2)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                            "-q:a", "4", f"{out}/{name}_{note}.ogg"], input=np.round(y * 32000).astype("<i2").tobytes(), check=True)
        heard = parselmouth.Sound(y, RATE).to_pitch_ac(pitch_floor=150, pitch_ceiling=900).selected_array["frequency"]
        print(f"{name:4} {len(y) / RATE:.2f} s, wanted {261.63 * 2 ** (note / 12):.0f} Hz, got {np.median(heard[heard > 0]) if (heard > 0).any() else 0:.0f}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/music/rap/voice")
