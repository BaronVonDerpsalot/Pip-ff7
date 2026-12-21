# Map board backup, 2026-12-21

A snapshot of the map board data, made by `tools/map_board/export_backup.py`. Text and JSON only; no paintings or masks.

| File | What it is |
|---|---|
| `board-2026-12-21.json` | The whole board joined into one JSON (`boardstore.py join`). |
| `board-docs-2026-12-21.jsonl` | The per-district board docs, one JSON line each (`db_list` of the board collection). |

How to read or restore: `tools/map_board/boardstore.py` (split and join) and `docs/recipes/region-specs.md`.
