# Recipe: surprises in Wickwater (THE-308)

Small things nobody asked Pip to do, that the town does by itself or does back. The user, 2026-12-23: "Until Christmas, we're looking
at polish, and cool shit." Each is one script hung on the district, one probe, one review item.

## What there is
| Surprise | Code | Words | Probe |
|---|---|---|---|
| The market clock strikes: the whole square dances behind Pip, then denies it | `scripts/clock_strikes.gd` | `DENIALS` there; `clock_jig_*` in `lines/road_chat.txt` | `tools/clock_probe/probe.tscn` |
| Somebody already lives in the bins ("Occupied."), and in the end so does Pip | `scripts/bin_dweller.gd` | `lines/dustin.txt` | `tools/dustin_probe/probe.tscn` |
| A snail crosses town all game with a same-day parcel, a bit further on each chapter, and delivers it in the last | `scripts/parcel_snail.gd` | `lines/parcel_snail.txt` | `tools/parcel_probe/probe.tscn` |
| The wells answer back, shouts and farts alike | `scripts/wishing_well.gd` | `lines/wells.txt` | `tools/well_probe/probe.tscn` |
| Five goslings hatch, take Pip for their mum and copy everything he does | `scripts/goslings.gd`, `scripts/gosling_nest.gd` | `lines/goslings.txt` | `tools/gosling_probe/probe.tscn` |
| A statue in Hall Square moves whenever he is out of sight, until he is caught at his lunch | `scripts/shy_statue.gd` | `lines/statue.txt`; `statue_*` in `lines/road_chat.txt` | `tools/statue_probe/probe.tscn` |
| A fart beside a street lamp catches light; three in a row go round the square | `scripts/lamp_flare.gd` | `lamp_flare_*` in `lines/road_chat.txt` | `tools/lamp_flare_probe/probe.tscn` |
| They know each other: the well is waiting in for the snail, the goose has had somebody else's bath | `scripts/gag_meets.gd` | `lines/gags_meet.txt` | `tests/test_gag_meets.gd`, `tools/gag_meets_probe/probe.tscn` |

## Rules
- Nothing stops her walking off, and nothing starts while a talk, race, carry or minigame has Pip (`free_to_chat` in `district_3d.gd`).
- They work by being rare, so the town is nearly full. The user, 2026-12-23, on the first five: "Is the magic in how sparse they are?"
  Prefer giving one that is there another turn, or letting two of them meet, to adding a ninth.
  That is for the ones above, which happen to him. Things that wait to be poked are welcome in any number (the user, 2026-12-25), below.
- The first time comes soon; after that it is rare. Count the times in a flag, and let the joke move on each time.
- Whoever takes a villager over sets `reacting` in their entry and takes it off again, whatever interrupts (`hello.md`).
- To move someone with a routine, set `pos` in their `NpcRoutines.states` entry and call `_apply`: their walk carries on from there after.
- Pip and Firefly remark on it with a `called` chat in `lines/road_chat.txt` (`RoadChat.call_chat`): it plays there and then.
- Somebody who belongs to no square goes in `standing_npcs`, and what he bumps into in `standing_blockers` (`district_3d.gd`).
- Somebody with a talk of their own (`prompt()` and `talk(box_top)`) goes in their entry as `talker`; Story3D asks them.
- Two of them meeting is a conversation in `lines/gags_meet.txt` and a line each in `GagMeets.WHO` and `GagMeets.ready`.
- A new well is one line in `NewModels.EXTRAS`; the district gives it its voice.
- Faces for the dialogue box that are only an old one dressed up: `tools/dustin_probe/portraits.py`.
- No new in-jokes: the user sends those.

## Things to poke (THE-334)
The user, 2026-12-25: "Stuff that makes no difference to anything, but is entertaining to interact with." They wait for the talk
button, move on a turn each time, notice a fart, and give nothing. There are fourteen kinds in sixteen places, and a mud bubble in
the marsh (`marsh-3d.md`).
- Code: one script each in `scripts/pokes/`, on `Poke` (`poke.gd`). Which square each is in: `PLACES` in `pokes.gd`; `ON_MODEL`
  gives a voice to a prop that already stood there. Words: `lines/pokes.txt`. Sounds: `tools/pokes/make_sounds.py`.
- A new one: a script that extends `Poke` with `_build`, `prompt`, `_poked` and `_farted`; a line in `KINDS` and in `PLACES`; its
  words. Prefer a square that has none.
- The words float over whoever says them and Pip keeps his legs, so she can leave halfway. Only the post box opens the dialogue
  window, because it asks him things.
- While one speaks, `Poke.on_air()` keeps Pip and Firefly's road chat quiet, and `Poke.lively()` keeps him from lying down.
- Look at them: `tools/poke_probe/probe.gd`, `--only=gong,choir --out=<dir>` for a sheet of pictures each. In the cloud add
  `--rendering-driver opengl3 --rendering-method gl_compatibility`: on software Vulkan the squares are never built in time.
