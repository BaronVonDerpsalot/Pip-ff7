# Map board backup, 2026-12-17

A snapshot of the map board data, kept in the repo so any account can read or restore it. Text and JSON only; no paintings or masks.

| File | What it is |
|---|---|
| `board-2026-12-17.json` | The whole board joined into one JSON (regions, districts, scenes), made with `boardstore.py` from the per-district docs. |
| `board-docs-2026-12-17.jsonl` | The per-district board docs, one JSON line each (`db_list` of the board collection). |
| `queue-2026-12-17.jsonl` | The paint review queue entries, one JSON line each (`db_list` of the queue collection). |

How it was made: `db_list` on the board and queue collections of the map board artifact, then the `boardstore.py` join for the single JSON.

How to read or restore: `tools/map_board/boardstore.py` (split and join) and `docs/recipes/region-specs.md`.
