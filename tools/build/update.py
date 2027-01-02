#!/usr/bin/env python3
"""Christine's updates: keeps the build she was given and publishes what has changed since. docs/recipes/updates.md.

    python3 tools/build/update.py stamp                  before exporting the gift build (the build scripts do this)
    python3 tools/build/update.py keep <gift exe>        after exporting it (the build scripts do this too)
    python3 tools/build/update.py given [<base or exe>]  "this is the one Christine has" (newest kept if not named)
    python3 tools/build/update.py patch [--godot <exe>]  what changed since that one, played through, ready to send
    python3 tools/build/update.py send                   puts the last patch where her game finds it. Asks first.

Add --android for her phone's copy, which has its own builds, patches and manifest (docs/recipes/updates.md).
"""
import argparse
import datetime
import filecmp
import glob
import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys
import time
import urllib.request
import webbrowser

from check_build import RUNNER, pack_entries, run_all

ROOT = pathlib.Path(__file__).resolve().parents[2]
STAMP = ROOT / "update_base.json"
BUILDS = ROOT.parent / "builds"
BASES = BUILDS / "gift-base"
OUT = BUILDS / "updates"
TAG = "gift-updates"
REPO = "BaronVonDerpsalot/Pip-ff7"
ANDROID = False
EXT = ".exe"                 # what a kept build is: the Windows .exe, or for the phone the pack inside the APK
NAME = "update"              # the manifest is <NAME>.json, the patches <NAME>-<version>.pck
MANIFEST = f"https://github.com/{REPO}/releases/download/{TAG}/update.json"
BUILD_APK = ROOT / "tools/android/build_apk.sh"


def for_android():
    global ANDROID, EXT, NAME, MANIFEST, BASES, OUT
    ANDROID, EXT, NAME = True, ".pck", "update-android"
    MANIFEST = f"https://github.com/{REPO}/releases/download/{TAG}/{NAME}.json"
    BASES = pathlib.Path(os.environ.get("PIP_ANDROID_BASE") or BUILDS / "android-base").resolve()
    OUT = BUILDS / "updates-android"


def now():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp():
    STAMP.write_text(json.dumps({"base": now().strftime("%Y%m%d-%H%M%S"), "manifest": MANIFEST}) + "\n")


def keep(exe):
    base = json.loads(STAMP.read_text())["base"]
    BASES.mkdir(parents=True, exist_ok=True)
    shutil.copy(exe, BASES / f"{base}{EXT}")
    shutil.copy(STAMP, BASES / f"{base}.json")
    commit = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    (BASES / f"{base}.commit").write_text(commit + "\n")
    print(f"kept build {base} in {BASES}")


def given(base):
    if not base:
        kept = sorted(p.stem for p in BASES.glob(f"*{EXT}"))
        if not kept:
            sys.exit(f"no kept build in {BASES}: run the build first")
        base = kept[-1]
    elif base.lower().endswith(EXT):  # the very file she was given, off a stick or a share
        same = [p.stem for p in BASES.glob(f"*{EXT}") if filecmp.cmp(p, base, shallow=False)]
        if not same:
            sys.exit(f"{base} is none of the kept builds in {BASES}, so no update can be made for it")
        base = same[0]
    if not (BASES / f"{base}{EXT}").is_file():
        sys.exit(f"no kept build {base} in {BASES}")
    (BASES / "given.txt").write_text(base + "\n")
    print(f"Christine has build {base}; updates are made against it")


def find_godot(named):
    named = named or os.environ.get("GODOT")
    found = [named] if named else sorted(glob.glob(r"C:\Games\Godot\Godot_v4.7*_win64_console.exe"))
    return found[-1] if found else "godot"


def her_build():
    marker = BASES / "given.txt"
    if not marker.is_file():
        sys.exit("say which build Christine has first: update.py given")
    base = marker.read_text().strip()
    if not (BASES / f"{base}{EXT}").is_file():
        sys.exit(f"Christine has build {base}, but it is gone from {BASES}: no update can be made for it")
    return base


