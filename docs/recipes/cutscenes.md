# Recipe: a cutscene on a screen

In-engine cutscenes: the camera moves, characters walk and talk, all from a plain-text script. For a pre-rendered camera move with Pip in it, see `cinematics-tracked.md` instead.

## Writing one
1. Add a `== name` block to `lines/cutscenes.txt`. The top of that file lists every step (camera, zoom, shake, walk, face, spoken lines, say, box, fart, wait, fade) and the `&` that runs a step alongside the next.
2. Read positions off the painting: in the 2D editor, hover over the spot and read the x,y at the bottom of the viewport. Pip keeps to the walk area (press F in game to see it), so a point outside it stops him short with a warning in the output; a villager walks straight there.
3. Spoken lines are written like `lines/slice.txt` (`Mole: ...`, `(narration)`), and go through the game's `DialogueBox`, so they type, babble and pick up portraits like any conversation. `say <conversation>` plays one that's already in `slice.txt`.

## Putting it on a screen
- Add a `Node` with `scripts/cutscene.gd` anywhere under the screen and set `cutscene`. It plays when the screen loads; tick `once` to play it once per run (a `cutscene:<name>` flag, which saves).
- To try one without touching the screen's scene, make an inherited scene in `tools/cutscene/`, as `cutscene_demo.tscn` does for the wide marsh, and run it with F6.
- On a screen with a `first_visit_conversation`, an autoplaying cutscene waits for those lines to finish, then starts.
- From code: `await $Cutscene.play("name")`. `Cutscene.running` is true while any plays.

## How it hands control back
While it plays, Pip ignores the pad (`Pip.scripted`; walks push his stick for him, so he animates and turns as if played) and villagers won't start their own conversations. At the end any fade lifts and the view glides back to the screen's own (following Pip on a wide screen), if the script didn't do it with `camera follow`.

## Gotchas
- **A villager stands in Pip's way** (2026-12-10): `walk Pip` to a point inside a villager's `block_radius` stops him short. Aim a little to the side.
- **Hide-Pip shapes still hide him** (2026-12-10): on the wide marsh, a spot by the pond put Pip behind the grass for a whole line. Check where he ends up in a screenshot, not just that he got there.
