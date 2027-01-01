#!/usr/bin/env python3
"""What the user made of each thread's work, for the look back before an account swap (docs/recipes/look-back.md).

    python3 tools/status/lookback.py                      # verdicts of the last 2 days
    python3 tools/status/lookback.py --since 2026-12-28   # from a date (or a time: 2027-01-01T12:00)

Reads git only, so it costs nothing and works on every account. An item that left data/review/ was passed (or
dropped as a repeat: the filing commit says); one newly parked "waiting on a fix" was sent back. Each is credited to
the thread whose commit last worked on that item before the verdict. Model, effort and cost come from the table in
docs/model-log.md, which also carries the other accounts' threads; "not logged" means no row yet.
"""
import argparse
import json
import re
import subprocess

LOG = "docs/model-log.md"
ITEMS = "data/review/"
SESSION = re.compile(r"claude\.ai/code/(session_\w+)")
FIX = "waiting on a fix"


def git(*args: str) -> str:
    return subprocess.run(["git", *args], check=True, capture_output=True, encoding="utf-8", errors="replace").stdout


def item_at(commit: str, path: str) -> dict:
    try:
        return json.loads(git("show", "%s:%s" % (commit, path)))
    except (subprocess.CalledProcessError, json.JSONDecodeError):
        return {}


def sent_back(item: dict) -> bool:
    return str(item.get("parked", "")).startswith(FIX)


def verdict(commit: str, status: str, path: str) -> str:
    """"passed", "sent back" or "" for what one commit did to one item."""
    before = item_at(commit + "^1", path)
    if status == "D":
        return "" if before.get("parked") == "old game" else "passed"
    return "sent back" if status == "M" and sent_back(item_at(commit, path)) and not sent_back(before) else ""


def history(ref: str) -> list[tuple[str, str, dict[str, str]]]:
    """(commit, message, {path: status}) for every commit on main the clone holds, newest first. One git call."""
    out = git("log", "--first-parent", "-m", "--no-renames", "--name-status", "--format=%x1e%H%x1f%B%x1f", ref)
    commits = []
    for record in out.split("\x1e")[1:]:
        sha, message, files = record.split("\x1f")
        rows = [line.split("\t", 1) for line in files.splitlines() if "\t" in line]
        commits.append((sha, message, {path: status for status, path in rows}))
    return commits


def maker(older: list[tuple[str, str, dict[str, str]]], path: str) -> tuple[str, str]:
    """(session, subject) of the last commit that worked on an item, skipping those that only filed or sorted it."""
    for _, message, files in older:
        if path not in files:
            continue
        game = any(f.startswith(("scripts/", "scenes/", "assets/", "lines/")) and not f.startswith("scripts/review/")
                   for f in files)
        if game or files[path] == "A":
            found = SESSION.findall(message)
            return (found[-1] if found else "no session link", message.split("\n", 1)[0])
    return ("unknown", "")


def logged() -> dict[str, str]:
    """session id -> its row's job, kind, model and cost from the table."""
    rows: dict[str, str] = {}
    try:
        text = open(LOG, encoding="utf-8").read()
    except FileNotFoundError:
        return rows
    for line in text.splitlines():
        found = re.search(r"session_\w+", line)
        if line.startswith("|") and found:
            cells = [c.strip() for c in line.strip("|").split("|")]
            rows[found.group(0)] = " | ".join(cells[2:6])
    return rows


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--since", default="2 days ago")
    ap.add_argument("--ref", default="origin/main")
    args = ap.parse_args()
    if git("rev-parse", "--is-shallow-repository").strip() == "true":
        # A cloud clone holds a day or so; the work behind a verdict is usually older.
        subprocess.run(["git", "fetch", "-q", "--shallow-since=3 weeks ago", "origin", "main"], check=True)
    threads: dict[str, dict] = {}
    times: dict[int, int] = {}  # how often each item has been sent back, for spotting a fix that didn't take
    wanted = set(git("rev-list", "--first-parent", "--since", args.since, args.ref, "--", ITEMS).split())
    commits = history(args.ref)
    for i in range(len(commits) - 1, -1, -1):  # oldest first
        commit, _, files = commits[i]
        if commit not in wanted:
            continue
        for path, status in files.items():
            what = verdict(commit, status, path) if path.startswith(ITEMS) else ""
            if not what:
                continue
            session, subject = maker(commits[i + 1:], path)
            item = item_at(commit if status == "M" else commit + "^1", path)
            number = item.get("no", 0)
            note = "%s %s" % (number, item.get("title", path))
            if what == "sent back":
                times[number] = times.get(number, 0) + 1
                note += " (%s)" % item["parked"][len(FIX):].strip(" :")
                if times[number] > 1:
                    note = "AGAIN, time %d: %s" % (times[number], note)
            t = threads.setdefault(session, {"passed": [], "sent back": [], "work": []})
            t[what].append(note)
            if subject and subject not in t["work"]:
                t["work"].append(subject)
    known = logged()
    if not threads:
        print("No verdicts since", args.since)
    for session, t in sorted(threads.items(), key=lambda kv: -len(kv[1]["sent back"])):
        print("\n%s  passed %d, sent back %d  [%s]" % (
            session, len(t["passed"]), len(t["sent back"]), known.get(session, "not logged")))
        for w in t["work"]:
            print("   work:", w[:110])
        for what in ("passed", "sent back"):
            for n in t[what]:
                print("   %s: %s" % (what, n[:150]))


if __name__ == "__main__":
    main()
