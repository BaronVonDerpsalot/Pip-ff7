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

- `fart player <line>` (painted screens) stops the scene until the player presses fart himself, with that line of the same file as the prompt along the top (`{fart}` becomes the button). Pip is `rooted` meanwhile: he can't walk off, but the button is his. "Do the thing" in `lines/prologue.txt` uses it. A bot or test that clicks through scenes must press fart when `pip.rooted` is true.
- Small things a `prop` step stands on the ground are pictures in `assets/props/story/`, drawn by `tools/story_props/` from simple shapes in the game's toon look, so a new one costs nothing.

## How it hands control back
While it plays, Pip ignores the pad (`Pip.scripted`; walks push his stick for him, so he animates and turns as if played) and villagers won't start their own conversations. At the end any fade lifts and the view glides back to the screen's own (following Pip on a wide screen), if the script didn't do it with `camera follow`.

## Gotchas
- **Pip gives up a cutscene walk short of its mark** (2026-12-21, THE-241): `walk Pip x,y` goes in a straight line, so a jagged walk area or a creature standing on the path stopped him up to 150 px short, with only a warning in the log. When a walk crosses a narrow stretch, look for "couldn't reach" in the log and add a waypoint in the middle of the path.
- **"woken" comes before the waking lines** (2026-12-21, THE-241): a villager's `woken` flag is set when the smell lands, about a second before his lines open, so the next scene opened a second box on top of them. When something should follow a wake-up, wait as `Prologue._settled` does: awake, not talking, not walking.
- **Pip turns his back in a scene** (2026-12-21, THE-241): after walking up a path he faces away from the player. When he is about to speak, add `face Pip <a point below him>`.
- **A villager stands in Pip's way** (2026-12-10): `walk Pip` to a point inside a villager's `block_radius` stops him short. Aim a little to the side.
- **Hide-Pip shapes still hide him** (2026-12-10): on the wide marsh, a spot by the pond put Pip behind the grass for a whole line. Check where he ends up in a screenshot, not just that he got there.
