"""Cuts Pip's short farts, assets/audio/pip/fart_N.ogg, from CC0 Freesound recordings (docs/audio/sources.md).

    python3 -I tools/audio/make_farts.py <folder of <id>.mp3 previews>    (needs numpy and ffmpeg)

To bin a take, delete its line and run again: the rest renumber.
"""
import glob
import os
import subprocess
import sys

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "pip")
# (Freesound id, start s, end s)
TAKES = [
    ("113763", 0.07, 0.62),
    ("117606", 1.08, 1.32),
    ("145103", 0.05, 0.27),
    ("163386", 0.03, 0.64),
    ("202528", 0.76, 1.18),
    ("202528", 3.2, 3.95),
    ("202528", 15.38, 15.9),
    ("202528", 18.55, 19.23),
    ("249583", 0.0, 0.21),
    ("266450", 0.06, 0.4),
    ("316978", 0.13, 0.4),
    ("329121", 7.73, 8.38),
    ("329121", 1.0, 1.21),
    ("329121", 3.24, 4.08),
    ("329121", 0.24, 0.61),
    ("448212", 1.01, 1.9),
    ("518700", 0.06, 0.32),
    ("527518", 0.0, 0.41),
    ("536002", 0.54, 0.9),
    ("536003", 0.14, 0.5),
    ("536004", 0.05, 0.86),
    ("556505", 0.64, 0.93),
    ("556505", 2.18, 2.4),
    ("556505", 3.65, 4.03),
    ("556505", 5.27, 5.56),
    ("556506", 3.32, 3.64),
    ("556506", 1.76, 1.95),
    ("556506", 2.49, 2.76),
    ("556506", 0.28, 0.48),
    ("558128", 0.29, 1.67),
    ("558130", 0.38, 0.59),
    ("558131", 0.28, 0.66),
    ("558132", 0.11, 0.41),
    ("558133", 0.27, 0.98),
    ("558134", 0.31, 1.06),
    ("558148", 0.41, 1.4),
    ("558149", 0.2, 1.31),
    ("558473", 0.97, 1.48),
    ("558474", 0.26, 0.53),
    ("558475", 1.14, 1.72),
    ("558476", 1.0, 1.84),
    ("561534", 0.48, 1.07),
    ("561535", 0.49, 1.02),
    ("565746", 0.28, 1.01),
    ("610067", 0.63, 0.96),
    ("640804", 0.42, 0.61),
    ("640804", 0.02, 0.21),
    ("645339", 0.0, 0.54),
    ("663636", 1.95, 2.16),
    ("663636", 2.57, 2.8),
    ("663636", 0.16, 0.42),
    ("663636", 0.95, 1.69),
    ("674263", 0.09, 0.29),
    ("674263", 0.56, 0.76),
    ("677225", 0.03, 0.39),
    ("686223", 0.05, 0.43),
    ("686223", 1.88, 2.16),
    ("686223", 0.71, 0.96),
    ("686335", 0.32, 1.14),
    ("686335", 1.73, 2.07),
    ("686335", 3.39, 3.7),
    ("689997", 0.28, 1.09),
    ("689997", 2.41, 2.79),
    ("700783", 0.05, 0.34),
    ("701138", 0.01, 0.31),
    ("710466", 0.63, 1.45),
    ("710466", 0.12, 0.33),
    ("712681", 0.0, 0.28),
    ("732936", 0.96, 1.71),
    ("732936", 1.94, 2.6),
    ("737546", 0.0, 0.28),
    ("746292", 0.36, 0.62),
    ("746292", 3.1, 3.33),
    ("759075", 0.03, 0.37),
    ("777448", 1.45, 1.87),
    ("777448", 0.63, 1.33),
    ("777448", 2.55, 3.02),
    ("777448", 2.06, 2.34),
    ("784277", 0.17, 0.83),
    ("864777", 0.27, 0.61),
    ("874487", 0.0, 0.2),
    ("883840", 0.43, 0.7),
    ("94989", 0.3, 1.24),
]


def decode(path: str, start: float, end: float) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-protocol_whitelist", "file,pipe", "-f", "mp3", "-i", path,
                          "-ac", "1", "-ar", str(RATE), "-af", "highpass=f=45", "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)[int(start * RATE):int(end * RATE)].astype(np.float64)


def level(x: np.ndarray) -> np.ndarray:
    """Every take about as loud as the next: the loudest tenth at -11 dB, peaks under -1 dB."""
    hop = RATE // 100
    rms = np.sqrt((x[: x.size // hop * hop].reshape(-1, hop) ** 2).mean(1))
    gain = 10 ** (-11 / 20) / max(np.sort(rms)[-max(rms.size // 10, 1):].mean(), 1e-6)
    x = x * gain
    # a soft knee instead of turning the whole take down for one spike
    knee = 0.7
    loud = np.abs(x) > knee
    x[loud] = np.sign(x[loud]) * (knee + 0.19 * np.tanh((np.abs(x[loud]) - knee) / 0.19))
    fade_in, fade_out = RATE // 200, RATE // 25
    x[:fade_in] *= np.linspace(0, 1, fade_in)
    x[-fade_out:] *= np.linspace(1, 0, fade_out)
    return x


def main() -> None:
    sources = sys.argv[1]
    for old in glob.glob(os.path.join(OUT, "fart_[0-9]*.ogg")):
        os.remove(old)
        if len(TAKES) < int(os.path.basename(old)[5:-4]) and os.path.exists(old + ".import"):
            os.remove(old + ".import")
    for n, (sound, start, end) in enumerate(TAKES, 1):
        x = level(decode(os.path.join(sources, sound + ".mp3"), start, end))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact",
                        os.path.join(OUT, "fart_%d.ogg" % n)], input=x.astype(np.float32).tobytes(), check=True)
    print("wrote", len(TAKES), "farts")


if __name__ == "__main__":
    main()
