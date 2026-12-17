#!/usr/bin/env python3
"""Check every relative markdown link in CLAUDE.md and docs/.

Usage: python3 tools/docs/check_links.py   (run from anywhere; exits 1 if any link is broken)
Skips URLs, mailto:, in-page #anchors, and anything inside code fences or inline code.
Only the file/folder part is checked, not the #anchor.
"""
import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parents[2]
LINK = re.compile(r"(?<!\!)\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\s*\)|!\[[^\]]*\]\(\s*<?([^)\s>]+)>?")


def files():
    yield ROOT / "CLAUDE.md"
    yield from sorted((ROOT / "docs").rglob("*.md"))


def main() -> int:
    bad = 0
    total = 0
    for f in files():
        in_fence = False
        for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if line.lstrip().startswith(("```", "~~~")):
                in_fence = not in_fence
                continue
            if in_fence:
                continue
            line = re.sub(r"`[^`]*`", "", line)
            for m in LINK.finditer(line):
                target = m.group(1) or m.group(2)
                if re.match(r"^([a-z][a-z0-9+.-]*:|#|//)", target, re.I):
                    continue
                path = unquote(target.split("#", 1)[0].split("?", 1)[0])
                if not path:
                    continue
                total += 1
                dest = (ROOT / path.lstrip("/")) if path.startswith("/") else (f.parent / path)
                if not dest.exists():
                    bad += 1
                    print(f"{f.relative_to(ROOT)}:{n}: broken link -> {target}")
    print(f"{total} relative links checked, {bad} broken")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
