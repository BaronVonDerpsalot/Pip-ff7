"""Every spoken line in the game's text files, as JSON: which speaker, which conversation, what the box shows and what
the voice should say. Used by speak.py (making the clips) and by check.py (what still has none).

    python3 tools/voice/spoken/lines.py > lines.json
"""
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
FILES = ["prologue", "slice", "cutscenes", "wickwater", "lantern_market", "rooms", "road_chat", "gags_meet", "parcel_snail",
         "statue", "wells", "goslings", "dustin", "save_toad", "minigame_hosts", "minigame_after", "lake_lanterns", "ending"]
# Pip is the user's own voice; "A voice" is the woman in the light, who keeps her own (THE-245).
SILENT = {"Pip", "A voice"}
FIELDS = {"when", "at", "near", "light"}  # road_chat.txt's settings, which look like speakers
# Shown as a button, said as words.
BUTTONS = {"Press {run_toggle} and you run": "Press the run button and you run", "That's {run_toggle}": "Run",
           "press {what_now} and ask me": "just stop and ask me"}


def key(speaker: str, text: str) -> str:
    """The clip's name: the same sum as Spoken.key in scripts/spoken.gd."""
    return hashlib.md5(f"{speaker.lower()}|{text}".encode()).hexdigest()[:12]


def spoken(text: str) -> str:
    for shown, said in BUTTONS.items():
        text = text.replace(shown, said)
    text = re.sub(r"^\([^)]*\)\s*", "", text)  # (whispering)
    text = text.replace("{", "").replace("}", "")
    # capitals are for the eye: a voice model spells short ones out
    return re.sub(r"\bI['’][A-Z]+\b|\b[A-Z][A-Z'’]*[A-Z]\b", _calm, text).strip()


def _calm(m: re.Match) -> str:
    word = m[0].lower()
    first = m.start() == 0 or re.search(r"[.!?]\s*$", m.string[:m.start()])
    return word.capitalize() if first or re.match(r"i['’]", word) else word


def lines() -> list[dict]:
    out, seen = [], set()
    for name in FILES:
        conv = ""
        for raw in (ROOT / "lines" / f"{name}.txt").read_text(encoding="utf-8").splitlines():
            line = raw.strip()
            if not line or line[0] in "#>(":
                continue
            if line.startswith("=="):
                conv = line.lstrip("=").strip()
                continue
            m = re.match(r"([A-Z][^:\[]{0,30}?)\s*(?:\[([^\]]*)\])?:\s*(.+)$", line)
            if not m or m[1] in SILENT or m[1] in FIELDS:
                continue
            say = spoken(m[3])
            if re.search(r"\{(?!peach\b)\w+(?::[^}]*)?\}", re.sub("|".join(map(re.escape, BUTTONS)), "", m[3])):
                continue  # a number the game fills in as he plays: it stays babble
            if not re.search(r"[A-Za-z]", say):
                continue
            k = key(m[1], m[3])
            if k in seen:
                continue
            seen.add(k)
            out.append({"key": k, "speaker": m[1], "file": name, "conv": conv, "tags": m[2] or "", "text": m[3], "say": say})
    return out


if __name__ == "__main__":
    print(json.dumps(lines(), ensure_ascii=False, indent=0))
