# Graffiti: jokes and memories on the walls

Small writing on the sides of buildings (THE-302). The user, 2026-12-23: "itd have to be subtle, as I don't want the world
to look broken or dirty, but it's a nice way to put in jokes or memories into the game". So: one per wall, a few in a
district at most, on a side wall rather than a front, about 1.5 m wide, in faded brown. He sends the jokes; don't invent any.
The repo is public: crop people out, and never commit the photo itself, only the lifted writing.

Code: `scripts/graffiti.gd`, `scripts/graffiti.gdshader`. List: `data/graffiti.json`. Pictures: `assets/graffiti/`.

## Add one
1. **Lift the writing.** `python3 tools/graffiti/trace.py photo.jpg assets/graffiti/<id>.png --crop x0,y0,x1,y1` (`--light`
   for pale writing on a dark wall). Crop to the writing alone. Look at the result; `--lo` and `--hi` move the cut-off.
2. **Import it**, then set `mipmaps/generate=true` in its `.import` and import again.
3. **Find a wall.** `godot --headless --path . res://scenes/wickwater_3d.tscn -- --graffiti --walls=A,CH.f1` lists the houses round
   those squares and the sides Pip can walk up to. Pick one people pass, and one that suits the joke (butter: a bakery).
   Good bare walls: `assets/town3d/shop.glb` sides 2 and 3, `assets/houses/wickwater/shop.glb` sides 1, 2 and 3.
4. **Find the bare patch.** `python3 -I tools/graffiti/wall_depth.py <model> --width <its width> --side <n>` prints how far out
   the wall is; a block of equal numbers is bare plaster, and that number is `out`.
5. **Add the entry** (fields: top of `graffiti.gd`) and its review item.
6. **Check.** `only=graffiti` in the tests, then `xvfb-run -a godot --path . --resolution 1280x720 res://scenes/wickwater_3d.tscn --
   --graffiti --shot=<dir>`: PASS/FAIL, and pictures from 2, 7 and 14 m (about three minutes in the cloud).

## Gotchas
- A house is found by where it stands, so a layout change that moves it takes the writing down. The probe says so.
- The writing is projected with the depth picture, so it needs no wall mesh of its own, but anything within 25 cm of the
  wall's face gets written on too: keep clear of ivy, signs and beams.
- It fades out between 22 and 36 m on purpose, so the town looks clean from afar.
