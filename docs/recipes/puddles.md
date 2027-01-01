# Tidesend's puddles (THE-453)

Puddles in The Divide's lanes hold the town upside down. In one of them, in Net Loft Alley, Pip's own reflection is a second late. Nobody in the game mentions it, and nobody should.
Tidesend has no rain, so they simply lie there. Wickwater's one shower (`rain-shower.md`) leaves none: the old game stays as it is.

- **Code:** `scripts/towns/town_puddles.gd` (where they lie, the rings his steps leave), `town_puddle.gdshader` (the water), `town_late_pip.gd` (the late one).
- **Places:** they find their own: flat spots in streets, 20 m apart, clear of houses and boards. The late one is `LATE_PUDDLE` in `the_divide.gd`.
- **Another district:** as The Divide's `_raise` does it: new, `await _apart(puddles.prepare)`, then `add_child`. Finding the places takes about 170 ms, a visible stutter if it isn't on another thread. There is only meant to be one late puddle in the whole game, so make that argument optional first.
- **Switch:** debug menu, "Light, sky and fog", "Puddles that reflect". Low shows only the sky in them.

## What they cost
- **Ordinary ones:** one draw for all of them. The town isn't drawn again: the shader walks a ray through the picture and depth already on screen, at most 22 steps and 5 to settle, and only on the water's own pixels.
- **The late one:** a copy of Pip in an empty world, drawn at half the window's size. 8 draws and 5,700 triangles, against 130 draws and 409,000 for the town in the same view. Only within 7 m and while it is in the picture.
- **Script:** 0.035 ms a frame beside the late one, measured in the cloud.
- **Graphics time on the user's laptop: not measured.** Review items 354 and 355 carry the frame rate.

## Gotchas
- 2027-01-01: what isn't on the screen can't be in an ordinary puddle. A roof that is cut off by the top of the picture fades into sky.
- 2027-01-01: `TownGround.stand()` isn't the top of what is drawn. Each way is drawn 4 mm over the one before it (`way_mesh`), so things laid flat on the later lanes were buried. `TownPuddles._floor` adds it.
- 2027-01-01: see-through things aren't in the reflection (glows, mist, farts), and must be drawn after the puddles or they vanish behind them: hence the `render_priority` of -50, after the haze's -100.
- 2027-01-01: the quest arrow hung upside down in the water. Making its material see-through keeps it out of the screen picture (`town_trail.gd`).
- 2027-01-01: a second viewport on the town's own world would draw the sun's shadows again. The late Pip has a world to himself, with a copy of the sun and no shadows.

## Look at them
`scratch/puddles/views.tscn` (flags in the script). `--late --way=0.2` runs him through the late one; `--cost` counts the draws.
