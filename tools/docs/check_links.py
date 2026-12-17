#!/usr/bin/env python3
"""Check file references in CLAUDE.md and docs/.

Usage: python3 tools/docs/check_links.py   (run from anywhere; exits 1 if anything is broken)

Two checks:
1. Relative markdown links `[text](path)`. Skips URLs, mailto:, in-page #anchors and code.
   Only the file/folder part is checked, not the #anchor.
2. Backticked paths like `scripts/foo.gd` or `docs/recipes/`. A backticked token counts as a
   path when it has no spaces and either contains a "/" or ends in a known file extension.
   It is looked for from the repo root, the doc's own folder, docs/ and tools/story_room/; a bare
   filename (md, gd, gdshader, tscn only) may be anywhere in the repo. Skipped: URLs, placeholders
   (<x>, {x}, *, $, ...), one-word folders like `output/`, paths starting with `.`, `../` or `~`,
   the folders that live outside git (kept-assets/, builds/, preprocessing/ ...), a first folder
   that isn't in the repo at all (generated or external), and code fences. `res://` is checked
   against the repo.

Deliberate non-existent paths (a retired tool, an old doc name, an example) go in
tools/docs/check_links_allowlist.txt: one path per line, `#` for comments.
"""
import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
ALLOWLIST = Path(__file__).with_name("check_links_allowlist.txt")
LINK = re.compile(r"(?<!\!)\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)|!\[[^\]]*\]\(\s*<?([^)\s>]+)>?")
CODE = re.compile(r"`([^`\n]+)`")
EXTS = {"md", "gd", "tscn", "tres", "res", "gdshader", "py", "sh", "json", "jsonl", "cfg", "godot",
        "png", "jpg", "jpeg", "svg", "webp", "ogv", "ogg", "wav", "mp3", "glb", "gltf", "blend",
        "txt", "yml", "yaml", "html", "import", "toml", "csv", "ps1", "bat"}


def files():
    yield ROOT / "CLAUDE.md"
    yield from sorted((ROOT / "docs").rglob("*.md"))


def allowlist() -> set[str]:
    out: set[str] = set()
    if ALLOWLIST.exists():
        for line in ALLOWLIST.read_text(encoding="utf-8").splitlines():
            line = line.split("#", 1)[0].strip()
            if line:
                out.add(line)
    return out


BARE_EXTS = {"md", "gd", "gdshader", "tscn"}  # bare filenames are only checked for these
OUTSIDE = {"kept-assets", "builds", "preprocessing", "segment-env", "Desktop", "Pip-ff7"}  # live outside git


def candidate(tok: str) -> str | None:
    """Return the repo path a backticked token names, or None if it isn't a checkable path."""
    tok = tok.strip().rstrip(".,;:")
    if not tok or re.search(r"[\s<>{}*$|()\[\]=\"'\\%\u2026]", tok) or ".." in tok:
        return None
    if re.match(r"^([a-z][a-z0-9+.-]*:)", tok, re.I) and not tok.startswith("res://"):
        return None
    if tok.startswith("res://"):
        tok = tok[6:]
    if tok.startswith(("~", "#", "-", ".", "/")) or re.match(r"^[A-Za-z]:", tok):
        return None
    tok = tok.split("#", 1)[0]
    if not tok:
        return None
    last = tok.rstrip("/").rsplit("/", 1)[-1]
    ext = last.rsplit(".", 1)[-1].lower() if "." in last else ""
    if "/" in tok.rstrip("/"):
        return None if tok.split("/", 1)[0] in OUTSIDE else tok
    return tok if ext in BARE_EXTS else None  # also drops one-word folders like `output/`


def exists(tok: str, doc: Path) -> bool:
    p = tok.rstrip("/")
    bases = (ROOT, doc.parent, ROOT / "docs", ROOT / "tools" / "story_room")  # the last: Story Room docs name its files relatively
    if "/" not in p:
        return any((b / p).exists() for b in bases) or any(ROOT.rglob(p))
    first = p.split("/", 1)[0]
    if not any((b / first).exists() for b in bases):
        return True  # first folder isn't ours (generated or external): can't judge, don't flag
    return any((b / p).exists() for b in bases)


def main() -> int:
    allow = allowlist()
    bad = links = paths = allowed = 0
    for f in files():
        rel = f.relative_to(ROOT)
        in_fence = False
        for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if line.lstrip().startswith(("```", "~~~")):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            for m in CODE.finditer(line):
                tok = candidate(m.group(1))
                if tok is None:
                    continue
                if tok in allow or tok.rstrip("/") in allow:
                    allowed += 1
                    continue
                paths += 1
                if not exists(tok, f):
                    bad += 1
                    print(f"{rel}:{n}: missing path -> `{tok}`")
            stripped = CODE.sub("", line)
            for m in LINK.finditer(stripped):
                target = m.group(1) or m.group(2)
                if re.match(r"^([a-z][a-z0-9+.-]*:|#|//)", target, re.I):
                    continue
                path = unquote(target.split("#", 1)[0].split("?", 1)[0])
                if not path:
                    continue
                links += 1
                dest = (ROOT / path.lstrip("/")) if path.startswith("/") else (f.parent / path)
                if not dest.exists():
                    bad += 1
                    print(f"{rel}:{n}: broken link -> {target}")
    print(f"{links} relative links and {paths} backticked paths checked "
          f"({allowed} allowlisted and skipped), {bad} failed")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
