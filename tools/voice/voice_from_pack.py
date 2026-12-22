"""Chop a folder of spoken clips into syllable-sized units, shuffle them until no word survives, and run the
ethereal effects of ethereal_samples.py on the result. Not used by the game.
Run: python3 tools/voice/voice_from_pack.py <folder of wavs> <out dir>   (needs numpy and ffmpeg)"""
import glob, os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ethereal_samples as E

SR = E.SR


def clip(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def units_of(x: np.ndarray, lo=0.09, hi=0.26) -> list:
    """Split at the quiet dips of the loudness envelope: roughly one syllable each."""
    hop = int(0.01 * SR)
    n = len(x) // hop
    env = np.sqrt(np.convolve(x[:n * hop].reshape(n, hop).__pow__(2).mean(1), np.ones(3) / 3, "same"))
    peak = env.max() or 1.0
    cuts = [0]
    for i in range(2, n - 2):
        if env[i] < 0.28 * peak and env[i] <= env[i - 1] and env[i] <= env[i + 1] and i - cuts[-1] >= 9:
            cuts.append(i)
    cuts.append(n)
    out = []
    for a, b in zip(cuts, cuts[1:]):
        seg = x[a * hop:b * hop]
        if lo * SR <= len(seg) <= hi * SR * 1.6 and np.abs(seg).max() > 0.12 * np.abs(x).max():
            out.append(seg[:int(hi * SR)])
    return out


def phrase(units: list, rng: np.random.Generator, n=7) -> np.ndarray:
    out = []
    for i in rng.choice(len(units), n, replace=False):
        seg = units[i].copy()
        f = min(len(seg) // 3, int(0.025 * SR))
        seg[:f] *= np.linspace(0, 1, f)
        seg[-f:] *= np.linspace(1, 0, f)
        out.append(seg)
        out.append(np.zeros(int(rng.uniform(0.01, 0.06) * SR), dtype=np.float32))
    d = np.concatenate(out)
    return d / np.abs(d).max()


if __name__ == "__main__":
    src, out = sys.argv[1], sys.argv[2]
    units = []
    for f in sorted(glob.glob(src + "/**/*.wav", recursive=True)):
        if "/noises/" in f:
            continue
        units += units_of(clip(f))
    print(len(units), "units")
    d = phrase(units, np.random.default_rng(5))
    E.save(out + "/pack_dry_for_comparison.wav", E.stereo(d, d))
    E.save(out + "/pack_A_soft_preverb.wav", E.make(d, 0.9, 0.5, [], 0.0, 0.3))
    E.save(out + "/pack_B_ethereal_echo.wav", E.make(d, 1.8, 0.8, [0.33, 0.66], 0.0, 0.5))
    E.save(out + "/pack_C_otherworld_shimmer.wav", E.make(d * 0.9, 2.6, 0.9, [0.4, 0.8], 0.45, 0.7))
    # blends of B and C (the user's pick, 21 Dec): one leaning to B, one to C
    E.save(out + "/pack_BC_lean_B.wav", E.make(d * 0.95, 2.1, 0.85, [0.36, 0.72], 0.2, 0.6))
    E.save(out + "/pack_BC_lean_C.wav", E.make(d * 0.92, 2.4, 0.9, [0.38, 0.76], 0.35, 0.65))
