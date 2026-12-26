# Recipe: the title screen

The menu is `scripts/title_screen.gd`; the live 3D behind it is `scripts/title_world.gd` (`TitleWorld`). It shows Pip where
the newest save left him (THE-296).

## What shows
| Newest save | Place | Pip |
|---|---|---|
| none (first launch) | under the willow by the lily pool, at dusk (`title_willow.gd`) | asleep |
| in Wickwater | the real town at that spot, with that save's hour, festival lights and villagers | see below |
| on the Prologue's walk or the 3D marsh | that scene, where he stood | see below |
| on a painted marsh screen | that screen's land in 3D (`marsh-3d.md`) | see below |
| anywhere with no 3D of its own | the willow | asleep |

Saved over 15 minutes ago: asleep. Sooner: he sits up, and nods off after 25 seconds. Continue wakes him first. Asleep, he keeps a leaf in the air (`pip-loops.md`), never Zs.

## How it works
- The real scene is loaded with `backdrop = true`. A backdrop only looks: no saving, music, story, input or Firefly of
  its own. **A new scene Pip can save in needs the same switch**, or it falls back to the willow. Copy how
  `prologue_overworld.gd` does it (small) or `district_3d.gd` (`_go_quiet`, `_backdrop_tick`).
- Building takes a while. Until it is ready the logo and menu stand on a dusk gradient and already work; then it fades in.
  Pressing Continue early just leaves.
- The camera tries 16 ways round and keeps the most open one (`_best_view`). Villagers who walk between it and Pip aren't
  drawn (`_clear_the_view`).
- `TitleWorld.enabled = false` turns it off for a test. It is off in headless runs.
- Logo and willow strands are drawn by `tools/title/make_art.py`; run it to change them.
- "Rough run" is in the debug menu now, and the credits are in Options.

## Check it
- `only=title_world` in the tests (a backdrop changes no save and no story).
- `tools/title/shot.gd` takes a picture over any made-up save; its first lines say how. It has its own save folder.

## Gotchas
- 2026-12-23: with `Viewport.disable_3d` on and bigger build slices the town is ready much sooner (10 seconds instead of over a minute in the cloud). Turn it back on before
  leaving the scene, or the next one is black.
- 2026-12-23: the toon materials take their light from `light_dir`, not from the sun, so Pip was in shade from most sides
  until the title set it over the viewer's shoulder.
- 2026-12-24: the town takes seconds to build, so the title shows the newest save's 320x180 picture, blurred, until the
  live place is ready. Music is the game's own pools (`screen_music.json`), not a tune of the title's own (the user).
