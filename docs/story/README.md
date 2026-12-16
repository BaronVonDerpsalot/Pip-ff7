# Story export

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

A snapshot of the Story Room (the Pip series' writers' room), so agents on either account can read the story without opening the artifact. **The Story Room is the original; these files are a copy.** Send changes back as a return file (see `RETURN.md`), never by editing these.

Current pack: handover `ho-20261208-0136-010b11`, made 8 Dec 2026, every game, with visual specs.

| File | What it is |
|---|---|
| `START-HERE.md` | Read first: house rules, where things stand, the data model. |
| `story-all.md` | The story laid out for reading, every record with its id. |
| `data.json` | The same records as data, plus the visual specs. |
| `shots-pip-ff7.md` | Pip 2's shot list for the flow-assets skill: every spec still to make, in game order, with stale specs and states held back. Refreshed 8 Dec 2026 after hub 3's finale, hub 4 (Lowmere) and the cast's character specs went in. |
| `screen-prompts.md` | A style-free image prompt for every Pip 2 screen (camera, scene, walkable ground, what hides Pip, light, mood), the slice's three screens first, the rest parked in game order. Derived from `data.json`; the style suffix is one separate block at the top. |
| `RETURN.md` | How to send changes back. |
| `returns/` | Return files from the other account. |

## Public copy

This repo is public, so the pack is trimmed before it goes in: real place names are replaced with "(real place)", the eight real-place in-joke records are left out, and the full story and app copy aren't committed. Only the disguised in-world names stay.

## Refreshing it

In the Story Room: Room → Export → Hand over to another account → Story work (or Coding agent for specs), inbox off. Scrub it the same way before committing.

The shot list: Room → Export → Shot list for the game project → Pip 2, Area All → Copy, saved as `shots-pip-ff7.md`. Its file name is the game project's, so the flow-assets skill finds it.
