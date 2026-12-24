#!/usr/bin/env python3
"""Puts the private film, QR code and bluebell figure beside the Windows builds, converting the film if need be. docs/recipes/extras.md.

    python3 tools/build/private_film.py          (the build scripts run this)

Looks for christine and christmas_present (.ogv / .mp4 / .mov / .mkv / .webm) in ../private/ (next to the repo, outside git). Anything but .ogv
is converted with ffmpeg, because Godot only plays Ogg Theora. The newest of them wins. christine_qr.png, the QR code,
and bluebell_figure.glb are
copied as they are. Nothing here is fatal: with any of them missing, the build goes on without it.
"""
import pathlib
import shutil
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
PRIVATE = ROOT.parent / "private"
BUILDS = ROOT.parent / "builds"
KINDS = (".ogv", ".mp4", ".mov", ".mkv", ".webm")


def beside_the_builds(file):
    for name in ("windows-gift", "windows"):
        if (BUILDS / name).is_dir():
            shutil.copy(file, BUILDS / name / file.name)
            print(f"{file.name} copied to {BUILDS / name}")


def film(name, what):
    found = [p for p in PRIVATE.glob("*") if p.stem.lower() == name and p.suffix.lower() in KINDS]
    ready = PRIVATE / f"{name}.ogv"
    if not found:
        print(f"no {what}: put {name}.mp4 in {PRIVATE} and build again")
        return
    source = max(found, key=lambda p: p.stat().st_mtime)
    if source != ready:
        ffmpeg = shutil.which("ffmpeg")
        if not ffmpeg:
            print(f"*** FILM NOT ADDED: {source.name} needs ffmpeg to convert it (winget install ffmpeg), then build again")
            return
        part = PRIVATE / "converting.ogv"
        print(f"converting {source.name} (a few minutes for a long one)")
        done = subprocess.run([ffmpeg, "-y", "-v", "error", "-i", str(source),
                               "-vf", "scale='min(1920,iw)':-2,format=yuv420p", "-c:v", "libtheora", "-q:v", "7",
                               "-c:a", "libvorbis", "-q:a", "5", "-ac", "2", str(part)])
        if done.returncode != 0:
            print("*** FILM NOT ADDED: ffmpeg could not convert it, see above")
            return
        part.replace(ready)
    beside_the_builds(ready)


film("christine", "private film")
film("christmas_present", "video present")
if (PRIVATE / "christine_qr.png").is_file():
    beside_the_builds(PRIVATE / "christine_qr.png")
else:
    print(f"no QR code: put christine_qr.png in {PRIVATE} and build again")
if (PRIVATE / "bluebell_figure.glb").is_file():
    beside_the_builds(PRIVATE / "bluebell_figure.glb")
