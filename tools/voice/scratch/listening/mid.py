# Babble from the Qwen library: chunks of 1..n neighbouring syllables, jumbled, lightly treated.
import random, re, sys
from pathlib import Path
import numpy as np, soundfile as sf, parselmouth
from parselmouth.praat import call
sys.path.insert(0, "/home/user/Pip-ff7/tools/voice"); sys.path.insert(0, str(Path(__file__).parent))
from build_banks import load, syllables
from lines import L
R = Path("/home/user/bab/out"); SR = 48000
MOOD = dict(t1="happy", f1="neutral", t2="happy", f2="sad", t3="surprised", f3="sad", t4="neutral", f4="surprised", t5="happy", f5="neutral")
TREAT = {"tad": (0.94, 1.0, 1.25), "firefly": (1.18, 1.15, 1.2)}  # formant, pitch, pitch range
banks = {}
for f in sorted((R/"lib").glob("*.wav")):
    who, mood, _ = f.stem.split("_"); snd = load(f); x = snd.values[0]
    phr = {}
    for u in syllables(snd): phr.setdefault(u["phrase"], []).append(u)
    for p in phr.values(): banks.setdefault((who, mood), []).append((x, p))
def chunk(who, mood, n, rng, question):
    for _ in range(200):
        x, p = rng.choice(banks[who, mood]); k = min(rng.randint(max(1, n-1), n), len(p)); a = rng.randrange(len(p)-k+1)
        us = p[a:a+k]; y = x[int(us[0]["s"]*SR):int(us[-1]["e"]*SR)]
        if len(y) < SR*0.12 or len(y) > SR*0.75 or np.sqrt(np.mean(y**2)) < 0.01 or us[0]["f0"] <= 0: continue
        if question is not None and (us[-1]["slope"] > 0.05) != question and _ < 150: continue
        formant, pitch, rang = TREAT[who]
        try:
            s = parselmouth.Sound(y, sampling_frequency=SR)
            f0 = us[0]["f0"] * pitch * 2 ** (rng.uniform(-2, 2)/12)
            y = np.nan_to_num(call(s, "Change gender", 75, 700, formant, f0, rang, 1.0).values[0])
        except parselmouth.PraatError: continue
        y = y * (0.11/np.sqrt(np.mean(y**2)))
        m = int(SR*0.015); r = np.linspace(0, 1, m); y[:m] *= r; y[-m:] *= r[::-1]
        return y
    raise SystemExit("no chunk")
for name, size in (("mid_a", 4), ("mid_b", 2)):
    (R/name).mkdir(exist_ok=True)
    for i, who, text, _ in L:
        rng = random.Random(hash(i) % 997 if False else sum(map(ord, i)) + size); out = []
        for clause, end in re.findall(r"([^,.!?;:—…]+)([,.!?;:—…]*)", text):
            left = sum(c.isalnum() for c in clause) * 0.068
            if left == 0: continue
            while left > 0.08:
                last = left < 0.45
                y = chunk(who, MOOD[i], size, rng, end.startswith("?") if last else None)
                out.append(y); left -= len(y)/SR
                if not last: out.append(np.zeros(int(SR*rng.uniform(0.0, 0.05))))
            out.append(np.zeros(int(SR*(0.13 if end[:1] == "," else 0.26))))
        y = np.concatenate(out); sf.write(R/name/f"{i}.wav", y/max(1, np.abs(y).max()/0.95), SR)
    print(name, "ok")
