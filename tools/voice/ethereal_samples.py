"""Three test samples of an 'ethereal babble' voice: game babble units + preverb (reverse reverb), echo and shimmer.
Run: python3 tools/voice/ethereal_samples.py <bank dir> <out dir>   (needs numpy and ffmpeg). Not used by the game."""
import json, subprocess, sys, wave
import numpy as np

SR = 32000
rng = np.random.default_rng(7)


def load(bank: str) -> tuple[np.ndarray, list]:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", bank + ".ogg", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32), json.load(open(bank + ".json"))["units"]


def phrase(x: np.ndarray, units: list, n: int = 7) -> np.ndarray:
    pick = [u for u in units if 0.12 < u["e"] - u["s"] < 0.45]
    out = []
    for i in rng.choice(len(pick), n, replace=False):
        u = pick[i]
        seg = x[int(u["s"] * SR):int(u["e"] * SR)].copy()
        f = min(len(seg) // 4, int(0.03 * SR))
        seg[:f] *= np.linspace(0, 1, f)
        seg[-f:] *= np.linspace(1, 0, f)
        out.append(seg)
        out.append(np.zeros(int(rng.uniform(0.02, 0.09) * SR), dtype=np.float32))
    return np.concatenate(out)


def ir(t60: float, seed: int, bright: float = 0.5) -> np.ndarray:
    r = np.random.default_rng(seed)
    n = int(t60 * 1.2 * SR)
    t = np.arange(n) / SR
    h = r.standard_normal(n) * 10 ** (-3 * t / t60)
    for _ in range(int(6 * (1 - bright)) + 1):  # cheap low-pass: smoother, darker tail
        h = (h + np.roll(h, 1)) / 2
    h[:int(0.015 * SR)] *= np.linspace(0, 1, int(0.015 * SR))
    return h / np.sqrt(np.sum(h ** 2))


def conv(x: np.ndarray, h: np.ndarray) -> np.ndarray:
    n = len(x) + len(h) - 1
    m = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:n]


def preverb(x: np.ndarray, t60: float, seed: int) -> np.ndarray:
    """Reverse, reverb, reverse back: a smeared swell leads into each word."""
    return conv(x[::-1], ir(t60, seed))[::-1]


def echo(x: np.ndarray, taps: list, fb: float) -> np.ndarray:
    out = np.zeros(len(x) + int(sum(taps) * 3 * SR))
    out[:len(x)] += x
    for k, d in enumerate(taps, 1):
        o = int(d * SR)
        seg = x.copy()
        for _ in range(2):
            seg = (seg + np.roll(seg, 1)) / 2  # each repeat a little darker
        out[o:o + len(x)] += seg * fb ** k
    return out


def shimmer(x: np.ndarray) -> np.ndarray:
    return np.interp(np.arange(0, len(x) - 1, 2.0), np.arange(len(x)), x)  # octave up


def mix(*parts: tuple) -> np.ndarray:
    n = max(len(p) + o for p, o, _ in parts)
    out = np.zeros(n)
    for p, o, g in parts:
        out[o:o + len(p)] += p * g
    return out


def stereo(left: np.ndarray, right: np.ndarray) -> np.ndarray:
    n = max(len(left), len(right))
    s = np.zeros((n, 2))
    s[:len(left), 0], s[:len(right), 1] = left, right
    return s / (np.abs(s).max() * 1.05)


def save(path: str, s: np.ndarray) -> None:
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((s * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-b:a", "96k", path[:-4] + ".mp3"], check=True)


def make(d: np.ndarray, t60: float, pre_gain: float, taps: list, shim: float, tail: float) -> np.ndarray:
    lanes = []
    for seed in (11, 12):  # two decorrelated reverbs = left and right
        pre = preverb(d, t60, seed)
        pad = len(pre) - len(d)
        wet = conv(d, ir(t60 * 0.8, seed + 5)) * tail
        parts = [(pre, 0, pre_gain), (d, pad, 1.0), (wet, pad, 0.5)]
        if shim:
            s = shimmer(d)
            parts.append((preverb(s, t60, seed + 20), 0, shim * pre_gain))
            parts.append((conv(s, ir(t60, seed + 30)), pad, shim * 0.6))
        m = mix(*parts)
        if taps:
            m = echo(m, taps, 0.5)
        lanes.append(m)
    return stereo(*lanes)


if __name__ == "__main__":
    bank, out = sys.argv[1], sys.argv[2]
    x, units = load(bank)
    d = phrase(x, units)
    d = d / np.abs(d).max()
    save(out + "/voice_A_soft_preverb.wav", make(d, 0.9, 0.5, [], 0.0, 0.3))
    save(out + "/voice_B_ethereal_echo.wav", make(d, 1.8, 0.8, [0.33, 0.66], 0.0, 0.5))
    save(out + "/voice_C_otherworld_shimmer.wav", make(d * 0.9, 2.6, 0.9, [0.4, 0.8], 0.45, 0.7))
    save(out + "/voice_dry_for_comparison.wav", stereo(d, d))
