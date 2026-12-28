#!/usr/bin/env python3
"""Plays a built game and fails if anything is missing from it. How-to: docs/recipes/delivery.md, "The build check".

    python3 tools/build/check_build.py "../builds/windows/Pip FF7.exe" --runner <Linux release template>
    python3 tools/build/check_build.py <exe or .pck> --list      only the file check, no runs

Two halves:
1. Files: follows every res:// path and class name from the title and the first scenes through the shipped files, and
   fails on any that is in the repo but not in the build. Also every creature, prop and room the districts name.
2. Runs: starts the packed game itself (Godot's Linux release template beside the same pack, no editor, no project
   folder) and plays the story, the main quest chain and the scenes on the way, all at once. A run fails on its own
   FAIL, on a script error, on a file that can't be loaded, or if it never finishes.
"""
import argparse
import os
import pathlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
TEXT = {".gd", ".tscn", ".tres", ".json", ".txt", ".cfg", ".gdshader", ".gdshaderinc"}
ROOTS = ["project.godot", "release.json", "scenes/title_screen.tscn"]
# Named in shipped files but never opened by the Christmas game: (file that names it, path it names).
ALLOWED = [
    ("scripts/playthrough.gd", r"scenes/overworld_.*"),         # Rough run, hidden while the gate is on
    ("lines/playthrough_map.txt", r"scenes/overworld_.*"),
    ("lines/quests.txt", r"scenes/screens/.*"),                 # where the old mole quest was given; a label only
    ("scripts/combat/combat.gd", r"scenes/combat/battle_lab.tscn"),  # the test bench, opened from the debug menu
    ("scripts/villager.gd", r"scenes/screens/wick/.*"),         # the editor's preview
    ("scripts/fakeout/fakeout.gd", r"scenes/screens/marsh.tscn"),  # release.json's start replaces it
]
W3D = "res://scenes/wickwater_3d.tscn"
# name, scene ("" is the title), args for the scene, seconds before it counts as hung, what a finished run prints.
# A scene with no probe of its own just runs for a while (--quit-after) and must stay clean.
RUNS = [
    ("chain", W3D, ["--chain"], 600, "PROBE RESULT PASS"),
    ("story", W3D, ["--story"], 900, "PROBE RESULT PASS"),
    ("title", "", [], 120, None),
    ("fakeout", "res://scenes/fakeout.tscn", [], 120, None),
    ("marsh", "res://scenes/marsh_arrival_3d.tscn", [], 120, None),
    ("prologue screen 1", "res://scenes/screens/m1_arrival_morning_01.tscn", [], 120, None),
    ("prologue screen 2", "res://scenes/screens/m1_sign_morning_01.tscn", [], 120, None),
    ("prologue screen 3", "res://scenes/screens/m1_lilypad_pool_morning_01.tscn", [], 120, None),
    ("prologue screen 4", "res://scenes/screens/m1_light_in_mist_morning_01.tscn", [], 120, None),
    ("overworld", "res://scenes/prologue_overworld.tscn", [], 120, None),
    ("end card", "res://scenes/end_card.tscn", [], 120, None),
    ("credits", "res://scenes/credits.tscn", [], 120, None),
    ("extras", "res://scenes/extras.tscn", [], 120, None),
    ("dev log", "res://scenes/devlog_credits.tscn", [], 120, None),
]
# Every minigame the world leads to.
RUNS += [(pathlib.Path(s).stem.replace("_", " "), s, [], 120, None) for s in sorted(set(re.findall(
    r'"scene": "(res://[^"]+)"', (ROOT / "data/minigames/spots.json").read_text(encoding="utf-8"))))]
IDLE_FRAMES = 900
RUNNER = os.path.expanduser("~/.local/share/godot/export_templates/4.7.2.stable/linux_release.x86_64")
WINDOWS = os.name == "nt"
# Godot prints this while it shuts down, once the game itself is over. With the 3D village loaded, the no-graphics renderer
# often crashes just after it, so a crash there isn't the game's; one before it still fails the run.
# ScreenChanger says it is closing too: on Windows that crash comes before Godot's own line, and takes the unwritten log with it.
CLOSING = re.compile(r"^CLOSING$|Pages in use exist at exit in PagedAllocator", re.M)
BAD = re.compile(r"SCRIPT ERROR|Parse Error|Failed loading|Failed to load|Cannot open file|No loader found|"
                 r"Resource file not found|Can't open|KitCreature: no |no longer exists|^\s*FAIL\b", re.M)


def pack_paths(path):
    return [name for name, _ in pack_entries(path)]


