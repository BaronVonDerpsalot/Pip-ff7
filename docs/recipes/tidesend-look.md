# Recipe: give a Tidesend district its look (THE-354)

The Divide is the slice the rest of Tidesend copies. Its look is `docs/plans/region-looks.md`: a hazy warm morning, moss, washing lines,
jar lanterns, tide marks and still tea-brown water. Everything below comes out of the map by itself: nobody places a tree or a lamp by hand.

## A new district
1. Draw and bake it (`town-map.md`), and check its lap.
2. A script that extends `scripts/towns/tidesend_town.gd`, and a scene like `scenes/grey/the_divide.tscn`. `scripts/towns/the_divide.gd` is the example. It says only what is special:
   - `_house_rules()`: which big block stands in which part of town (`homes`, a Rect2 of the map a model must stand in) and how many `blocks`.
   - `_dressing_rules()`: `lap` (the streets a race uses: nothing solid within 5.3 m of their middle), `keep` (x, z and a radius to leave
     empty: a landmark needs 13 m round it, or a cypress grows in front of it), `broad` (ways to leave 8 m clear, for a road that may be widened).
   - `_earth()`: squares of trodden earth. The others get boards.
   - **One landmark** seen from everywhere. The Divide's is the Jammed Gate: two leaves 25 m tall, shut upright, so freeing it changes the skyline.
3. Join it to its neighbour, and build it so that it doesn't stop the game: `district-joins.md`.
4. Run `-- --check` in three parts side by side, look at `-- --shot=<dir>`, and measure with the busy town (budget: about 2 million triangles in the busiest view).

## What makes what
| File in `scripts/towns/` | Makes |
|---|---|
| `tidesend_town.gd` | Light, haze, sky, water, bell tower, sounds, and which material goes on what |
| `tidesend_ground.gdshader` | Grass, trodden shell, mud, and the weed and crust of the tide line, from one small picture (`tools/plank_kit/ground_paint.py`) |
| `tidesend_water.gdshader` | The water. Its depth comes from each corner's own height, so one stretch can stand higher than another later on |
| `plank_ways.gd` (`PlankWays`) | Real boards on squares, bridges and floating paths, their rails and legs, and ropes |
| `town_dressing.gd` (`TownDressing`) | Trees, things left about, signs, washing, jar strings, mooring poles, lilies, mist |
| `plank_houses.gdshader` | The houses, with a stain below `tide_mark`, and `wash` to dull or tint a model |

The models (cypress, moss oak, bell tower, gate, winch wheel, jar lamp, washing mast, net rack, bench, flower boat) are in
`tools/plank_kit/waterside.py` and are built with the rest of the kit (`plank-kit.md`).

The sounds are `PlaceSounds.in_tidesend` (`place-sounds.md`): lapping at the banks, creaking by boats and bridges, and the tide bell when the tide turns.

## Gotchas
- **Trees thin out in a fine dither when they come between the camera and Pip** (`clear_to`). A new tall model that isn't a tree needs the same paint (`houses.wear`) or it hides him.
- **The kit's leaf green is a garden's.** Under this warm light it goes lime, so trees wear a `wash` of 0.90, 0.80, 0.86.
- **Hanging moss is several strips 10 to 19 cm wide.** One wide strip reads as a big leaf.
- **A leaning block can open a hole in its unseen floor.** Moving the longhouse found one 8 cm wide that had always been there: Pip fell through where the spiral meets the walkway. When a check says he falls, print where he stood and look for a gap in `floors` before adding rails.
- **A script's `:=` can't read a type through a base script's untyped helper.** If Godot says "Cannot infer the type", write the type out.
- **`--shot` with drawing off between pictures** (`RenderingServer.render_loop_enabled`, `--fixed-fps 60`) takes ten views in half a minute instead of three.
