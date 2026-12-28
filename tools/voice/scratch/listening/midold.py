# Chop each old gent's library (as mid2.py, but barely treated, to keep the gravel).
import re
from pathlib import Path
s = (Path(__file__).parent/"mid2.py").read_text()
s = s.replace('TREAT = {"tad": (1.04, 1.3, 1.35), "firefly": (1.18, 1.3, 1.2)}', 'TREAT = {g: (1.0, 1.05, 1.25) for g in "ABC"}')
s = s.replace('(R/"lib2").glob(who+"_*.wav")', '(R/"old").glob("lib_"+who+"_*.wav")').replace('if w != who: continue', 'if w != "tad": continue')
s = s.replace('R/"mid2"/f"{i}.wav"', 'R/"mid2"/f"{who}_{i}.wav"')
exec(compile(s, "midold", "exec"))
