#!/usr/bin/env python3
"""Runs the smoke tests (tests/test_*.gd) side by side, or the probes. How-to: docs/recipes/ci.md, "Run them yourself".

    python3 tools/run_tests.py                    every test, one Godot per file
    python3 tools/run_tests.py screens ui         only test files with these in their names
    python3 tools/run_tests.py --probes           every probe in PROBES below (long: `--list` shows how long)
    python3 tools/run_tests.py --probes routines      only these
    python3 tools/run_tests.py --bot                  the playthrough bot plays all of Wickwater, in stretches side by side

Godot is $GODOT, or the usual places. Each run gets a user:// of its own, so nothing touches real saves and no run sees
another's. Exit code 1 if anything failed; the full logs of failures are kept and named.
"""
import argparse
import concurrent.futures
import glob
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parents[1]
# Started first, longest first, so that a long one doesn't run on alone at the end. Only the order depends on this list.
SLOW = ["test_screens", "test_marsh_view_3d", "test_prologue_marsh", "test_ending", "test_battle", "test_scenes"]
TEST_LIMIT = 600  # seconds before a test file counts as hung

# The checks that judge themselves with no window. GitHub runs them every night (.github/workflows/probes.yml).
# Name, scene, arguments, seconds alone on a cloud machine, what it checks. A probe says PASS and FAIL a line at a time;
# most end with PROBE RESULT.
WICK, MARKET = "res://scenes/wickwater_3d.tscn", "res://scenes/lantern_market_3d.tscn"
PROBES = [
    ("routines", WICK, ["--routines"], 180, "every villager's day in every square: nobody stuck, and the cost of a frame"),
    ("moments", WICK, ["--moments"], 155, "the story's big moments play and let go of Pip"),
    ("terrain", WICK, ["--terrain"], 150, "the ground: heights, water, nothing floating"),
    ("room", "res://tools/rooms/room_probe.tscn", [], 100, "every walk-in room opens and can be left"),
    ("hosts", WICK, ["--hosts"], 90, "the minigame hosts stand where they should and start their games"),
    ("probe", WICK, ["--probe"], 75, "the whole region: roads walk through, squares build, exits work"),
    ("fart-folk", "res://tools/fart_folk_probe/probe.tscn", [], 60, "farting on somebody who is down: they never get up, and are still there later"),
    ("dustin", "res://tools/dustin_probe/probe.tscn", [], 75, "Dustin's scenes"),
    ("wander", WICK, ["--wander"], 65, "strolling villagers keep to their patch and off the props"),
    ("market-quests", "res://tools/quests/market_quests_probe.tscn", ["--market-quests"], 60, "the market's side quests"),
    ("openings", WICK, ["--openings"], 55, "the quest givers' opening scenes"),
    ("stage-games", WICK, ["--stage-games"], 55, "the games staged in the town"),
    ("tidesend", "res://scenes/grey/tidesend.tscn", ["--check"], 20, "Pip walks from one Tidesend district into the next and back, and no frame is long"),
    ("wander-1", "res://tools/wanderer/wanderer.tscn", ["--seed=1"], 100, "a player who goes round Tidesend's districts out of order, leaving half way, and can still finish"),
    ("wander-2", "res://tools/wanderer/wanderer.tscn", ["--seed=2"], 100, "another, with other luck"),
    ("wander-day", "res://tools/wanderer/wanderer.tscn", ["--seed=day"], 100, "another, new every day"),
    ("world-rules", "res://tools/world_rules/towns.tscn", [], 75, "nobody in Tidesend is under water at any tide, and nothing starts over a talk"),
    ("jump", "res://tools/jump_probe/probe.tscn", [], 110, "teleporting from the review list out of a fight: Pip can walk where he lands"),
    ("second-town", "res://tools/town_probe/second_town.tscn", ["--check"], 20, "the builder takes a town that is not Wickwater"),
    ("landmarks", "res://tools/landmark_probe/probe.tscn", [], 50, "each district's landmark"),
    ("save", "res://tools/save_probe/probe.tscn", [], 40, "saving and loading in each kind of place"),
    ("ground", WICK, ["--ground"], 35, "the floor flicker"),
    ("grass", "res://tools/grass_probe/probe.tscn", [], 30, "farts and feet move the grass"),
    ("first-sight", "res://tools/first_sight_probe/reveal.tscn", [], 30, "Wickwater's first sight plays and lets go of Pip"),
    ("guide", WICK, ["--guide"], 27, "the quest trail and arrow point the right way"),
    ("pokes", "res://tools/poke_probe/probe.tscn", [], 150, "the silly things to poke: each has words, notices a fart and frees Pip"),
    ("steam", "res://tools/steam_probe/probe.tscn", [], 26, "steam and chimney smoke"),
    ("hat", "res://tools/quests/hat_probe.tscn", ["--hat"], 23, "the hat quest"),
    ("lake-game", WICK, ["--lake-game"], 18, "stone skimming at Lantern Lake"),
    ("quay-mast", "res://tools/quay_mast_probe/probe.tscn", [], 15, "Bell Tower Quay: no way down the wrecked mast, or into the sea, leaves Pip stuck"),
    ("graffiti", WICK, ["--graffiti"], 12, "the graffiti sits on its walls"),
    ("spine", WICK, ["--spine"], 10, "the story's chapters are in order"),
    ("no-dev-text", "res://tools/first_sight_probe/dev_text.tscn", [], 10, "no developer text in the played game"),
    ("menu", "res://tools/ui/menu_probe/probe.tscn", [], 6, "the pause menu's pages"),
    ("marsh-steps", "res://tools/marsh_steps_probe/probe.tscn", [], 5, "footprints and splashes in the marsh"),
]
BOT = "res://tools/playthrough_bot/bot.tscn"
BOTS = [
    ("bot-arrival", BOT, ["--bot", "--from=wickwater", "--until=wk_festival_prep"], 300, "Wickwater's first two chapters"),
    ("bot-festival", BOT, ["--bot", "--jump=wk_festival_prep", "--until=wk_visitors"], 400, "the festival and its preparations"),
    ("bot-finale", BOT, ["--bot", "--jump=wk_visitors"], 400, "the visitors, the murk and the road out"),
    ("bot-marsh", BOT, ["--bot", "--from=marsh"], 60, "the Prologue after the fakeout"),
]


