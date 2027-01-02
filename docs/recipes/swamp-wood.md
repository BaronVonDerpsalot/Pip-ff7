# The Swamp Wood

The wood between The Reach and the Cypress Banks (THE-444). The plan, and what is a placeholder, is in `../plans/tidesend-wilds.md`.
Firefly's beams are in `tidesend-look.md` too, and her lamp in a fight in `road-fights.md`.

## How it fits together

| File | What it does |
|---|---|
| `scripts/towns/swamp_wood.gd` (`SwampWood`) | Everything: rooms and ways (in the wild's metres), trees and walls, the gates, the posts and stump, the lamps' wandering, Firefly, fights |
| `scripts/towns/lamp_carrier.gd` | One of the people with a lamp |
| `scripts/towns/wraith_arms.gd` (`WraithArms`) | Its four arms, moved by code: one holds the lamp, three grope for Pip. `near`, looked at, knocked down and freed each change them |
| `tools/creatures/rig_wraith.py <still.glb> <out.glb>` | Puts the bones in Meshy's still model (`murk_wraith_rig.glb`). The paint still comes from the still one |
| `scripts/towns/firefly_light.gd` | Firefly as a real lamp, the only light with shadows. How far she reaches says how much she has left |
| `scripts/towns/swamp_tree.gdshader`, `firefly_beams.gdshader` | Trees that thin in front of the camera; beams in the mist |
| `scripts/towns/wood_camp.gd` (`WoodCamp`) | A camp: fire, log, and the scenes when Firefly rests (`_first`, `_horse`, `_again`). `SwampWood._camp_scene` says which is due |
| `scripts/towns/shadow_horse.gd` (`ShadowHorse`) | The horse Pip makes at the last camp: flat shapes on the mist, moved by `up`, `trot` and `rear` |
| `scripts/towns/wood_finale.gd` (`WoodFinale`) | The old one's scenes: `meet` (his entrance, once), `reels` (three seconds after rounds one and two), `end` (the lights go home, the day comes in, the jar). The wood's side is `_meet_old`, `_hurt_old`, `_free`, `_dark_now` |
| `scripts/towns/wood_scene.gd` (`WoodScene`) | What the camps and the finale share: a camera, talks with something done on each line, silences, the skip |
| `scripts/towns/light_swarm.gd` | Hundreds of flying lights in one draw |
| `lines/wood.txt` | What Firefly says when a trick is first needed, the two camp talks and the old one's two |
| `scripts/towns/wild_growth.gd` | The dark trees past the wood's edge. Looks only |

## The old one's rounds

`SwampWood._old_tick`, with its numbers at `OLD_RUN_UP`. Looked at, he hides and nothing touches him. With Pip's back to him he takes a run-up
(`backs`), `comes`, and opens his jar to grab (`open`): a big fart let go then is a round. Any other time he `shuts` it and starts again. In round two
he stops short first. In round three he `rages`: he hides from nobody, no fart stops him, and it is always a fight. Being grabbed in the first two
is a fight as well, and winning it counts. `_coach` keeps what to do next at the top of the screen, here and at the first log.

## The way out

`SwampWood.OUT` is a line from his clearing west to the Root road, `OUT_WIDE` either side. The trees on it are in MultiMeshes of their own
(`_plant_the_way_out`) and its walls are separate shapes, so `_part_trees(k)` can slide them apart (0 shut, 1 open). `_open_the_way_out` plays it
after the jar; a save with `wood_free` starts open. The arrow stays until `wood_out`. `WildGrowth` leaves the same line clear of dark trees.

Switches are under F1 > Light, sky and fog (`wood_...`).

## Check it

- `godot --headless --fixed-fps 60 --path . res://scratch/swamp_wood/check.tscn`. It walks the ways, works every puzzle and fights nothing (`quick`).
- `xvfb-run -a godot ... res://scratch/swamp_wood/check.tscn -- --pics=<dir>` takes pictures along the way. Under xvfb without `--fixed-fps` the two "Firefly's reach" lines fail falsely, as her light eases over real time.
- `teach_shot.tscn -- --pics=<dir> --only=shy|heavy` plays Firefly's two lessons with real talks and buttons. `fight_shot.tscn` and `light_shot.tscn` picture a fight and her light.
- `camp_shot.tscn -- --pics=<dir> --only=first|horse|again|skip` plays a camp scene with real buttons and checks that everything is handed back. Headless it only checks.
- `finale_shot.tscn -- --pics=<dir> --only=meet|chase|rounds|end|fight|fight_end|skip_meet|skip_end` does the same for the old one. `chase` lures him and holds the real button. `fight` and `fight_end` win a round by a real fight on autopilot.
- `wraith_shot.tscn -- --pics=<dir>` pictures the people with lamps from all sides, moving and looked at.
- `jump.tscn` goes to review item 337 through the real review list, in Tidesend, and walks in.
- Pictures need Forward+ (`apt-get install mesa-vulkan-drivers`), or the day's sky shows between the trunks. Add `--fixed-fps 60`: the shot scenes then draw only what they save.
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
- 2027-01-01: `host.held = true` gives a scene the camera and Pip, but the wood took it for Pip having left and let the day back in. `_process` counts a camp that is playing (`_resting`) as being there. A new scene in the wood needs the same.
- 2027-01-02: the user saw no horse. The shadow drew properly on the phone's renderer too, but it was only Pip's shape with his arms out. A picture the joke depends on has to be that thing, so it is drawn (`ShadowHorse`). Look at a shot and ask what somebody who hasn't read the script would call it.
- 2027-01-02: "Face the lamp: Talk sends Firefly to it. Face the root: Talk heaves it up" made no sense to the user: both tricks at once, and nobody had said what "the lamp" was. Give one step at a time, name what is on the screen, point at it, and keep it up until it's done (`_coach`).
- 2027-01-02: a log lifted straight up and left there floats. It has an end on the ground now, and a tree planted for it to lean on (`_log_side`).
- 2027-01-02: farts at the old one only had to be big and near, so three in a row did it. What he is doing is read when the button is let go (`_caught`), as the fart comes out a third of a second later.
- 2027-01-01: Pip's own shadow comes before the horse, from the fire's light on a lit, see-through card of mist (`_hang_mist`). Anything by the fire throws one as well, so the stones stop casting while he does it. Nearer to the fire is bigger.
- 2027-01-01: a glow card (`LampCarrier.glow`) that looks right from the play camera is a fog over everything from 3 m. Shrink it for a close shot.
- 2027-01-01: Firefly's `jump_to` takes a place in the world, `her_place` one in the wild's metres. In `wilds.tscn` they are the same and in Tidesend they aren't, so a probe there misses a mix-up (`camp_shot` moves the wild to catch it).
- 2027-01-01: everything the old one does in play happens behind Pip, which is behind the camera or right on top of it. So a round cuts to a camera in front of Pip (`reels`), and his own materials thin out near the camera (`LampCarrier.clears`), which has to be off in a scene or he vanishes from close shots.
- 2027-01-01: Firefly at full strength fills a low camera with orange fog. A scene sets `wood.strength` low and puts it back.
- 2027-01-01: the old one's rounds are saved (`wood_old_hurt`). A review jump to him needs `wood_free`, `wood_old` and `wood_old_hurt` reset.
- 2027-01-01: in Compatibility (phone) the day's sky shows behind the trees in these night scenes. Seen on cloud OpenGL only, not yet on a phone.
- 2027-01-02: after the old one the user couldn't find a way out, because the only one was back through the whole wood. Winning somewhere at the far end has to open a door there.
- 2027-01-02: one of the people with a lamp that touches Pip at the log jumps home, and at the new speed is back in a few seconds if he just stands there. A check that waits and then looks where it is fails falsely.
