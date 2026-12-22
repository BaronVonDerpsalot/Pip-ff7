#!/usr/bin/env python3
"""Christine's updates: keeps the build she was given and publishes what has changed since. docs/recipes/updates.md.

    python3 tools/build/update.py stamp                  before exporting the gift build (the build scripts do this)
    python3 tools/build/update.py keep <gift exe>        after exporting it (the build scripts do this too)
    python3 tools/build/update.py given [<base>]         "this is the one Christine has" (newest kept if not named)
    python3 tools/build/update.py patch [--godot <exe>]  what changed since that one, ready to upload
"""
import argparse
import datetime
import glob
import hashlib
import json
import os
import pathlib
import shutil
import subprocess
import sys

from check_build import pack_paths

ROOT = pathlib.Path(__file__).resolve().parents[2]
STAMP = ROOT / "update_base.json"
BUILDS = ROOT.parent / "builds"
BASES = BUILDS / "gift-base"
OUT = BUILDS / "updates"
TAG = "gift-updates"
MANIFEST = f"https://github.com/BaronVonDerpsalot/Pip-ff7/releases/download/{TAG}/update.json"


def now():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp():
    STAMP.write_text(json.dumps({"base": now().strftime("%Y%m%d-%H%M%S"), "manifest": MANIFEST}) + "\n")


def keep(exe):
    base = json.loads(STAMP.read_text())["base"]
    BASES.mkdir(parents=True, exist_ok=True)
    shutil.copy(exe, BASES / f"{base}.exe")
    shutil.copy(STAMP, BASES / f"{base}.json")
    print(f"kept build {base} in {BASES}")


def given(base):
    if not base:
        kept = sorted(p.stem for p in BASES.glob("*.exe"))
        if not kept:
            sys.exit(f"no kept build in {BASES}: run the build first")
        base = kept[-1]
    if not (BASES / f"{base}.exe").is_file():
        sys.exit(f"no kept build {base} in {BASES}")
    (BASES / "given.txt").write_text(base + "\n")
    print(f"Christine has build {base}; updates are made against it")


def find_godot(named):
    named = named or os.environ.get("GODOT")
    found = [named] if named else sorted(glob.glob(r"C:\Games\Godot\Godot_v4.7*_win64_console.exe"))
    return found[-1] if found else "godot"


def patch(godot, allow_music):
    marker = BASES / "given.txt"
    if not marker.is_file():
        sys.exit("say which build Christine has first: update.py given")
    base = marker.read_text().strip()
    exe = BASES / f"{base}.exe"
    OUT.mkdir(parents=True, exist_ok=True)
    version = int(now().strftime("%y%m%d%H%M"))
    out = OUT / f"update-{version}.pck"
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
    if not out.is_file():
        sys.exit("the export made no patch: read the lines above")
    files = pack_paths(out)
    music = [f for f in files if f.startswith("local_music/")]
    if music and not allow_music:
        out.unlink()
        sys.exit(f"STOPPED: the patch would put {len(music)} local_music files on a public page ({music[0]} ...). "
                 "Check their licence, then run again with --allow-music.")
    if any("christine." in f or "christine_qr" in f or f.startswith("private/") for f in files):
        out.unlink()
        sys.exit("STOPPED: the patch holds the private film or QR code. It must never be published: move it out of the project.")
    for f in files:
        if f in ("project.binary", "scripts/updater.gdc", "scripts/updater.gd"):
            print(f"note: {f} changed. Settings, autoloads, input keys and the updater itself only change with a "
                  "new full build.")
    manifest = {"base": base, "version": version, "url": out.name, "size": out.stat().st_size,
                "sha256": hashlib.sha256(out.read_bytes()).hexdigest()}
    (OUT / "update.json").write_text(json.dumps(manifest, indent=1) + "\n")
    print(f"\n{len(files)} changed files, {manifest['size'] / 1e6:.1f} MB")
    print(f"Upload both to the '{TAG}' release (public), the pack first:\n  {out}\n  {OUT / 'update.json'}")
    print(f"  gh release upload {TAG} \"{out}\"\n  gh release upload {TAG} \"{OUT / 'update.json'}\" --clobber")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["stamp", "keep", "given", "patch"])
    ap.add_argument("what", nargs="?")
    ap.add_argument("--godot")
    ap.add_argument("--allow-music", action="store_true")
    a = ap.parse_args()
    if a.command == "stamp":
        stamp()
    elif a.command == "keep":
        keep(a.what or sys.exit("name the gift exe"))
    elif a.command == "given":
        given(a.what)
    else:
        patch(a.godot, a.allow_music)


main()
