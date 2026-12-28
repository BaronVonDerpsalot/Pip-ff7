# Babble from one cloned voice per character: each chunk used once, pitch held near the voice's own.
import random, re, sys
from pathlib import Path
import numpy as np, soundfile as sf, parselmouth
from parselmouth.praat import call
sys.path.insert(0, "/home/user/Pip-ff7/tools/voice"); sys.path.insert(0, str(Path(__file__).parent))
from build_banks import load, syllables
from lines import L
R = Path("/home/user/bab/out"); SR = 48000
TREAT = {"tad": (1.04, 1.3, 1.35), "firefly": (1.18, 1.3, 1.2)}  # formant, pitch, pitch range
(R/"mid2").mkdir(exist_ok=True)
for who, (formant, pitch, rang) in TREAT.items():
    rng = random.Random(4); cand = []
    for f in sorted((R/"lib2").glob(who+"_*.wav")):
        snd = load(f); x = snd.values[0]; phr = {}
        for u in syllables(snd): phr.setdefault(u["phrase"], []).append(u)
        for p in phr.values():
            a = 0
            while a < len(p):  # cut into runs that never overlap, so nothing is heard twice
                us = p[a:a+rng.choice([2, 3, 3])]; a += len(us)
                y = x[int(us[0]["s"]*SR):int(us[-1]["e"]*SR)]
                f0s = [u["f0"] for u in us if u["f0"] > 0]
                if f0s and SR*0.15 < len(y) < SR*0.8 and np.sqrt(np.mean(y**2)) > 0.01:
                    cand.append((y, float(np.median(f0s)), us[-1]["slope"]))
    med = float(np.median([c[1] for c in cand]))
    pool = [c for c in cand if abs(12*np.log2(c[1]/med)) <= 4]  # drop the squeaks and growls
    rng.shuffle(pool); print(who, "voice", round(med), "Hz", len(pool), "of", len(cand), "chunks")
    def take(question):
        for n, (y, f0, slope) in enumerate(pool):
            if question is None or (slope > 0.05) == question: break
        else: n = 0
        y, f0, slope = pool.pop(n)
        target = med*pitch*2**(np.clip(12*np.log2(f0/med), -2, 2)/12)
        try:
            y = np.nan_to_num(call(parselmouth.Sound(y, sampling_frequency=SR), "Change gender", 75, 700, formant, target, rang, 1.0).values[0])
        except parselmouth.PraatError: return take(question)
        y = y*(0.11/np.sqrt(np.mean(y**2))); m = int(SR*0.015); r = np.linspace(0, 1, m); y[:m] *= r; y[-m:] *= r[::-1]
        return y
    for i, w, text, _ in L:
        if w != who: continue
        out = []
        for clause, end in re.findall(r"([^,.!?;:—…]+)([,.!?;:—…]*)", text):
            left = sum(c.isalnum() for c in clause)*0.068
            while left > 0.08:
                last = left < 0.5
                y = take(end.startswith("?") if last else None); out.append(y); left -= len(y)/SR
                if not last: out.append(np.zeros(int(SR*rng.uniform(0.01, 0.05))))
            out.append(np.zeros(int(SR*(0.13 if end[:1] == "," else 0.26))))
        y = np.concatenate(out); sf.write(R/"mid2"/f"{i}.wav", y/max(1, np.abs(y).max()/0.95), SR)
    print(who, len(pool), "chunks unused")
