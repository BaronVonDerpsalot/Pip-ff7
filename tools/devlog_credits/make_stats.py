#!/usr/bin/env python3
"""Counts the dev log's real numbers from the repo and writes stats.json (THE-179). Nothing here is made up.

    git fetch --unshallow --filter=blob:none origin main     # once, in a cloud clone: the count needs the whole history
    python3 tools/devlog_credits/make_stats.py

A stat with a "days" list fills up along the real dates; the others fill evenly and end on the true number. The two
under NOTED can't be counted from the repo, so each says where it came from. Update those by hand.
"""
import collections
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NOTED = [
    {"label": "Cards on the board", "value": 326, "source": "Linear, team THE, all issues, 2026-12-24"},
    {"label": "Same error, one log", "value": 130628, "source": "THE-239 and the 21 Dec 22:51 roll-up: the user's game log"},
]


def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=True).stdout


def by_day(dates: list[str]) -> list[list]:
    total, out = 0, []
    for day, n in sorted(collections.Counter(dates).items()):
        total += n
        out.append([day, total])
    return out


def main() -> None:
    if git("rev-parse", "--is-shallow-repository").strip() == "true":
        raise SystemExit("This clone is shallow, so the history would be short. See the top of this file.")
    log = [line.split("|", 2) for line in git("log", "origin/main", "--date=format:%Y-%m-%d|%H", "--format=%cd|%s").splitlines()]
    decisions = re.findall(r"^- (2026-\d\d-\d\d)", (ROOT / "docs/DECISIONS.md").read_text(), re.M)
    files = [f for f in git("ls-files").splitlines() if not f.startswith(("tools/devlog_credits/", "scripts/devlog/", "assets/devlog/"))]

    def read(suffixes: tuple, start: str = "") -> str:
        return "\n".join((ROOT / f).read_text(errors="ignore") for f in files if f.endswith(suffixes) and f.startswith(start))

    script, docs = read((".gd",)), read((".md",))
    stats = [
        {"label": "Commits", "days": by_day([d for d, _h, _s in log]), "source": "git log origin/main"},
        {"label": "Pull requests merged", "days": by_day([d for d, _h, s in log if re.search(r"\(#\d+\)$", s)]),
         "source": "commits on main whose title ends in a PR number"},
        {"label": "Commits, midnight to 6am", "days": by_day([d for d, h, _s in log if int(h) < 6]),
         "source": "git log, London winter time"},
        {"label": "Decisions written down", "days": by_day(decisions), "source": "dated lines in docs/DECISIONS.md"},
        {"label": "Lines of game script", "value": script.count("\n"), "source": "every .gd file"},
        {"label": "Words of instructions", "value": len(docs.split()), "source": "every .md file"},
        {"label": "3D models", "value": sum(f.endswith(".glb") for f in files), "source": "every .glb file"},
        {"label": "Mentions of farting", "source": "the word fart, in scripts, docs and dialogue",
         "value": len(re.findall("fart", script + docs + read((".txt", ".cfg"), "lines/"), re.I))},
        *NOTED,
    ]
    for s in stats:
        s.setdefault("value", s["days"][-1][1] if "days" in s else 0)
        print(f"{s['value']:>9,}  {s['label']}  ({s['source']})")
    (ROOT / "assets/devlog/stats.json").write_text(json.dumps({"first_day": log[-1][0], "stats": stats}) + "\n")


if __name__ == "__main__":
    main()
