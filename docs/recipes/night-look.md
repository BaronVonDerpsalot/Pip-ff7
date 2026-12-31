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

## Gotchas
- 2026-12-23: a shader that writes `POSITION` in one branch must write it in all of them. Where it doesn't, the thing is simply not
  drawn, with no error.