def export_patch(godot, base, exe, out):
    before = STAMP.read_bytes() if STAMP.is_file() else None
    try:
        shutil.copy(BASES / f"{base}.json", STAMP)   # her own stamp, so it isn't part of the patch
        subprocess.run([sys.executable, ROOT / "tools/build/set_regions.py"], check=True)
        run = [find_godot(godot), "--headless", "--path", ROOT]
        for _ in range(2):
            subprocess.run(run + ["--import"], check=True)
        subprocess.run(run + ["--export-patch", "Windows Gift", out, "--patches", exe], check=True)
    finally:
        if before is None:
            STAMP.unlink(missing_ok=True)
        else:
            STAMP.write_bytes(before)


def keeps_her_game(godot):
    """Her saves still open, nothing in them is gone, and nothing new pulls the story back (docs/recipes/world-rules.md)."""
    rules = subprocess.run([sys.executable, ROOT / "tools/world_rules/check.py", "--update"])
    saves = subprocess.run([sys.executable, ROOT / "tools/run_tests.py", "old_saves"],
                           env=dict(os.environ, GODOT=str(find_godot(godot))))
    if rules.returncode or saves.returncode:
        sys.exit("STOPPED: this version would spoil the game she has already played (see above). Nothing is ready to send.")


def patch(godot, allow_music, play, runner):
    base = her_build()
    exe = BASES / f"{base}{EXT}"
    (OUT / f"{NAME}.json").unlink(missing_ok=True)  # so a patch that fails below can't leave an older one to be sent
    OUT.mkdir(parents=True, exist_ok=True)
    version = int(now().strftime("%y%m%d%H%M"))
    out = OUT / f"{NAME}-{version}.pck"
    keeps_her_game(godot)
    if ANDROID:
        # The phone's copy is prepared in a throwaway copy of the project, so the script that built it exports the patch.
        subprocess.run(["bash", BUILD_APK, "--patch", BASES / base, out], check=True,
                       env=dict(os.environ, GODOT=find_godot(godot)))
    else:
        export_patch(godot, base, exe, out)
    if not out.is_file():
        sys.exit("the export made no patch: read the lines above")
    entries = pack_entries(out)
    files = [f for f, gone in entries if not gone]
    lost = [f for f, gone in entries if gone]
    # This checkout lacks sounds her copy has (local_music/ is not in git): the patch would silence them.
    quiet = [f for f in lost if f.startswith("local_music/")]
    if quiet:
        out.unlink()
        sys.exit(f"STOPPED: the patch would delete {len(quiet)} local_music files from her game ({quiet[0]} ...). "
                 "Make it where her build was made, with local_music/ in place.")
    music = [f for f in files if f.startswith("local_music/")]
    if music and not allow_music:
        out.unlink()
        sys.exit(f"STOPPED: the patch would put {len(music)} local_music files on a public page ({music[0]} ...). "
                 "Check their licence, then run again with --allow-music.")
    if any("christine." in f or "christine_qr" in f or "christmas_present" in f or f.startswith("private/") for f in files):
        out.unlink()
        sys.exit("STOPPED: the patch holds the private film or QR code. It must never be published: move it out of the project.")
    for f in files:
        if f in ("project.binary", "scripts/updater.gdc", "scripts/updater.gd"):
            print(f"note: {f} changed. Settings, autoloads, input keys and the updater itself only change with a "
                  "new full build.")
    if play:
        print("\nPlaying her game with the update in it (a few minutes) ...", flush=True)
        failed = run_all(exe, runner, max(1, (os.cpu_count() or 2) - 1), out)
        if failed:
            sys.exit(f"STOPPED: the updated game failed at: {', '.join(failed)}. Nothing is ready to send.")
    manifest = {"base": base, "version": version, "url": out.name, "size": out.stat().st_size,
                "sha256": hashlib.sha256(out.read_bytes()).hexdigest()}
    (OUT / f"{NAME}.json").write_text(json.dumps(manifest, indent=1) + "\n")
    print(f"\n{len(files)} changed files, {len(lost)} taken out, {manifest['size'] / 1e6:.1f} MB: {out}")
    print("Nothing has been sent. To put it in Christine's game:  python3 tools/build/update.py send" + (" --android" if ANDROID else ""))


