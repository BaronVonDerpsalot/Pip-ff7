"""Turns a recording session into the game's clips: size, echo, loudness, ogg.

    python3 tools/voice/spoken/finish.py <full.tar or folder>   write assets/voice/spoken/
    python3 tools/voice/spoken/finish.py --missing          lines with no clip, clips with no line
"""
import json
import subprocess
import sys
import tarfile
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cast
import lines

OUT = lines.ROOT / "assets/voice/spoken"
RATE = 32000
FX = {"well": "aecho=0.8:0.75:90|170|260:0.42|0.3|0.2", "bin": "highpass=f=180,lowpass=f=2600,aecho=0.8:0.6:14|23:0.45|0.3",
      "outside": "lowpass=f=1500", "": ""}


def clip_path(line: dict) -> Path:
    return OUT / line["speaker"].lower().replace(" ", "_") / f"{line['key']}.ogg"


def usable(take: dict) -> bool:
    """A take marked down only for its pace, or for a tight cut, still says the line: better that than babble mid-scene."""
    return take["score"] >= 0 or take["match"] >= 0.95


def finish(source: Path, line: dict) -> None:
    voice, out = cast.VOICES[cast.voice_of(line["speaker"], line["conv"])], clip_path(line)
    out.parent.mkdir(parents=True, exist_ok=True)
    chain = ["aresample=48000"]
    if voice["size"] != 1.0:  # pitch and throat together, then back to the pace it was played at
        chain += [f"asetrate={int(48000 * voice['size'])}", "aresample=48000", f"atempo={1 / voice['size']:.4f}"]
    if voice["fx"]:
        chain += ["apad=pad_dur=0.5", FX[voice["fx"]]]
    chain += ["highpass=f=60"]
    probe = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(source), "-af", ",".join(chain + ["ebur128"]), "-f", "null", "-"],
                           capture_output=True, text=True).stderr
    level = float(probe.rsplit("I:", 1)[1].split("LUFS")[0])
    if level < -60:  # too short for the meter: go by its peak
        level = -20.0
    chain += [f"volume={max(-12.0, min(18.0, -18.0 - level)):.2f}dB", "alimiter=limit=0.84:level=false"]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(source), "-af", ",".join(chain), "-ac", "1", "-ar", str(RATE), "-map_metadata",
                    "-1", "-c:a", "libvorbis", "-q:a", "1", str(out)], check=True)


def main() -> None:
    script = {l["key"]: l for l in lines.lines()}
    if "--missing" in sys.argv:
        have = {p.stem: p for p in OUT.rglob("*.ogg")}
        for key in script.keys() - have.keys():
            print("no clip:", key, script[key]["speaker"], "|", script[key]["say"])
        for key in have.keys() - script.keys():
            print("no line:", have[key].relative_to(lines.ROOT))
        return
    with tempfile.TemporaryDirectory() as folder:
        source = Path(sys.argv[1])
        if source.is_file():
            with tarfile.open(source) as tar:
                tar.extractall(folder, filter="data")
            source = Path(folder)
        heard = json.loads((source / "full.json").read_text())
        todo = [(p, script[p.stem]) for p in source.rglob("*") if p.suffix in (".flac", ".wav")
                and p.stem in script and p.stem in heard and usable(heard[p.stem])]
        with ThreadPoolExecutor(4) as pool:
            list(pool.map(lambda job: finish(*job), todo))
        print(len(todo), "clips written")


if __name__ == "__main__":
    main()
