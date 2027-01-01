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
   - **Its own map.** `grey_town.gd` fixes The Divide's (`const MAP`). Override `_map_id()` (the minimap) **and** `_town()` (`TownGround.read(_map_id(), joins)`, then `earth`), or the new district loads The Divide's (`strand_road.gd` does both).
   - **One landmark** seen from everywhere. The Divide's is the Jammed Gate: two leaves 25 m tall, shut upright, so freeing it changes the skyline.
3. Join it to its neighbour, and build it so that it doesn't stop the game: `district-joins.md`.
4. Run `-- --check` (its parts side by side: `town-map.md`), look at `-- --shot=<dir>`, and measure with the busy town (budget: about 2 million triangles in the busiest view).

## What makes what
| File in `scripts/towns/` | Makes |
|---|---|
| `tidesend_town.gd` | Light, haze, sky, water, bell tower, sounds, and which material goes on what |
| `tidesend_ground.gdshader` | Grass, trodden shell, mud, and the weed and crust of the tide line, from one small picture (`tools/plank_kit/ground_paint.py`) |
| `tidesend_water.gdshader` | The water. Its depth comes from each corner's own height, so one stretch can stand higher than another later on |
| `plank_ways.gd` (`PlankWays`) | Real boards on squares, bridges and floating paths, their rails and legs, and ropes |
| `town_dressing.gd` (`TownDressing`) | Trees, things left about, signs, washing, jar strings, mooring poles, lilies, mist |
| `town_grass.gd` (`TownGrass`) | Grass and reeds round Pip, worked out on other threads. Whole tufts to 44 m, then one triangle a blade |
| `town_fall.gd` (`TownFall`) | A waterfall's body, foam, rings, drops and mist, all by the clock |
| `festival_stalls.gd` (`FestivalStalls`) | A festival day's stalls and flags. `TownCrowd.gather` puts the customers round each (`busy_town_test.gd`) |
| `town_effects.gd` (`TownEffects`) | Four light effects, each with a switch in the debug menu: ripples (ponds and cave), bright edge (Pip, villagers), sun through leaves and cloth, shafts (`town_shafts.gd`) |
| `firefly_light.gd` (`FireflyLight`) | Firefly as a real lamp: one light with shadows, and beams in the mist. Give it every upright thing (`trunk`), call `shine` each frame, and set `Firefly3D.lamp` to what is left of her small light. The Swamp Wood has the only one |
| `town_washing.gd` (`TownWashing`) | Washing that gives: a cloth Pip can reach rides up over him, slides off and swings; a fart blows it. Only cloths on the move cost anything |
| `plank_houses.gdshader` | The houses, with a stain below `tide_mark`, and `wash` to dull or tint a model |

The models (cypress, moss oak, bell tower, gate, winch wheel, jar lamp, washing mast, net rack, bench, flower boat) are in
`tools/plank_kit/waterside.py` and are built with the rest of the kit (`plank-kit.md`).

The sounds are `PlaceSounds.in_tidesend` (`place-sounds.md`): lapping at the banks, creaking by boats and bridges, and the tide bell when the tide turns.

The atmosphere (`Look3DAtmosphere`) is always on: `tidesend_town.gd` opens it, and rests its haze while the district stands next door, because the haze covers the whole picture whoever's
camera it hangs on. `town_dusk.gd` sets its sky as well as the town's own. Signs get their letters from `UIStyle.paint_sign(label, kind)`: `place`, `shop`, `notice` or `scrawl`.

The next district stands up whole, trees and all, so `tidesend.gd` `_near` begins it further off on the better tiers: up to 160 m, or 120 where there are two ways out.

**No two houses alike:** `PlankHouses._age` gives each small house a state of repair (`WEAR`: paint gone, dirt, rust or moss on the roof, bleached), another house's doors and shutters, and a roof, whatever
stands least near by. The big shared blocks keep their own paint.

**Washing is a pendulum, not a cloth sim.** `TownWashing` works out one angle a cloth; the shader (a copy of the landmarks' `cloth.gdshader`, made in `town_dressing.gd`, so the old game's stays as it is) bends the card by it, most
where Pip is. Lines in yards hang at `IN_YARD`, low enough to run through; those over streets stay out of reach. The small towels modelled into the houses don't move.
While a cloth lies on Pip the wind in it is turned down (`CALM`): a gust pushes it one way only, and blew it through him. It lets go once the back of his head is out, not the front.

**Light effects are a uniform that is 0 by default.** `TownEffects.add(effect, material, uniform, full)` when the material is made is all it takes: the switches, and `town_dusk.gd`'s evening, then reach it. That is also
how a shared shader (`pip_toon.gdshader`) can have one without the earlier areas changing.

## Gotchas
- **Beams without volumetric fog** (THE-452): in a wood everything that blocks a light is upright, so how far it reaches in each of 256 directions is a strip one pixel high, worked out on the processor in well under 0.1 ms. `firefly_beams.gdshader` looks it up at each step. It only works for a light among upright things.
- **A shader that thins a tree out in front of the camera must not do it in the shadow pass** (`!IN_SHADOW_PASS`), or a lamp's shadows of it have holes.
- **Tidesend's towns call `Quality.fit`, never `Quality.register`.** `fit` lets Picture quality turn down resolution, edge smoothing, sun shadows and glow, and `unfit` hands the viewport on as it was found. `register` would also put Wickwater's saved look (`LookSaved`) on the town. Level of detail and the far plane are left alone on purpose: they make trees and houses pop. On Max everything is as the town was built, so a slow phone only gains from a lower setting. `GreyTown` adds its own tilt-shift blur (`_blurred()` says when: not in races, games or framed talks). A probe's `Quality.set_tier` is saved, so the next run starts on it.
- **A town opened by itself (a test from the debug menu or review list) can't be saved**, so `GameMenu` asks the scene's `opens_menu()` as well as for a save spot. A new kind of test place needs one, or its menu won't open.
- **Look at a kit model's `far` mesh before trusting it.** Thinning it out can drop a whole part: the three cypresses had no trunk beyond 45 m, so `PlankHouses` uses their near mesh at every distance. `scratch/divide_richer/views.tscn -- --only=swap` shows each tree near and far.
- **Work on another thread reads copies.** The floating paths change their own dictionaries with the tide, so grass cells take what they need of `ways` and `houses` before they start.
- **New luck in an old builder moves the whole town.** `_age` has a dice of its own, seeded by place: one more roll of `_rng` would re-lay every house after it.
- **A picture tuned dark shader by shader goes white in sum.** The fall's streaks, lumps and light all add up: tune them together, on a picture.
- **Trees thin out in a fine dither when they come between the camera and Pip** (`clear_to`). A new tall model that isn't a tree needs the same paint (`houses.wear`) or it hides him.
- **The kit's leaf green is a garden's.** Under this warm light it goes lime, so trees wear a `wash` of 0.90, 0.80, 0.86.
- **Hanging moss is several strips 10 to 19 cm wide.** One wide strip reads as a big leaf.
- **A leaning block can open a hole in its unseen floor.** Moving the longhouse found one 8 cm wide that had always been there: Pip fell through where the spiral meets the walkway. When a check says he falls, print where he stood and look for a gap in `floors` before adding rails.
- **A script's `:=` can't read a type through a base script's untyped helper.** If Godot says "Cannot infer the type", write the type out.
- **`--shot` with drawing off between pictures** (`RenderingServer.render_loop_enabled`, `--fixed-fps 60`) takes ten views in half a minute instead of three.
