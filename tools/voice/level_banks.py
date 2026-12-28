"""Measures every voice in assets/voice/ and writes levels.json: the dB that brings each to the same loudness (Babble adds it).
Run it after adding or changing a voice (needs ffmpeg):   python3 tools/voice/level_banks.py
"""
import json
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

VOICES = Path(__file__).resolve().parents[2] / "assets" / "voice"
TARGET = -19.0  # LUFS
MOST = 8.0      # dB either way: more than that is a bad recording, not a quiet one


def loudness(ogg):
    out = subprocess.run(["ffmpeg", "-nostats", "-i", str(ogg), "-af", "ebur128", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return float(re.findall(r"^\s+I:\s+(-?[\d.]+) LUFS", out, re.M)[-1])


def main():
    banks = sorted(VOICES.glob("*/*.ogg"))
    with ThreadPoolExecutor() as pool:
        loud = list(pool.map(loudness, banks))
    levels = {}
    for ogg, lufs in zip(banks, loud):
        if lufs > -60.0:  # too short to measure
            levels[f"{ogg.parent.name}/{ogg.stem}"] = round(max(-MOST, min(MOST, TARGET - lufs)), 1)
    (VOICES / "levels.json").write_text(json.dumps(levels, indent="\t") + "\n")
    print(f"{len(levels)} banks, from {min(loud):.1f} to {max(loud):.1f} LUFS, all brought to {TARGET:.0f}")


if __name__ == "__main__":
    main()
