# The Swamp Wood

The wood between The Reach and the Cypress Banks (THE-444). The plan, and what is a placeholder, is in `../plans/tidesend-wilds.md`.
Firefly's beams are in `tidesend-look.md` too, and her lamp in a fight in `road-fights.md`.

## How it fits together

| File | What it does |
|---|---|
| `scripts/towns/swamp_wood.gd` (`SwampWood`) | Everything: rooms and ways (in the wild's metres), trees and walls, the gates, the posts and stump, the lamps' wandering, Firefly, fights |
| `scripts/towns/lamp_carrier.gd` | One of the people with a lamp |
| `scripts/towns/firefly_light.gd` | Firefly as a real lamp, the only light with shadows. How far she reaches says how much she has left |
| `scripts/towns/swamp_tree.gdshader`, `firefly_beams.gdshader` | Trees that thin in front of the camera; beams in the mist |
| `lines/wood.txt` | What Firefly says when a trick is first needed |
| `scripts/towns/wild_growth.gd` | The dark trees past the wood's edge. Looks only |

Switches are under F1 > Light, sky and fog (`wood_...`).

## Check it

- `godot --headless --fixed-fps 60 --path . res://scratch/swamp_wood/check.tscn`. It walks the ways, works every puzzle and fights nothing (`quick`).
- `xvfb-run -a godot ... res://scratch/swamp_wood/check.tscn -- --pics=<dir>` takes pictures along the way. Under xvfb without `--fixed-fps` the two "Firefly's reach" lines fail falsely, as her light eases over real time.
- `teach_shot.tscn -- --pics=<dir> --only=shy|heavy` plays Firefly's two lessons with real talks and buttons. `fight_shot.tscn` and `light_shot.tscn` picture a fight and her light.
- Frame rate has never been measured on the user's laptop. Cloud pictures say nothing about it.

## Gotchas

- 2027-01-01: lamps placed at random off the ways landed inside tree trunks and stayed there for good. Whatever wanders here has to be able to drift through a trunk to get out.
- 2027-01-01: the posts were thin dark rods on dark ground, and the user only found two. A thing to find in the dark needs a light or a pale colour.
- 2027-01-01: the wandering lamps lit two of the three posts before Pip arrived. Anything they can set off by walking needs Pip there to count. A check that only did the puzzle passed; it now also asserts that no post is lit beforehand.
- 2027-01-01: the user reached the old one without ever sending Firefly ahead. A trick on a button isn't learnt until somewhere can't be passed without it.
- 2027-01-01: Firefly dimmed evenly over five minutes and nobody could see it happen. Her light now draws in sooner, lasts 3.5 minutes, and she says when she is at half and at a quarter.
- 2027-01-01: sun shadows redraw the whole wood, so they go off deep inside, boughs cast none, and trees are drawn in 24 m squares so that more can be culled.
- 2027-01-01: a talk box doesn't stop Pip walking, and the press that shuts it can send Firefly off as well. Hold `still_for` until the box has gone, as `_tell` does.
- 2027-01-01: a new gate needs `_past()` to answer for saves already further in, or it shuts behind them.
- 2027-01-01: the wood notices Pip in `_process`, which needn't run between two physics ticks without `--fixed-fps`. A probe that moves him must also wait for process frames (`_stand` in the check).
- 2027-01-01: a roamer reaching Pip opens a fight and upsets the check's fight count, so the check sets `hunters = 0` outside the roamer section.
