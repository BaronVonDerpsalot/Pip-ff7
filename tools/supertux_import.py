#!/usr/bin/env python3
"""Converts SuperTux community levels (.stl) into platformer minigame levels (JSON, format in
scripts/minigames/platformer_level.gd). A tool we run by hand, not used by the game (THE-174, plan in
docs/research/platformer-minigame.md, "SuperTux import plan"; how to run it: docs/recipes/platformer.md).

  python3 tools/supertux_import.py scan    --addons ADDONS/repository --tiles tiles.strf
  python3 tools/supertux_import.py convert --addons ADDONS/repository --tiles tiles.strf --out DIR ID...
  python3 tools/supertux_import.py sheet   DIR --png sheet.png
  python3 tools/supertux_import.py credits DIR

`scan` lists every level that could be converted (licence, size, what would be dropped). `convert` writes the
named levels (ids are `<addon>/<file>` as scan prints them) as JSON into DIR. `sheet` draws every JSON in DIR on
one picture. `credits` prints the credits lines for the levels in DIR.

Only data is used: no SuperTux code or art. Tiles map by attribute, not by id (solid, one-way, coin, goal,
spikes); water becomes air, ice and slopes become plain solid blocks, and badguys become a walker (stompable),
spikes, or nothing. Every level keeps its author and licence in `meta`, and a licence that isn't CC-BY, CC-BY-SA
or CC0 (GPL-only, say) is refused. Needs Pillow for `sheet`."""
from __future__ import annotations

import argparse
import json
import re
import sys
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "platformer"))
import sexp  # noqa: E402

TILE = 32  # SuperTux's tile size in pixels; one tile is one of our cells

# Tile attribute bits (SuperTux src/supertux/tile.hpp).
SOLID, UNISOLID, SLOPE = 0x1, 0x2, 0x10
ICE, WATER, HURTS, FIRE = 0x100, 0x200, 0x400, 0x800

# What a badguy object becomes. Everything not listed is dropped (flyers, shooters, bosses, scripted things).
WALKERS = {"snowball", "mriceblock", "mrbomb", "bouncingsnowball", "walkingleaf", "walking_leaf", "mrtree",
           "poisonivy", "snail", "kugelblitz", "bomb", "fish_jumping"}
SPIKE_BADGUYS = {"spiky", "sspiky", "toad_spiky"}
COIN_OBJECTS = {"coin", "heavycoin"}
SCRIPTY = {"scriptedobject", "scripted-object", "script", "platform", "path", "dispenser", "trampoline",
           "door", "rock"}
OBJECT_NAMES_IGNORED = {"tilemap", "background", "gradient", "music", "camera", "ambient-light", "name", "sector",
                        "spawnpoint", "particles", "particle-system", "particle-system-custom", "infoblock",
                        "decal", "ambient-sound", "secretarea", "sequencetrigger", "level-time", "lantern",
                        "firefly", "torch", "text", "textscroller", "magicblock", "skydive"}

OK_LICENCE = re.compile(r"cc[ -]?by|cc0|attribution|creative commons", re.I)


# --- tileset ---------------------------------------------------------------------------------------------

class Tileset:
    """Maps a tile id to one of our cell characters, by the tile's attributes."""

    def __init__(self, strf: Path):
        tree = sexp.parse(strf.read_text(encoding="utf-8", errors="replace"))
        self.classes: dict[int, str] = {}
        for tile in sexp.children(tree, "tile"):
            tid = sexp.value(tile, "id")
            if tid is None:
                continue
            flags = 0
            for prop, bit in (("solid", SOLID), ("unisolid", UNISOLID), ("hurts", HURTS), ("water", WATER),
                              ("ice", ICE), ("fire", FIRE)):
                if sexp.value(tile, prop) is True:
                    flags |= bit
            if sexp.value(tile, "unisolid") is True:
                flags |= SOLID
            obj = sexp.value(tile, "object-name")
            self.classes[tid] = self._classify(flags, obj, tid)
        for block in sexp.children(tree, "tiles"):
            ids = sexp.child(block, "ids")
            attrs = sexp.child(block, "attributes")
            if not ids:
                continue
            for i, tid in enumerate(ids[1:]):
                if tid == 0:
                    continue
                flags = attrs[1 + i] if attrs and 1 + i < len(attrs) else 0
                self.classes[tid] = self._classify(flags, None, tid)

    @staticmethod
    def _classify(flags: int, obj: str | None, tid: int) -> str:
        if obj == "coin":
            return "c"
        if obj == "sequencetrigger":
            return "F" if tid == 133 else "."
        if obj == "invisible_block":
            return "."
        if flags & HURTS:
            return "^"
        if flags & WATER:
            return "."
        if flags & SOLID and flags & UNISOLID:
            return "="
        if flags & SOLID:
            return "#"
        return "."

    def char(self, tid: int) -> str | None:
        """The cell character for a tile id, '.' for air, None if the id isn't in the tileset."""
        if tid == 0:
            return "."
        return self.classes.get(tid)


