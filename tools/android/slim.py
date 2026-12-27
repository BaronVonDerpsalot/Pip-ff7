#!/usr/bin/env python3
"""Lists what one scene needs to run on its own, for a small phone build of it (build_apk.sh --only).

    python3 tools/android/slim.py res://scenes/grey/the_divide.tscn [extra/glob/* ...]

Follows what Godot must load to compile: preloads, class names and the files a scene names. A script can also load() a
path as it runs. Those are followed only in scripts of the scene's own folder, or every debug list would drag the whole
game in; name anything else it needs as an extra. Prints one path a line, .import and .uid files included.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
tracked = [Path(p) for p in subprocess.run(["git", "ls-files", "-co", "--exclude-standard"], cwd=ROOT, capture_output=True,
                                           text=True, check=True).stdout.splitlines() if (ROOT / p).is_file()]
tracked += [p.relative_to(ROOT) for p in (ROOT / "local_music").rglob("*") if p.is_file()]   # private, so git doesn't list it: name it as an extra
scripts = {p: (ROOT / p).read_text(encoding="utf-8", errors="ignore") for p in tracked if p.suffix == ".gd" and p.parts[0] == "scripts"}
classes = {m.group(1): p for p, t in scripts.items() if (m := re.search(r"^class_name (\w+)", t, re.M))}
uids = {}
for p in tracked:
    if p.suffix in (".uid", ".import", ".tscn", ".tres"):
        if m := re.search(r"uid://\w+", (ROOT / p).read_text(encoding="utf-8", errors="ignore")[:4000]):
            uids[m.group(0)] = p.with_suffix("") if p.suffix in (".uid", ".import") else p

first = Path(sys.argv[1].removeprefix("res://"))
todo = [first]
settings = (ROOT / "project.godot").read_text(encoding="utf-8")
todo += [Path(q) for q in re.findall(r'"\*?res://([^"]+)"', settings) if (ROOT / q).is_file() and "title_screen" not in q]
todo += [p for glob in sys.argv[2:] for p in tracked if p.match(glob) or str(p).startswith(glob.rstrip("*"))]
own = {Path(q).parent for q in re.findall(r'path="res://([^"]+\.gd)"', (ROOT / first).read_text(encoding="utf-8"))}
seen = set()
while todo:
    p = todo.pop()
    if p in seen or not (ROOT / p).is_file():
        continue
    seen.add(p)
    if p.suffix not in (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".material"):
        if p.suffix == ".gltf":
            todo += [p.parent / u for u in re.findall(r'"uri"\s*:\s*"([^"]+)"', (ROOT / p).read_text(encoding="utf-8"))]
        elif p.suffix in (".glb", ".fbx"):
            todo += [q for q in tracked if q.parent == p.parent and q.name.startswith(p.stem + "_")]
        imp = ROOT / f"{p}.import"
        if imp.is_file():   # materials and scripts the import uses
            todo += [Path(q) for q in re.findall(r'"res://([^"]+)"', imp.read_text(encoding="utf-8")) if not q.startswith(".godot")]
        continue
    text = (ROOT / p).read_text(encoding="utf-8", errors="ignore")
    if p.suffix != ".gd" or p.parent in own:
        todo += [Path(q) for q in re.findall(r'"res://([^"%]+)"', text)]
        todo += [uids[u] for u in re.findall(r"uid://\w+", text) if u in uids]
    if p.suffix == ".gd":
        code = re.sub(r"#.*", "", text)
        todo += [Path(q) for q in re.findall(r'(?:preload\(|extends )\s*"res://([^"]+)"', code)]
        todo += [classes[w] for w in set(re.findall(r"\b[A-Z]\w+", code)) if w in classes]
for p in sorted(seen):
    print(p)
    for side in (".import", ".uid"):
        if (ROOT / f"{p}{side}").is_file():
            print(f"{p}{side}")
