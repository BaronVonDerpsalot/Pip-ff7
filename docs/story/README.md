# Story export

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

A snapshot of the Story Room (the Pip series' writers' room), so agents on either account can read the story without opening the artifact. **The Story Room is the original; these files are a copy.** Send changes back as a return file (see `RETURN.md`), never by editing these.

Current pack: handover `ho-20261208-0136-010b11` (8 Dec 2026, every game, with visual specs), refreshed on 17 Dec 2026 (THE-89) from the live Story Room database, whose latest edit is from 11 Dec. The refresh covers the story records (games, entries, beats, scenes, loose ends, flags). The visual specs, the shot list and the screen prompts are still the 8 Dec versions: they need a fresh export from the Story Room (below). The refreshed files carry no handover id or fingerprint of their own.

| File | What it is |
|---|---|
| `START-HERE.md` | Read first: house rules, where things stand, the data model. |
| `story-all.md` | The story laid out for reading, every record with its id. |
| `data.json` | The same records as data, plus the visual specs. |
| `shots-pip-ff7.md` | Pip 2's shot list for the flow-assets skill: every spec still to make, in game order, with stale specs and states held back. Refreshed 8 Dec 2026 after hub 3's finale, hub 4 (Lowmere) and the cast's character specs went in. |
| `screen-prompts.md` | A style-free image prompt for every Pip 2 screen (camera, scene, walkable ground, what hides Pip, light, mood), the slice's three screens first, the rest parked in game order. Derived from `data.json`; the style suffix is one separate block at the top. |
| `RETURN.md` | How to send changes back. |
| `returns/` | Return files from the other account. |

## What the 17 Dec refresh changed

Read from the live Story Room database (the same one Hand over exports from), with the same scrub as the 8 Dec pack. B-numbers are counted the way the Story Room counts them, so they match its "Beats" list.

- **Beats: 46 to 54.** New: B45 `hub_3_finale_the_lid` [canon], and the seven Lowmere beats B47 `hub_4_the_road_down`, B48 `hub_4_hes_waiting`, B49 `hub_4_alone_and_losing`, B50 `hub_4_help_comes_back`, B51 `hub_4_all_three_at_once`, B52 `hub_4_the_twitch` and B53 `hub_4_he_gets_away`, all [brainstorm]. `hub_4_the_general` moves from B45 to B46 and `master_chef_surgeon_dj` from B46 to B54. B1 to B44 are unchanged.
- **Entries: 177 to 232 here (185 to 240 in the room; the same 8 real-place in-jokes stay out).** 55 new: 27 characters (the filler cast for the hubs, such as Pessimy Drabwick, Hepzibah Gourde and Surveyor-Sergeant Plumb), 11 lore records (the customs and sayings behind the barks), 6 places (Lowmere, the road from hub 3 to hub 4, the Dry Tower, the garden wall, the Tide Bell, the Straight Line Causeway), 6 events, 4 factions and 1 item.
- **Scenes: 2 to 418.** The world-filler scenes (barks, crowd talk, signs, examine text, lore books) that Mike imported on 11 Dec. They are all [brainstorm]. In `story-all.md` they sit under "Scenes not on a beat" without their lines; the lines are in `data.json` and in the `returns/` files they came from. `the_wrong_door` and `mid_step_into_the_marsh` gained placement fields (screen, trigger, spot, copy, repeat).
- **Flags: 0 to 22.** World-event flags for the filler lines (for example `band_tuned`, `barge_floated`). They are brainstorm names and may be renamed.
- **Edited records.** `hub_3_the_garden_village` now ends "Finale: The Lid". `hub_4_clue_ideas` records Mike's 8 Dec pick of "smoke and the twitch". `joke_christine_wont_play_ff7` now splits the six ideas: 1 (the controller slide) stays IN, 4, 5 and 6 are KEPT but still ideas (the slice has no saves), and 2 and 3 are PARKED until a game has party menus or turn battles. Pip 2's game note now says Godot 4.7 (Phaser was dropped on 12 Nov), and Pip 3's note now marks its "last moon game" art direction as an exception to the no-art-direction rule: it stays on the story side until Pip 3 gets a game project.
- **Settled.** `le_what_is_hub_4_as_a_place` is closed: Lowmere is one arena, no village and no side quests, and folk from regions 1 to 3 join mid-fight. Q numbers after it shift down by one.
- **Not yet in the Story Room.** The return files from 8 to 16 Dec (`overworld-route`, `hub-split`, `placeholder-lines`, `pre-game-fakeout`, `her-thread`, `fruit-stacks`, `hubs-to-regions`, `world-brainstorm`) are still waiting for the import (THE-94). So the overworld chokepoint beats (`ow_*`), the region quest beats (`h1_q1_…` and so on) and the placeholder scenes (`ph_*`) have no B-number yet, and the Story Room's Lowmere beats do not yet carry the return files' changes (for example `hub_4_hes_waiting` requires `ow_c2_the_swirl_meadow` in the return file but `hub_4_the_road_down` in the Story Room). `M8-HANDOVER.md` is the guide for those.

## Public copy

This repo is public, so the pack is trimmed before it goes in: real place names are replaced with "(real place)", the eight real-place in-joke records are left out, and the full story and app copy aren't committed. Only the disguised in-world names stay.

## Refreshing it

In the Story Room: Room → Export → Hand over to another account → Story work (or Coding agent for specs), inbox off. Scrub it the same way before committing.

The shot list: Room → Export → Shot list for the game project → Pip 2, Area All → Copy, saved as `shots-pip-ff7.md`. Its file name is the game project's, so the flow-assets skill finds it.
