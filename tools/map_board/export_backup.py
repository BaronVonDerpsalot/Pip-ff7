#!/usr/bin/env python3
"""Back up the map board's data into the repo, only when it changed (THE-155).

The board lives in a claude.ai artifact database that only its home account can read, and the artifact
tools aren't reachable from a shell, so it is two steps. The home account (docs/recipes/board-and-tools.md,
"Artifacts") does the first, `/pickup` does the second:

  1. db_list the `board` collection (and `queue`, if it has documents) with as_file true; each call saves a
     JSONL file and prints its path.
  2. python3 tools/map_board/export_backup.py BOARD_DUMP.jsonl [QUEUE_DUMP.jsonl]

It compares the dump with the newest folder under docs/backups/map-board-*/ (ignoring the `updated`
timestamps), and if nothing but timestamps differs it says "unchanged" and writes nothing. Otherwise it
writes docs/backups/map-board-<today>/ with the same three files and README as the first backup, and the
older folders stay (deleting files needs the user's yes). Commit the folder: docs only, merge at once.
"""
import datetime as dt
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import boardstore  # noqa: E402

BACKUPS = Path(__file__).resolve().parents[2] / "docs" / "backups"


def strip(o):
    d = {k: v for k, v in o["data"].items() if k != "updated"}
    return json.dumps(d, sort_keys=True)


def newest_docs():
    folders = sorted(BACKUPS.glob("map-board-*"))
    for f in reversed(folders):
        files = list(f.glob("board-docs-*.jsonl"))
        if files:
            return f, boardstore.read_docs(str(files[0]))
    return None, {}


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    new = boardstore.read_docs(argv[0])
    if not new:
        print("No documents in", argv[0], "- is that a db_list dump of the board collection?")
        return 1
    folder, old = newest_docs()
    if old and {k: strip(v) for k, v in new.items()} == {k: strip(v) for k, v in old.items()}:
        print(f"unchanged since {folder.name}: nothing written.")
        return 0
    today = dt.date.today().isoformat()
    out = BACKUPS / f"map-board-{today}"
    out.mkdir(parents=True, exist_ok=True)
    board = boardstore.join(new)
    (out / f"board-{today}.json").write_text(json.dumps(board, separators=(",", ":")))
    with open(out / f"board-docs-{today}.jsonl", "w", encoding="utf-8") as f:
        for o in sorted(new.values(), key=lambda o: o["id"]):
            f.write(json.dumps(o, separators=(",", ":")) + "\n")
    queue = ""
    if len(argv) > 1:
        lines = [l for l in open(argv[1], encoding="utf-8") if l.strip().startswith("{")]
        (out / f"queue-{today}.jsonl").write_text("".join(l.rstrip("\n") + "\n" for l in lines))
        queue = f"| `queue-{today}.jsonl` | The paint review queue entries, one JSON line each (`db_list` of the queue collection). |\n"
    (out / "README.md").write_text(
        f"# Map board backup, {today}\n\nA snapshot of the map board data, made by `tools/map_board/export_backup.py`. "
        "Text and JSON only; no paintings or masks.\n\n| File | What it is |\n|---|---|\n"
        f"| `board-{today}.json` | The whole board joined into one JSON (`boardstore.py join`). |\n"
        f"| `board-docs-{today}.jsonl` | The per-district board docs, one JSON line each (`db_list` of the board collection). |\n"
        + queue +
        "\nHow to read or restore: `tools/map_board/boardstore.py` (split and join) and `docs/recipes/region-specs.md`.\n")
    print(f"wrote {out.relative_to(BACKUPS.parents[1])}: {boardstore.counts(board)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
