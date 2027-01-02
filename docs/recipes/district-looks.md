# Recipe: the look of a whole district, before anybody lives there

Tidesend's last five districts got their buildings, streets, light and spectacle first, and their people, story and quests later (THE-486, DECISIONS
2027-01-02). This is how one is made. Once it has a story its own script takes over from the looks-only one, as `quay.gd` did.

People in trouble in a district that has looks but no story: `in-trouble.md`, "Two in each of the five dressed districts".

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
6. Change its line in `STOPS` (`review_list.gd`), and give it review items.

## What makes one its own
- A different answer to "what is a house made of": stilts and net huts at the Quay, sugared-almond terraces at the Reach, trees at Cypress Banks, dead machines at the Sluice Works, a drowned marble city and shells in the Sunken Quarter, boats that were teapots and boots at the Floating Market. New colours on old shapes read as the same place.
- Five or six shapes at least that differ in outline, not in trim. Squint at the contact sheet: if two are the same blob, change one.
- One thing that answers Pip as he walks (the Reach's frogs, the butterflies at Cypress Banks), and one that only comes at night (the lilies, the toadstools).
- Light the big building from below and give lamps an order, so that they come on one after another.

## Gotchas
- 2027-01-02: boards on a raised square were drawn at ground level and showed black. `PlankWays.deck` now adds the square's own height; name the square in `_earth()` to have it as ground instead.
- 2027-01-02: a lamp in front of a house is a trap for whoever plans a way through. Lamps are planned with the ground (`_plan_lamps`), not when they are stood. `scratch/looks/near.tscn -- --town= --at=x,z` says what solid thing is at a spot where a check got stuck.
- 2027-01-02: a wide house can sit right across a narrow pier with all its corners clear of it. `rows.py` tests the way's own line against the plot too.
- 2027-01-02: a lit core on a floodlight looks like a ping-pong ball. `_lamp(..., core = 0)` shows only the light.
- 2027-01-02: `--check-only` finds nothing here, as the autoloads are missing. Load the scene with `--check=none` to see script errors.
- 2027-01-02: `pow()` of a number under 0 is nothing at all in a shader, and takes the whole vertex with it. Square by hand.
- 2027-01-02: two spots on a pair of wings is a face. The butterflies have veins instead. And butterflies, not moths: "Normal moths are a bit rank" (the user).
- 2027-01-02: a big tube with end caps loses its sides from far off (`far_faces` keeps what is a third of the biggest piece), and the trees stood bare. Close it with a small last ring and `caps=False`.
- 2027-01-02: `kit.json`'s `box` is what is between the ground and head height. Roots make it too big and stilts too small: give such a model a plot in the module's `BOX`.
- 2027-01-02: a skin called `grey` must exist in every district, as boats and props ask for it by name.
- 2027-01-02: a landmark keeps its roof's colour with `"roof"` on its pin. Any other house is dealt one from the four tins.
- 2027-01-02: shared shows, for the next place that wants one: `steam.gd` (chimney smoke, sparks, rings that answer him), `weir.gd` (water down over any ground, with a rainbow), `turning.gd` (wheels, and riders on a rope). `k.smoke` in a kit puts a chimney's top in `kit.json`.
- 2027-01-02: a kit tube bent tighter than its own width comes apart into petals. A shell is made from rings instead (`whorl` in `sunken.py`).
- 2027-01-02: a street that is bare only at low tide is a `mud path` with a duckboard down it. `w["board"]` on the way makes the boards wider, and `PlankWays.floating_paint` keeps the tide's green off them: that is how the Sunken Quarter's slabs are made. Lamps on one need `"wet": true` in their row.
- 2027-01-02: what swims or flies round a town goes by a loop kept in a small picture that the shader reads (`shoal.gd`): hundreds of fish, no work for the processor, and they still part round Pip.
- 2027-01-02: a model on a narrow foot (a shell, a tree) needs a `BOX` as wide as it spreads, or `rows.py` packs the street with nothing else.
- 2027-01-02: `looks.room(at=...)` moves what its `fill` hangs up as well. The Sunken Quarter's and the Market's `room` doesn't: there a window goes where you say.
- 2027-01-02: a boat that is a shop is a pin on the map like any house, in a model listed as wet. `fleet.gd` then moves it with the tide, with its windows; the lamps and smoke on it go along by what it sits on (`aboard`). `k.lights` in a kit puts its lanterns in `kit.json`, as `k.smoke` does chimneys.
- 2027-01-02: `ground.deck()` says nothing about a floating way that is shut at this tide. To keep clear of one, measure from its line.
- 2027-01-02: anything that isn't in `shows` or `lights` is not ticked when a picture is taken (`stage.gd`), and looks broken only there.
