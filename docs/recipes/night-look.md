# The village after dark: windows, lamp halos, stars and a moon

`scripts/night_look.gd` and `scripts/night_look.gdshader` (THE-315), attached in `wickwater_3d.gd`. At dusk, blue hour, night and
in the murk (`NightLook.DARK`) it draws three things, each one draw call for the whole village and none of them a light:

- **Windows:** a painted pane over each window of each house, coming on one after another over 7 seconds. `windows` in `DARK` is how
  many are lit. They go dark with the lamps in the finale.
- **Halos:** one on each street lamp, copying its brightness and colour ten times a second. So the finale's dark and the farted
  flames (`lamp_flare.gd`) need nothing here.
- **Sky:** stars and a moon (`MOON_TOWARD`), low enough to be seen over the roofs from Pip's camera. Hidden during the piano scene,
  which has its own, and in the dream and Lowmere's basin.

Nothing is drawn by day or on Low. Real lights and their limits: `docs/research/night-lighting.md`.

## A new house model
Without this its windows stay dark.
1. Add it to `houses` or `landmarks` in `scripts/towns/wickwater_kit.gd` (the order of `houses` matters), then `xvfb-run godot --path . res://tools/night_windows/sides.tscn -- --out=<dir>`:
   four square-on pictures of each model.
2. Mark its windows in `MARKS` in `tools/night_windows/bake.gd`, in pixels on a side scaled to 350 px wide.
3. `godot --headless --path . -s res://tools/night_windows/bake.gd` measures the walls and writes `data/night_windows.json`.
4. Run step 1 again with `--panes` and look: each pane should sit on its window.

The kit houses (`--freehouses`) have no panes.

## Check it
`tools/night_look_probe/probe.tscn`: on in the dark, off by day and on Low, and the draw calls with and without. With `-- --out=<dir>`
under `xvfb-run` it takes pictures. `--rendering-method gl_compatibility` is a minute in the cloud; Forward+ on the software card
takes over ten, nearly all of it loading.

## Tidesend's night (THE-429)
A different sky from the village's, for every Tidesend town: `scripts/towns/tidesend_stars.gdshaderinc` draws three depths of stars (about a third
twinkle), the Milky Way and a shooting star, and both skies and the water that mirrors them include it. `TownDusk` turns it up with
`stars`, so a new district has it by calling `TownDusk.turn("night")`. Nothing before The Divide does.

- **The Milky Way** is one picture, `assets/sky/milky_way.png`, painted by `python3 tools/night_sky/milky.py`. `MILK` in the include is how strong it is, once for each renderer.
  It is brightest low in the north-east, ahead of whoever walks in along the causeway (`BAND_HEART`).
- **The moon** is a young one, where the light comes from (`moon` in the include). The day's sun is a disc as wide as a barn, and it used to stay up.
- **Shooting stars** come every 10 to 25 seconds, where the camera is looking (`TownDusk.shoot`, `SHOOT_WAIT`).
- **The camera** rests lower at night and can tilt right up to the sky (`GreyTown.sky_up`, `NIGHT_PITCH`, `SKY_TILT`). By day its own view has
  about 5 degrees of sky in it. Walking off brings it back down.
- **The haze** keeps off the sky at night but for its foot (`Look3DAtmosphere.clear_sky`): it covered the stars by half. The mist banks darken too.
- **Picture quality:** Low leaves out the smallest stars and the mirroring, Medium (phones) the smallest stars in the water only.
- **Look at it:** `scratch/night_sky/dome.tscn` is the sky and a sheet of water alone, 12 seconds in either renderer. `scratch/night_sky/jump.tscn` takes
  review item 291's jump for real. An item's jump can say `"light": "night"` (`review-list.md`).

## Gotchas
- 2026-12-23: a shader that writes `POSITION` in one branch must write it in all of them. Where it doesn't, the thing is simply not
  drawn, with no error.
- 2026-12-31: The Divide in Forward+ takes the cloud's software card about ten minutes to show its first picture. Tune a sky in `dome.tscn`, and look at the game in Compatibility.
- 2026-12-31: stars placed on a grid must keep their glow inside their own square, or it is cut off straight. Measure the distance to the star as an angle,
  not in the grid's units, or stars near a box corner come out as streaks.
- 2027-01-01: the tilt-shift blur wipes out stars. Under a starry sky `tilt_shift_3d.gd` keeps everything above the horizon sharp (`starry`).
