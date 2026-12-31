# Recipe: sweep the game for visual bugs (THE-294)

Finds what a player would point at and laugh: people inside tables, walking on the spot, things floating or sunk, grass
through paving, the camera inside a wall, text over text. Measure first and photograph second: numbers cover all of
Wickwater in half a minute, pictures only show the spots you thought to look at.

1. `tools/critic/run.sh prep` makes the throwaway copy (`game-critic.md`; in the cloud, first
   `export GODOT=$PWD/../godot/godot`, `ci.md`). After a change, copy the changed files into
   `/tmp/critic/game` again; new assets need another `prep`.
2. **Measure Wickwater**: `LIMIT=170 tools/visual_sweep/run.sh <name> --only=people` (or `props`, `roads`, `camera`, `hidden`,
   `motion`; `motion` in thirds, `--part=1/3`, side by side). Lines are in `/tmp/critic/out/sweep-<name>.log`; what each word
   means is at the top of `tools/visual_sweep/probe.gd`.
3. **Picture a spot in Wickwater**: the same script with `--views=<json> --out=<dir>`. `RENDERER=gl_compatibility` takes about 10 s a
   picture in the cloud, Forward+ about a minute.
4. **Picture any other scene**: `tools/visual_sweep/shoot.sh res://scenes/... --at=2,7 --do=3:talk,5:menu:_open_map`. It also
   prints `TEXT` (cut off, or over the edge) and `PINK` (missing texture). It can't tell when text sits on other text: look.
5. Tile the pictures into one sheet before reading them, and judge the sheet.

## Gotchas
- 2026-12-23: scenes that follow their music (dance-off, lullaby, choir, dev log) stand still in `shoot.sh`, because the
  machine outruns the sound. Use `REAL=1`.
- 2026-12-23: an `IN` line for a shopkeeper is his belly touching the counter. Look before moving anybody.
- 2026-12-23: a new stall or shop model needs its keeper's place measured again (`_keeper_place`, `SHOP_WINDOWS` in
  `district_3d.gd`): the clear gap is different in every model, and in some it's off to one side.
- 2026-12-23: a plain block from the map board is drawn plain unless `NewModels.SHAPES` or `DressedShapes.AS` says what it is.
- 2026-12-23: a tall blocker needs `top` (its height) and a tree or tower `wide`, or the camera takes a bench for a house
  and a tree for nothing.
- 2026-12-23: three pictures of Wickwater at once is the most the cloud machine has memory for.
- 2026-12-23: `--only=hidden --turn=still|0|1|2|3` counts how often something covers all of Pip (THE-281). Run the parts side by
  side, about 40 s each. It copies the camera easing in `_process` (`district_3d.gd`), so change the two together.