def send():
    """Only for the user, or on his yes for this very update."""
    manifest = OUT / f"{NAME}.json"
    if not manifest.is_file():
        sys.exit("no patch is ready: run update.py patch first")
    info = json.loads(manifest.read_text())
    pack = OUT / info["url"]
    if info["base"] != her_build():
        sys.exit(f"this patch is for build {info['base']}, not the one she has: run update.py patch again")
    if not pack.is_file() or hashlib.sha256(pack.read_bytes()).hexdigest() != info["sha256"]:
        sys.exit(f"{pack} is not the file the check passed: run update.py patch again")
    print(f"Update {info['version']}, {info['size'] / 1e6:.1f} MB, for build {info['base']}.")
    print("This goes on a public page, and Christine's game fetches it by itself the next time she starts it.")
    try:
        answer = input("Type SEND to send it, anything else to stop: ")
    except EOFError:
        answer = ""
    if answer.strip() != "SEND":
        sys.exit("Not sent.")
    gh = shutil.which("gh")
    if gh and subprocess.run([gh, "auth", "status"], capture_output=True).returncode == 0:
        if subprocess.run([gh, "release", "view", TAG, "-R", REPO], capture_output=True).returncode:
            subprocess.run([gh, "release", "create", TAG, "-R", REPO, "--latest=false", "--title", "Game updates",
                            "--notes", "Fetched by the game itself."], check=True)
        # The pack first: the manifest must never name a file that isn't there yet.
        for f in (pack, manifest):
            subprocess.run([gh, "release", "upload", TAG, str(f), "-R", REPO, "--clobber"], check=True)
    else:
        there = published(MANIFEST) is not None
        page = f"https://github.com/{REPO}/releases/" + (f"edit/{TAG}" if there else f"new?tag={TAG}&title=Game+updates")
        print(f"\nThe gh program isn't set up here, so upload by hand on the page that opens:\n  {page}")
        print(f"1. Drop in {pack.name} and wait for it to finish.\n2. Delete the old {NAME}.json there, if any, and drop in "
              f"the new one.\n3. Save.\nBoth are in {OUT}")
        webbrowser.open(page)
        if hasattr(os, "startfile"):
            os.startfile(OUT)
        input("Press Enter when it is saved: ")
    for _ in range(12):
        got = published(MANIFEST)
        if got is not None and json.loads(got) == info:
            data = published(MANIFEST.rsplit("/", 1)[0] + "/" + info["url"])
            if data is not None and hashlib.sha256(data).hexdigest() == info["sha256"]:
                subprocess.run([sys.executable, ROOT / "tools/world_rules/check.py", "--given"])
                print("Commit tools/world_rules/given.json: it is what the next update must keep.")
                print("\nSent. She gets it by starting the game, closing it, and starting it again.")
                return
        time.sleep(5)
    sys.exit("The page doesn't have both files as they are here. Her game is safe, but the update won't arrive: "
             "check the page and run send again.")


def published(url):
    try:
        with urllib.request.urlopen(url, timeout=60) as reply:
            return reply.read()
    except OSError:
        return None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["stamp", "keep", "given", "patch", "send"])
    ap.add_argument("what", nargs="?")
    ap.add_argument("--godot")
    ap.add_argument("--allow-music", action="store_true")
    ap.add_argument("--no-play", action="store_true", help="skip playing the updated game")
    ap.add_argument("--runner", help="not on Windows: Godot's Linux release template")
    ap.add_argument("--android", action="store_true", help="her phone's copy")
    a = ap.parse_args()
    if a.android:
        for_android()
    if a.command == "stamp":
        stamp()
    elif a.command == "keep":
        keep(a.what or sys.exit("name the gift exe"))
    elif a.command == "given":
        given(a.what)
    elif a.command == "patch":
        patch(a.godot, a.allow_music, not a.no_play, a.runner or RUNNER)
    else:
        send()


if __name__ == "__main__":
    main()
