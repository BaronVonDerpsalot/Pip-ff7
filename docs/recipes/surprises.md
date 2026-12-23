# Recipe: surprises in Wickwater (THE-308)

Small things nobody asked Pip to do, that the town does by itself or does back. The user, 2026-12-23: "Until Christmas, we're looking
at polish, and cool shit." Each is one script hung on the district, one probe, one review item.

## What there is
| Surprise | Code | Words | Probe |
|---|---|---|---|
| The market clock strikes: the whole square dances behind Pip, then denies it | `scripts/clock_strikes.gd` | `DENIALS` there; `clock_jig_*` in `lines/road_chat.txt` | `tools/clock_probe/probe.tscn` |
| Somebody already lives in the bins ("Occupied."), and in the end so does Pip | `scripts/bin_dweller.gd` | `lines/dustin.txt` | `tools/dustin_probe/probe.tscn` |

## Rules
- Nothing stops her walking off, and nothing starts while a talk, race, carry or minigame has Pip (`free_to_chat` in `district_3d.gd`).
- The first time comes soon; after that it is rare. Count the times in a flag, and let the joke move on each time.
- Whoever takes a villager over sets `reacting` in their entry and takes it off again, whatever interrupts (`hello.md`).
- To move someone with a routine, set `pos` in their `NpcRoutines.states` entry and call `_apply`: their walk carries on from there after.
- Pip and Firefly remark on it with a `called` chat in `lines/road_chat.txt` (`RoadChat.call_chat`): it plays there and then.
- No new in-jokes: the user sends those.
