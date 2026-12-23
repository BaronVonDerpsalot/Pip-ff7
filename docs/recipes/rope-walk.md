# Recipe: the rope that Pip walks (Hold the other end)

The rope seller on the Market Square keeps one end, Pip walks the other to the stake at the foot of the big steps, and is
wound back in (THE-224). `scripts/rope_walk.gd` is the whole mechanic; `rope_panel.gd` is the corner of the screen.

## Change something
| To change | Where |
|---|---|
| how fast it sags, what makes it sag, the chase | the constants at the top of `rope_walk.gd`: each is "how much of the way to the ground per second" |
| what the seller calls down the rope | `COUNTS`, `DROPPED`, `FELT`, `TIGHT`, in the same place. Keep each under about 25 letters |
| what he and Pip say | `lines/lantern_market.txt`, `lm_rope_*`; who says which when: `lines/story_3d.txt`, `rope_seller` |
| the stall, puddles and stake | `tools/district3d/lantern_market_hand.json`, then `python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json` |

Move the stall or the stake and it is still forty-one Pips: the length of a Pip is worked out from the way between them.
The probe complains when that stops being near Pip's own length (1.04 m).

## How it works
- States: `LOOSE` (on the ground or at the stall), `HELD`, `TAUT`, `REEL`. Flags: `rope_asked`, `rope_in_hand` (which end the
  map points at), `rope_measured`, `rope_told`.
- The rope bends round whatever is at least 0.75 m wide each way from its middle, and lets go of a corner once Pip has a clear
  line past it. Corners are always places Pip has walked, so winding him in along them takes him past things, not through.
- While it winds him in, `wickwater_3d.gd` skips Pip's own movement (`rope.holds_pip()`).
- Three drops offer easy mode (half the sag) and the skip.
- He takes the rope and the quest is followed on the strip, unless he already follows another.

## Check it
`godot --headless --fixed-fps 60 --path . res://tools/quests/rope_probe.tscn -- --rope` (about a minute). `--walk-only` does the
clean walk alone; under a display `--shot=<dir>` saves pictures.

## Gotchas
- 2026-12-23: paving stones stand about 0.1 m above the ground that Pip and the props stand on (`RoadGround.LIFT`). Anything
  thin laid on a square (a puddle, a rope) is hidden under them unless it is lifted: `PAVED` here.
- 2026-12-23: no sound yet, only the pad's rumble, because sound was another account's job. It wants a creak as it sags, a
  slither, and a whirr for the winding in.
