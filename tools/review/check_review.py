#!/usr/bin/env python3
"""Flags game changes that put nothing on the in-game review list (docs/recipes/review-list.md).

    python3 tools/review/check_review.py                 # every commit on origin/main since this check arrived
    python3 tools/review/check_review.py --range A..B    # one branch or push, taken as a whole (CI)

A change is covered by an item added or edited in data/review/, or by a commit message line
`Review: none (why)` when there is nothing to see or hear. A commit already on main is also covered later by an
item whose "pr" is its number, or by a message line `Review: none for #123 (why)`. Exit 1 when something is flagged.
"""
import argparse
import json
import re
import subprocess
import sys

GAME = ("scripts/", "scenes/", "assets/", "data/", "lines/")
NOT_GAME = ("data/review/", "scripts/review/", "scripts/debug/")
NOTHING = re.compile(r"^Review:[ \t]*none[ \t]*\(.+\)", re.I | re.M)
LATER = re.compile(r"^Review:[ \t]*none for #(\d+)[ \t]*\(.+\)", re.I | re.M)


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, encoding="utf-8", errors="replace").stdout


def changed(a: str, b: str) -> list[tuple[str, str]]:
    """(status, path) for each file between two commits."""
    out = git("diff", "--name-status", "--no-renames", a, b)
    return [tuple(line.split("\t", 1)) for line in out.splitlines() if line]


def game_files(files: list[tuple[str, str]]) -> list[str]:
    return [p for _, p in files
            if p.startswith(GAME) and not p.startswith(NOT_GAME) and not p.endswith((".import", ".uid"))]


def items_touched(files: list[tuple[str, str]]) -> list[str]:
    return [p for s, p in files if s != "D" and p.startswith("data/review/") and p.endswith(".json")]


def check_range(spec: str) -> list[str]:
    a, b = spec.split("..", 1)
    files = changed(a, b)
    if not game_files(files) or items_touched(files) or NOTHING.search(git("log", "--format=%B", spec)):
        return []
    return ["%s: %d game file(s) changed, e.g. %s" % (spec, len(game_files(files)), game_files(files)[0])]


def check_main(ref: str) -> list[str]:
    added = git("log", "--first-parent", "--diff-filter=A", "--format=%H", ref, "--", "tools/review/check_review.py").split()
    if not added:
        return []
    covered: set[str] = set()  # PR numbers dealt with by a later commit
    flagged: list[str] = []
    for commit in git("rev-list", "--first-parent", "%s..%s" % (added[-1], ref)).split():  # newest first
        message = git("log", "-1", "--format=%B", commit)
        subject = message.split("\n", 1)[0]
        files = changed(commit + "^1", commit)
        numbers = re.findall(r"#(\d+)", subject)
        if game_files(files) and not items_touched(files) and not NOTHING.search(message) \
                and not (numbers and numbers[-1] in covered):
            flagged.append("%s %s" % (commit[:8], subject))
        covered.update(LATER.findall(message))
        for path in items_touched(files):
            try:
                covered.add(str(int(json.loads(git("show", "%s:%s" % (commit, path)))["pr"])))
            except (ValueError, KeyError, TypeError):
                pass
    return flagged


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--range", help="A..B, judged as one change")
    ap.add_argument("--ref", default="origin/main")
    ap.add_argument("--warn", action="store_true", help="report as a GitHub warning and exit 0")
    args = ap.parse_args()
    flagged = check_range(args.range) if args.range else check_main(args.ref)
    if not flagged:
        print("Review list: nothing missing.")
        return 0
    print("Game changes with nothing on the review list:")
    for line in flagged:
        print(("::warning::" if args.warn else "  ") + line)
    print("Add data/review/<id>.json, or say `Review: none (why)` in the commit message "
          "(docs/recipes/review-list.md).")
    return 0 if args.warn else 1


if __name__ == "__main__":
    sys.exit(main())