def find_godot():
    places = [os.environ.get("GODOT"), shutil.which("godot"), str(ROOT.parent / "godot/godot"),
              *sorted(glob.glob("C:/Games/Godot/Godot_v4.7*_win64_console.exe"))]
    for p in places:
        if p and pathlib.Path(p).is_file():
            return str(pathlib.Path(p).resolve())
    sys.exit("No Godot found: set GODOT to it (in the cloud, run tools/cloud_setup.sh first).")


def play(godot, args, home, limit):
    """Runs Godot with its own user:// folder. Returns its output, exit code (None if it hung) and seconds."""
    home.mkdir(parents=True)
    log = home / "log.txt"
    env = dict(os.environ, XDG_DATA_HOME=str(home), APPDATA=str(home))
    start = time.time()
    with open(log, "w") as out:
        try:
            code = subprocess.run([godot, "--headless", "--path", str(ROOT), *args], env=env, stdout=out,
                                  stderr=subprocess.STDOUT, timeout=limit).returncode
        except subprocess.TimeoutExpired:
            code = None
    return log.read_text(encoding="utf-8", errors="replace"), code, time.time() - start


def run_test(godot, work, name):
    text, code, took = play(godot, ["res://tests/run_tests.tscn", "--", f"only={name}.gd"], work / name, TEST_LIMIT)
    lines = [l for l in text.splitlines() if re.match(r"PASS  |FAIL  | {8}[^ (]", l)]
    warnings = [l for l in text.splitlines() if l.startswith("        (warning)")]
    end = re.search(r"^(\d+) passed, (\d+) failed$", text, re.M)
    passed, failed = (int(end[1]), int(end[2])) if end else (len([l for l in lines if l.startswith("PASS")]), 1)
    if not end:
        why = f"never finished ({TEST_LIMIT} s)" if code is None else f"Godot stopped early (exit {code})"
        lines += [f"FAIL  {name}: {why}"] + ["        " + l for l in text.splitlines()[-15:]]
    elif passed + failed == 0:
        failed, lines = 1, [f"FAIL  {name}: it ran no tests (does the script parse?)"]
    # Godot sometimes crashes while it closes with no graphics, after every test has reported: not the game's fault.
    return name, passed, failed, took, lines, warnings


