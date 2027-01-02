# Recipe: the look of a whole district, before anybody lives there

Tidesend's last five districts got their buildings, streets, light and spectacle first, and their people, story and quests later (THE-486, DECISIONS
2027-01-02). This is how one is made. Once it has a story its own script takes over from the looks-only one, as `quay.gd` did.

## What one is made of
| Part | Where |
|---|---|
| Its buildings and big props | `tools/plank_kit/<id>.py` (`HOUSES`, `PROPS`, `ASKED`, `make`), listed in `LOOKS` in `build.py`; out to `assets/houses/<id>/` |
| Parts they share: plaster, domes, columns, sashes, frogs, swans | `tools/plank_kit/looks.py` |
| Its colours | `PALETTES["<id>"]` in `atlas.py` (the same strips as every kit), and its skins in `parts.py` |
| Which house stands where | `scratch/looks/rows.py <id>` writes `tools/town_map/maps/<id>.json`; `scratch/looks/bake.sh <id>` bakes it and checks the lap |
| The district itself: things, lamps, ground colours, shows | `scripts/towns/<id>.gd`, which extends `looks_district.gd` |
| Its shows (each a node with `tick(delta)`) | beside it: `frog_salute.gd`, `night_lilies.gd` and so on |

`looks_district.gd` gives a district: `_things()` (what stands about, solid or not), `_lamp_rows()` (lamps down a street), `_lamp()` (one light), `_earth_colours()`, `_woods()`
(what its decks and bridges are laid in), `_keep_clear()`, `_shows()`, and `night`, 0 by day to 1 after dark. `town_lights.gd` draws every glow and pool of light in two draw calls.

## The steps
1. Kit: write the models, `python3 tools/plank_kit/build.py <id>`, add the folder to `FOLDERS` in `tools/plank_kit/panes.py` and run that, then import. Look at it with `scratch/looks/look.tscn -- --kit=<id>`.
2. Streets: `rows.py`, `bake.sh`, then `python3 tools/town_map/world.py`.
3. The script and its shows. `--check=low`, `mid`, `high` and `land` on `scenes/grey/<id>.tscn`, side by side: about a minute and a half.
4. `python3 tools/art/model_textures.py` and import, so the picture is packed for phones.
5. Pictures: the shots in `scratch/looks/<id>.json`, taken by `scratch/looks/stage.tscn -- --town=<id> --set=wide`. It prints triangles and draw calls for each: keep the busiest under 2 million (`plank-kit.md`, "What a phone takes").
6. Add it to `DRESSED` in `tidesend.gd`, change its line in `STOPS` (`review_list.gd`), and give it review items.

## What makes one its own
- A different answer to "what is a house made of": stilts and net huts at the Quay, sugared-almond terraces at the Reach, trees at Cypress Banks. New colours on old shapes read as the same place.
- Five or six shapes at least that differ in outline, not in trim. Squint at the contact sheet: if two are the same blob, change one.
- One thing that answers Pip as he walks (the frogs' water), and one that only comes at night (the lilies).
- Light the big building from below and give lamps an order, so that they come on one after another.

## Gotchas
- 2027-01-02: boards on a raised square were drawn at ground level and showed black. `PlankWays.deck` now adds the square's own height; name the square in `_earth()` to have it as ground instead.
- 2027-01-02: a lamp in front of a house is a trap for whoever plans a way through. Lamps are planned with the ground (`_plan_lamps`), not when they are stood. `scratch/looks/near.tscn -- --town= --at=x,z` says what solid thing is at a spot where a check got stuck.
- 2027-01-02: a wide house can sit right across a narrow pier with all its corners clear of it. `rows.py` tests the way's own line against the plot too.
- 2027-01-02: a lit core on a floodlight looks like a ping-pong ball. `_lamp(..., core = 0)` shows only the light.
- 2027-01-02: `--check-only` finds nothing here, as the autoloads are missing. Load the scene with `--check=none` to see script errors.