def pack_entries(path):
    """The files in a .pck, or in an .exe with the pack inside it: (path, True if a patch takes it out)."""
    with open(path, "rb") as f:
        start = 0
        if f.read(4) != b"GDPC":
            f.seek(-12, 2)
            end = f.tell()
            size, magic = struct.unpack("<Q4s", f.read(12))
            if magic != b"GDPC":
                sys.exit(f"{path} holds no game pack")
            start = end - size
        f.seek(start + 4)
        version = struct.unpack("<I", f.read(4))[0]
        if version < 3:
            sys.exit(f"pack format {version} is older than this script reads")
        f.seek(start + 32)
        f.seek(start + struct.unpack("<Q", f.read(8))[0])
        out = []
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            n = struct.unpack("<I", f.read(4))[0]
            name = f.read(n).rstrip(b"\0").decode().removeprefix("res://")
            f.seek(8 + 8 + 16, 1)
            out.append((name, bool(struct.unpack("<I", f.read(4))[0] & 2)))  # PACK_FILE_REMOVAL
        return out


def shipped(paths):
    """Pack names turned back into the repo's own (foo.tscn.remap, foo.png.import and foo.gdc are foo's)."""
    out = set()
    for p in paths:
        p = re.sub(r"\.(remap|import)$", "", p)
        out.add(re.sub(r"\.gdc$", ".gd", p))
    return out


def file_check(have):
    classes, problems, seen = {}, [], set()
    for p in ROOT.glob("scripts/**/*.gd"):
        m = re.search(r"^class_name (\w+)", p.read_text(encoding="utf-8"), re.M)
        if m:
            classes[m.group(1)] = p.relative_to(ROOT).as_posix()
    # The first scenes are in release.json; a folder's worth of data (districts, story) is named by the scripts.
    todo = [(r, "the start") for r in ROOTS]
    while todo:
        path, by = todo.pop()
        if path in seen or not (ROOT / path).is_file():
            continue
        if path not in have and path != "project.godot":
            if not any(by == a and re.fullmatch(b, path) for a, b in ALLOWED):
                problems.append(f"{path} (named by {by})")
                seen.add(path)
            continue
        seen.add(path)
        # The debug tools are off in the gift and hide what isn't there.
        if path.startswith("scripts/debug/") or pathlib.Path(path).suffix not in TEXT | {".godot"}:
            continue
        text = (ROOT / path).read_text(encoding="utf-8")
        if path.endswith(".gd"):
            text = re.sub(r"(?m)^\s*#.*$", "", text)
            todo += [(classes[w], path) for w in set(re.findall(r"\b[A-Z]\w+\b", text)) if w in classes]
        todo += [(m, path) for m in re.findall(r"res://([\w./-]+\w)", text)]
        if path == "lines/cutscenes.txt":  # cast general general_dark 0,2600 25
            todo += [(f"assets/creatures/{c}/{c}_live.glb", path) for c in re.findall(r"(?m)^cast \w+ (\w+)", text)]
        if path.startswith("scripts/rooms/"):  # picture("h1_market_day_01", ...): a painting on a room's wall
            todo += [(f"assets/screens/{s}/{s}_bg.jpg", path) for s in re.findall(r'\bpicture\("(\w+)"', text)]
        if path.endswith(".gd"):  # kc.creature = "frog", {"creature": "frog"}
            todo += [(f"assets/creatures/{c}/{c}_live.glb", path) for c in re.findall(r'\bcreature"?\s*:?=?\s*"(\w+)"', text)]
    # The platformer's backdrops name their houses by folder and file, without the path.
    backdrop = "scripts/minigames/platformer_backdrop.gd"
    for line in re.findall(r'"houses": (\[.*\])', (ROOT / backdrop).read_text(encoding="utf-8")):
        for house in re.findall(r'"(\w+/\w+)"', line):
            if f"assets/houses/{house}.glb" not in have:
                problems.append(f"assets/houses/{house}.glb (named by {backdrop})")
    n = 0
    for src in list((ROOT / "data/districts").glob("*.json")) + [ROOT / "data/minigames/spots.json"]:
        text = src.read_text(encoding="utf-8")
        for key, shape in (("creature", "assets/creatures/{0}/{0}_live.glb"), ("prop", "assets/creatures/props/{0}.glb"),
                           ("interior", "assets/screens/{0}/{0}_bg.jpg")):
            for name in sorted(set(re.findall(rf'"{key}": "(\w+)"', text))):
                n += 1
                path = shape.format(name)
                if (ROOT / path).is_file() and path not in have:
                    problems.append(f"{path} ({key} in {src.name})")
        # A district can also place a model by its path under assets/creatures.
        for name in sorted(set(re.findall(r'"path": "([\w/-]+\.glb)"', text))):
            path = f"assets/creatures/{name}"
            if (ROOT / path).is_file():
                n += 1
                if path not in have:
                    problems.append(f"{path} (path in {src.name})")
    print(f"files: {len(have)} in the build, {len(seen)} followed, {n} creatures, props and rooms named by the data")
    return problems


