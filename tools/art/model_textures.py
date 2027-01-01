#!/usr/bin/env python3
"""Sets how the 3D models' pictures are stored: packed for the graphics card (Basis Universal), with smaller copies for far away.

    python3 tools/art/model_textures.py            # fix every one that isn't, then run Godot's --import
    python3 tools/art/model_textures.py --check     # only list them; exit 1 if there are any

A 1024 px picture then takes 1.3 MB of video memory, not 5.3. Why this kind and not another: docs/recipes/loading.md.
Pictures that scripts read as data (palettes, area maps) are left alone.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
FOLDERS = ["creatures", "new_models", "houses", "rooms", "props", "mole", "pip/hat", "giant"]
# A picture out of a .glb (barrel_0.jpg, frog_live_frog_base.png), or another skin for one.
MODEL = re.compile(r"(_\d+|_base)\.(png|jpe?g)$|/skins/[^/]+\.png$")
DATA = re.compile(r"/palettes/|/repaint/|_areas\.png$")
WANT = {"compress/mode": "4", "compress/uastc_level": "0", "compress/rdo_quality_loss": "0.0", "mipmaps/generate": "true", "detect_3d/compress_to": "0"}


def size(path):
    """(width, height) from the file's own header, so this needs nothing installed."""
    raw = path.read_bytes()
    if raw[:8] == b"\x89PNG\r\n\x1a\n":
        return int.from_bytes(raw[16:20], "big"), int.from_bytes(raw[20:24], "big")
    at = 2
    while at < len(raw) - 9:
        kind, length = raw[at + 1], int.from_bytes(raw[at + 2:at + 4], "big")
        if 0xC0 <= kind <= 0xCF and kind not in (0xC4, 0xC8, 0xCC):
            return int.from_bytes(raw[at + 7:at + 9], "big"), int.from_bytes(raw[at + 5:at + 7], "big")
        at += 2 + length
    return 0, 0


def wrong():
    for folder in FOLDERS:
        for imp in sorted((ROOT / "assets" / folder).rglob("*.import")):
            rel = imp.relative_to(ROOT).as_posix()[:-len(".import")]
            source = ROOT / rel
            if not MODEL.search(rel) or DATA.search(rel) or not source.exists():
                continue
            w, h = size(source)
            if min(w, h) < 256 or w % 4 or h % 4:   # the card's blocks are 4 by 4; tiny ones save nothing
                continue
            text = imp.read_text(encoding="utf-8")
            new = text
            for key, value in WANT.items():
                new = re.sub(rf"^{re.escape(key)}=.*$", f"{key}={value}", new, flags=re.M)
            if new != text:
                yield rel, imp, new


def main():
    todo = list(wrong())
    for rel, imp, new in todo:
        print(rel)
        if "--check" not in sys.argv:
            imp.write_text(new, encoding="utf-8", newline="\n")
    print(f"{len(todo)} model pictures {'to set' if '--check' in sys.argv else 'set'}")
    sys.exit(1 if todo and "--check" in sys.argv else 0)


main()