# --- add-ons ---------------------------------------------------------------------------------------------

def read_nfo(zf: zipfile.ZipFile) -> dict:
    for name in zf.namelist():
        if name.endswith(".nfo"):
            tree = sexp.parse(zf.read(name).decode("utf-8", errors="replace"))
            return {k: sexp.value(tree, k) for k in ("id", "title", "author", "license", "type", "version")}
    return {}


def level_entries(zf: zipfile.ZipFile):
    for name in zf.namelist():
        if name.endswith(".stl") and "worldmap" not in name.lower():
            yield name


def licence_ok(text: str | None) -> bool:
    """CC-BY, CC-BY-SA or CC0 (alone or as one option of a dual licence); GPL-only doesn't count."""
    return bool(text and OK_LICENCE.search(text))


# --- converting one level --------------------------------------------------------------------------------

def convert_level(text: str, tileset: Tileset) -> dict:
    """Returns {rows, title, author, licence, stats}. Raises ValueError if the level has no usable main sector."""
    tree = sexp.parse(text)
    if sexp.head(tree) != "supertux-level":
        raise ValueError("not a supertux-level")
    sector = None
    for s in sexp.children(tree, "sector"):
        if sexp.value(s, "name") == "main":
            sector = s
    if sector is None:
        raise ValueError("no main sector")
    stats = {"unknown_tiles": 0, "nonzero_tiles": 0, "dropped": {}, "walkers": 0, "spikes_objs": 0, "coins": 0}

    # Solid tilemaps first, so the grid size comes from them.
    maps = sexp.children(sector, "tilemap")
    solid_maps = [m for m in maps if sexp.value(m, "solid") is True]
    if not solid_maps:
        raise ValueError("no solid tilemap")
    width = max(sexp.value(m, "width", 0) for m in solid_maps)
    height = max(sexp.value(m, "height", 0) for m in solid_maps)
    grid = [["."] * width for _ in range(height)]
    priority = "F^#=c"

    def place(cx: int, row: int, ch: str):
        if 0 <= cx < width and 0 <= row < height:
            cur = grid[row][cx]
            if cur == ".":
                grid[row][cx] = ch
            elif ch in priority and cur in priority and priority.index(ch) < priority.index(cur):
                grid[row][cx] = ch

    for m in maps:
        tiles = sexp.child(m, "tiles")
        w = sexp.value(m, "width", 0)
        is_solid = sexp.value(m, "solid") is True
        if not tiles or w == 0:
            continue
        for i, tid in enumerate(tiles[1:]):
            if not isinstance(tid, int) or tid == 0:
                continue
            ch = tileset.char(tid)
            if is_solid:
                stats["nonzero_tiles"] += 1
                if ch is None:
                    stats["unknown_tiles"] += 1
            if ch is None or ch == ".":
                continue
            if not is_solid and ch not in "c":
                continue  # a background layer's scenery doesn't count
            place(i % w, i // w, ch)

    def ground_row(cx: int, row: int) -> int | None:
        """The row an object at (cx, row) ends up on: the cell just above the first floor at or below it."""
        if not 0 <= cx < width:
            return None
        row = max(0, min(row, height - 1))
        while row > 0 and grid[row][cx] in "#=":  # started inside a block: climb out
            row -= 1
        for r in range(row, min(row + 8, height)):
            if grid[r][cx] in "#=":
                return r - 1 if r - 1 >= 0 else None
        return None

    walkers: list[tuple[int, int]] = []
    spikes: list[tuple[int, int]] = []
    coins: list[tuple[int, int]] = []
    spawn = None
    for obj in sector[1:]:
        name = sexp.head(obj)
        if name is None or name in OBJECT_NAMES_IGNORED and name != "spawnpoint":
            continue
        if name == "spawnpoint":
            if sexp.value(obj, "name") == "main":
                spawn = (int(sexp.value(obj, "x", 0)) // TILE, int(sexp.value(obj, "y", 0)) // TILE)
            continue
        x, y = sexp.value(obj, "x"), sexp.value(obj, "y")
        if not isinstance(x, (int, float)) or not isinstance(y, (int, float)):
            stats["dropped"][name] = stats["dropped"].get(name, 0) + 1
            continue
        cx, row = int((x + TILE / 2) // TILE), int((y + TILE / 2) // TILE)
        if name in WALKERS:
            walkers.append((cx, row))
        elif name in SPIKE_BADGUYS:
            spikes.append((cx, row))
        elif name in COIN_OBJECTS:
            coins.append((cx, row))
        else:
            stats["dropped"][name] = stats["dropped"].get(name, 0) + 1

    for cx, row in coins:
        place(cx, row, "c")
    for cx, row in spikes:
        r = ground_row(cx, row)
        if r is not None and grid[r][cx] == ".":
            grid[r][cx] = "^"
    for cx, row in walkers:
        r = ground_row(cx, row)
        if r is not None and grid[r][cx] == ".":
            grid[r][cx] = "w"
            stats["walkers"] += 1

    # The goal: the leftmost column of end-of-level trigger tiles, lowered to the ground. A flag per tile would
    # be a forest of flags.
    goal_cells = [(c, r) for r in range(height) for c in range(width) if grid[r][c] == "F"]
    for c, r in goal_cells:
        grid[r][c] = "."
    goal_source = "tile"
    if goal_cells:
        gc = min(c for c, _ in goal_cells)
        gr = max(r for c, r in goal_cells if c == gc)
    else:
        goal_source = "fallback"
        gc = max((c for c in range(width) for r in range(height) if grid[r][c] == "#"), default=width - 1)
        gr = 0
    r = ground_row(gc, gr)
    if r is None:  # nothing under it: look for the nearest ground in the same column, else drop the flag in
        col = [rr for rr in range(height) if grid[rr][gc] in "#="]
        r = (min(col) - 1) if col else height - 2
    grid[max(r, 0)][gc] = "F"

    # Where Pip starts.
    if spawn is None:
        spawn = (1, 0)
    sc = min(max(spawn[0], 0), width - 1)
    sr = ground_row(sc, spawn[1])
    if sr is None:
        sr = max(spawn[1], 0)
    if grid[sr][sc] == ".":
        grid[sr][sc] = "S"
    else:
        grid[max(sr - 1, 0)][sc] = "S"

    stats["coins"] = sum(row.count("c") for row in grid)
    stats["spikes_objs"] = sum(row.count("^") for row in grid)
    stats["goal"] = goal_source
    return {
        "rows": ["".join(r) for r in grid],
        "title": sexp.value(tree, "name", ""),
        "author": sexp.value(tree, "author", ""),
        "licence": sexp.value(tree, "license", ""),
        "stats": stats,
    }


# --- commands --------------------------------------------------------------------------------------------

def iter_levels(addons: Path):
    for zpath in sorted(addons.glob("*.zip")):
        try:
            zf = zipfile.ZipFile(zpath)
        except zipfile.BadZipFile:
            continue
        nfo = read_nfo(zf)
        if nfo.get("type") == "languagepack":
            continue
        for name in level_entries(zf):
            yield zpath, zf, nfo, name


def cmd_scan(args) -> None:
    tileset = Tileset(Path(args.tiles))
    print("id\tcols x rows\twalkers\tspikes\tcoins\tunknown%\tdropped\tgoal\tlicence\ttitle")
    for zpath, zf, nfo, name in iter_levels(Path(args.addons)):
        text = zf.read(name).decode("utf-8", errors="replace")
        try:
            lv = convert_level(text, tileset)
        except Exception as err:  # noqa: BLE001
            print(f"{zpath.stem}/{Path(name).name}\tERROR {err}")
            continue
        licence = lv["licence"] or nfo.get("license") or ""
        if not licence_ok(licence):
            continue
        st = lv["stats"]
        unknown = 100.0 * st["unknown_tiles"] / max(st["nonzero_tiles"], 1)
        dropped = ",".join(f"{k}:{v}" for k, v in sorted(st["dropped"].items()))
        print(f"{zpath.stem}/{Path(name).name}\t{len(lv['rows'][0])}x{len(lv['rows'])}\t{st['walkers']}\t{st['spikes_objs']}"
              f"\t{st['coins']}\t{unknown:.1f}\t{dropped}\t{st['goal']}\t{licence}\t{lv['title']}")


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def cmd_convert(args) -> None:
    tileset = Tileset(Path(args.tiles))
    wanted = set(args.ids)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    done = set()
    for zpath, zf, nfo, name in iter_levels(Path(args.addons)):
        lid = f"{zpath.stem}/{Path(name).name}"
        if lid not in wanted:
            continue
        lv = convert_level(zf.read(name).decode("utf-8", errors="replace"), tileset)
        licence = lv["licence"] or nfo.get("license") or ""
        if not licence_ok(licence):
            print(f"refused {lid}: licence {licence!r} isn't CC-BY, CC-BY-SA or CC0")
            continue
        author = lv["author"] or nfo.get("author") or "unknown"
        data = {
            "format": 1,
            "meta": {
                "id": slug(f"{zpath.stem}-{Path(name).stem}"),
                "title": lv["title"] or Path(name).stem,
                "author": author,
                "licence": licence,
                "source": f"SuperTux add-on \"{nfo.get('title', zpath.stem)}\" ({nfo.get('id', zpath.stem)}), "
                          f"{name}; https://github.com/SuperTux/addons",
                "version": 1,
                "converted_by": "tools/supertux_import.py",
            },
            "rows": lv["rows"],
        }
        path = out / f"{data['meta']['id']}.json"
        path.write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")
        done.add(lid)
        print("wrote", path)
    for missing in sorted(wanted - done):
        print("not written:", missing)


COLOURS = {"#": (122, 88, 54), "=": (190, 150, 90), "^": (235, 235, 245), "c": (250, 200, 40),
           "w": (200, 60, 120), "F": (60, 190, 90), "S": (70, 130, 240)}


def cmd_sheet(args) -> None:
    from PIL import Image, ImageDraw  # imported here so the other commands don't need Pillow

    files = sorted(Path(args.dir).glob("*.json"))
    levels = [json.loads(f.read_text(encoding="utf-8")) for f in files]
    sheet_w = 1500
    strips = []
    for n, lv in enumerate(levels, 1):
        rows = lv["rows"]
        w, h = len(rows[0]), len(rows)
        scale = max(3, min(10, (sheet_w - 20) // w))
        meta = lv["meta"]
        label_h = 34
        img = Image.new("RGB", (sheet_w, h * scale + label_h + 12), (238, 244, 248))
        d = ImageDraw.Draw(img)
        d.text((8, 4), f"{n}. {meta['title']}   by {meta['author']}   [{meta['licence']}]", fill=(20, 20, 30))
        d.text((8, 18), f"{meta['id']}   {w} x {h} cells   {sum(r.count('w') for r in rows)} walkers, "
                        f"{sum(r.count('c') for r in rows)} coins", fill=(80, 80, 90))
        oy = label_h
        d.rectangle((8, oy, 8 + w * scale, oy + h * scale), fill=(190, 222, 238))
        for r, row in enumerate(rows):
            for c, ch in enumerate(row):
                col = COLOURS.get(ch)
                if col is None:
                    continue
                x0, y0 = 8 + c * scale, oy + r * scale
                if ch == "=":
                    d.rectangle((x0, y0, x0 + scale - 1, y0 + max(1, scale // 3)), fill=col)
                elif ch in "cwSF^":
                    pad = max(0, scale // 5)
                    d.ellipse((x0 + pad, y0 + pad, x0 + scale - 1 - pad, y0 + scale - 1 - pad), fill=col) if ch != "^" else \
                        d.polygon([(x0, y0 + scale - 1), (x0 + scale // 2, y0), (x0 + scale - 1, y0 + scale - 1)], fill=col)
                else:
                    d.rectangle((x0, y0, x0 + scale - 1, y0 + scale - 1), fill=col)
        strips.append(img)
    total_h = sum(s.height for s in strips) + 6 * len(strips)
    sheet = Image.new("RGB", (sheet_w, total_h), (255, 255, 255))
    y = 0
    for s in strips:
        sheet.paste(s, (0, y))
        y += s.height + 6
    sheet.save(args.png)
    print("wrote", args.png, sheet.size)


def cmd_credits(args) -> None:
    for f in sorted(Path(args.dir).glob("*.json")):
        meta = json.loads(f.read_text(encoding="utf-8"))["meta"]
        if meta.get("converted_by"):
            print(f"{meta['title']}, by {meta['author']} ({meta['licence']})")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    for name in ("scan", "convert"):
        p = sub.add_parser(name)
        p.add_argument("--addons", required=True, help="the SuperTux/addons repo's repository/ folder (zips)")
        p.add_argument("--tiles", required=True, help="SuperTux's data/images/tiles.strf")
        if name == "convert":
            p.add_argument("--out", required=True)
            p.add_argument("ids", nargs="+")
    p = sub.add_parser("sheet")
    p.add_argument("dir")
    p.add_argument("--png", required=True)
    p = sub.add_parser("credits")
    p.add_argument("dir")
    args = ap.parse_args()
    {"scan": cmd_scan, "convert": cmd_convert, "sheet": cmd_sheet, "credits": cmd_credits}[args.cmd](args)


if __name__ == "__main__":
    main()
