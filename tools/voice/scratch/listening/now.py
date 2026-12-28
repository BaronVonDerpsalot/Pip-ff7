# Today's babble: builds a neutral Tad bank the current way, then picks phrases as scripts/babble.gd does.
import json, random, re, sys
from pathlib import Path
import numpy as np, soundfile as sf, parselmouth
repo = Path("/home/user/Pip-ff7"); sys.path.insert(0, str(repo/"tools/voice")); sys.path.insert(0, str(Path(__file__).parent))
import pack_voices as pv
from lines import L
packs = Path("/home/user/bab/packs"); out = Path("/home/user/bab/out/now"); out.mkdir(parents=True, exist_ok=True)
pv.SOURCES["kenney_m"] = "Voiceover_Pack_x/Male/*.ogg"
bank = pv.pieces(packs, pv.SOURCES["kenney_m"], np.random.default_rng(1))
rng = np.random.default_rng(40)
tad, units, at, used = [], [], 0.0, 0
for count, q in pv.PHRASES:
    y = pv.phrase(bank, used, count, q, 135, 0.95, 0.9, 1.25, 0.06, [0, 1, -1, -2], {}, rng); used += count
    units.append({"s": at, "e": at+len(y)/pv.SR, "question": q}); tad += [y, np.zeros(4800)]; at += len(y)/pv.SR + 0.1
tad = np.concatenate(tad); tad /= np.abs(tad).max()
ff, sr = sf.read(repo/"assets/voice/firefly/neutral.ogg")
banks = {"tad": (tad, pv.SR, units), "firefly": (ff, sr, json.loads((repo/"assets/voice/firefly/neutral.json").read_text())["units"])}
random.seed(3)
for i, who, text, _ in L:
    y, sr, us = banks[who]; parts = []
    for clause, end in re.findall(r"([^,.!?;:—…]+)([,.!?;:—…]*)", text):
        secs = sum(c.isalnum() for c in clause)*0.075; qn = end.startswith("?")
        if secs == 0: continue
        last = random.choice([u for u in us if u["question"] == qn] or us); chosen = []; left = secs-(last["e"]-last["s"])
        fill = [u for u in us if not u["question"]]
        while left > 0.3 and len(chosen) < 3:
            fits = [u for u in fill if u["e"]-u["s"] <= left+0.3]
            p = random.choice(fits) if fits else min(fill, key=lambda u: u["e"]-u["s"]); chosen.append(p); left -= p["e"]-p["s"]+0.1
        for u in chosen+[last]:
            parts += [y[int(u["s"]*sr):int(u["e"]*sr)], np.zeros(int(sr*0.1))]
        parts.append(np.zeros(int(sr*(0.14 if end[:1] == "," else 0.28))))
    sf.write(out/f"{i}.wav", np.concatenate(parts), sr)