def lay_update(home, base, update):
    """Puts an update in a player's folder as the one already kept, so the game starts with it (scripts/updater.gd)."""
    folder = home / ("Godot" if WINDOWS else "godot") / "app_userdata" / "Pip FF7" / "updates"
    folder.mkdir(parents=True)
    (folder / update.name).symlink_to(update.resolve()) if not WINDOWS else shutil.copy(update, folder)
    slot = f'{{"file": "{update.name}", "size": {update.stat().st_size}, "version": {re.sub(r"[^0-9]", "", update.stem)}}}'
    (folder / "state.cfg").write_text(f'[updates]\n\nbase="{base}"\ngood={slot}\n')


def run_all(pack, runner, jobs, update=None):
    """`update`: a patch to lay over the pack, which is then a gift build kept as <its base>.exe (update.py)."""
    work = pathlib.Path(tempfile.mkdtemp(prefix="pipcheck-"))
    game = pathlib.Path(pack).resolve()
    if not WINDOWS:  # Godot opens <its own name>.pck, exe or pck alike. On Windows the .exe just runs.
        shutil.copy(runner, work / "pip")
        (work / "pip").chmod(0o755)
        (work / "pip.pck").symlink_to(game)
        game = work / "pip"
    waiting, live, failed = list(RUNS), [], []
    while waiting or live:
        while waiting and len(live) < jobs:
            name, scene, args, limit, done = waiting.pop(0)
            home = work / name.replace(" ", "_")
            home.mkdir()
            # line by line: a release build keeps its last few KB of output to itself, and Godot sometimes aborts while
            # closing, which lost the closing PROBE RESULT line and failed runs that had passed every check
            cmd = ["stdbuf", "-oL"] if not WINDOWS and shutil.which("stdbuf") else []
            cmd += [str(game), "--headless", "--fixed-fps", "60"]
            cmd += [] if done else ["--quit-after", str(IDLE_FRAMES)]
            cmd += ["--"] + ([f"--open-scene={scene}"] if scene else []) + args
            if update:
                lay_update(home, game.stem if WINDOWS else pathlib.Path(pack).stem, pathlib.Path(update))
                cmd.append("--update-url=http://127.0.0.1:9/")  # nobody there: only this update is played
            if WINDOWS:  # a windowed .exe has no output to catch
                cmd[1:1] = ["--log-file", str(home / "log.txt")]
            log = open(home / ("output.txt" if WINDOWS else "log.txt"), "w")
            env = dict(os.environ, HOME=str(home), XDG_DATA_HOME=str(home), APPDATA=str(home))
            proc = subprocess.Popen(cmd, cwd=home, env=env, stdout=log, stderr=subprocess.STDOUT)
            live.append((name, proc, time.time(), limit, done, home / "log.txt", scene))
        time.sleep(0.5)
        for item in list(live):
            name, proc, t0, limit, done, log, scene = item
            hung = proc.poll() is None and time.time() - t0 > limit
            if proc.poll() is None and not hung:
                continue
            if hung:
                proc.kill()
                proc.wait()
            live.remove(item)
            text = log.read_text(errors="replace") if log.exists() else ""
            bad = [l.strip() for l in text.splitlines() if BAD.search(l)]
            why = []
            if hung:
                why.append(f"never finished ({limit} s)")
            elif done and done not in text:
                why.append(f"didn't print '{done}' (stopped with code {proc.returncode})")
            elif not done and proc.returncode != 0 and not CLOSING.search(text):
                why.append(f"stopped with code {proc.returncode}")
            if update and "Updater: running update" not in text:
                why.append("ran without the update")
            if bad:
                why.append(f"{len(bad)} errors")
            passes = len(re.findall(r"^PASS\b", text, re.M))
            print(f"{'FAIL' if why else 'PASS'}  {name}: {time.time() - t0:.0f} s, {passes} checks passed"
                  + (f"; {', '.join(why)}; log {log}" if why else ""), flush=True)
            for line in list(dict.fromkeys(bad))[:8]:
                print(f"        {line[:220]}")
            if why:
                failed.append(name)
    if not failed:
        shutil.rmtree(work)
    return failed


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("pack")
    ap.add_argument("--runner", default=RUNNER)
    ap.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) - 1))
    ap.add_argument("--list", action="store_true", help="only the file check")
    a = ap.parse_args()
    problems = file_check(shipped(pack_paths(a.pack)))
    for p in problems:
        print(f"FAIL  missing: {p}")
    if not problems:
        print("PASS  no file the game names is missing")
    failed = [] if a.list else run_all(a.pack, a.runner, a.jobs)
    ok = not problems and not failed
    print("BUILD CHECK " + ("PASS" if ok else "FAIL"))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