def run_probe(godot, work, job):
    name, scene, args, usual, _what = job
    limit = max(240, usual * 4)
    text, code, took = play(godot, ["--fixed-fps", "60", scene, "--", *args], work / name, limit)
    bad = list(dict.fromkeys(l.strip() for l in text.splitlines() if re.search(r"\bFAIL\b|SCRIPT ERROR", l)))
    passes = len(re.findall(r"^.*\bPASS\b", text, re.M))
    if code is None:
        bad.append(f"never finished ({limit} s)")
    elif not passes:
        bad.append(f"checked nothing (exit {code})")
    lines = [f"{'FAIL' if bad else 'PASS'}  {name}: {took:.0f} s, {passes} checks passed"]
    lines += ["        " + l[:220] for l in bad[:8]] + ([f"        and {len(bad) - 8} more"] if len(bad) > 8 else [])
    return name, int(not bad), int(bool(bad)), took, lines, []


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*")
    ap.add_argument("--probes", action="store_true")
    ap.add_argument("--bot", action="store_true")
    ap.add_argument("--list", action="store_true", help="only say what would run")
    ap.add_argument("--jobs", type=int, default=min(4, os.cpu_count() or 2))
    a = ap.parse_args()
    if a.probes or a.bot:
        known = (PROBES if a.probes else []) + (BOTS if a.bot else [])
        jobs = sorted((p for p in known if not a.names or p[0] in a.names), key=lambda p: -p[3])
        unknown = set(a.names) - {p[0] for p in known}
        if unknown:
            sys.exit(f"Nothing called {', '.join(sorted(unknown))}. There are: {', '.join(p[0] for p in known)}")
    else:
        found = sorted(p.stem for p in (ROOT / "tests").glob("test_*.gd"))
        jobs = [n for n in SLOW if n in found] + [n for n in found if n not in SLOW]
        jobs = [n for n in jobs if not a.names or any(w in n for w in a.names)]
    if not jobs:
        sys.exit("Nothing matches.")
    if a.list:
        for j in jobs:
            print(j if isinstance(j, str) else f"{j[0]:14} about {j[3]:4} s  {j[4]}")
        return
    godot = find_godot()
    if not (ROOT / ".godot/imported").is_dir():
        sys.exit("The project isn't imported yet: run Godot with --headless --path . --import, twice.")
    work = pathlib.Path(tempfile.mkdtemp(prefix="piptests-"))
    start, passed, failed, times = time.time(), 0, 0, []
    run = run_probe if a.probes or a.bot else run_test
    with concurrent.futures.ThreadPoolExecutor(a.jobs) as pool:
        for done in concurrent.futures.as_completed([pool.submit(run, godot, work, j) for j in jobs]):
            name, ok, bad, took, lines, warnings = done.result()
            print("\n".join(lines + warnings), flush=True)
            if bad:
                print(f"        full log: {work / name / 'log.txt'}", flush=True)
            else:
                shutil.rmtree(work / name, ignore_errors=True)
            passed, failed = passed + ok, failed + bad
            times.append((took, name))
    print("\nslowest: " + ", ".join(f"{n} {t:.0f} s" for t, n in sorted(times, reverse=True)[:5]))
    print(f"{passed} passed, {failed} failed in {time.time() - start:.0f} s")
    if not failed:
        shutil.rmtree(work, ignore_errors=True)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
