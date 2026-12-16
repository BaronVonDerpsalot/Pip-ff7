# Map board: what the game needs that the board doesn't hold yet (2026-12-16)

A gap report on the four region specs (`tools/map_board/specs/*.json`: Wickwater, Tidesend, Tendwell, Lowmere), with a cheap schema addition. Read-only audit: no board write, no republish, no painting, no pod. Counts come from a keyword scan of the specs against `docs/story/story-all.md`, `docs/recipes/quests.md` and `docs/DECISIONS.md`, so they are rough (names a scene's text mentions), not exact.

## What the board holds today
259 scenes (75 / 94 / 70 / 20), 31 gates, 8 roads to the overworld. Per scene: name, shot, kind, env, props, purpose, a line on what Pip does, an art prompt, optional free-text notes. Per district and region: purpose, notes, style. **Nothing is structured beyond that.** Every story fact lives in prose in `purpose`, `pip` and `notes`, so nothing can be checked, counted or exported to the game.

## The gaps, with counts
**1. Gates have no condition (31 of 31).** A gate is a pair of scene keys. The conditions all exist, in prose: the vine bridge (Tendwell `Shellingham's Shade:v3` to `The Wilt:c`), low tide only (Tidesend `Spawnbury's Strand:f1` to the Sunken Quarter, and the drain culvert), the jammed gate and halfway path (The Divide, mid-tide), the second roads that open after the boss (all four regions), Wickwater's Nutkeep top "needs Firefly". None can be read by a tool. The 8 overworld roads also have no open condition beyond a sentence in the region notes, and DECISIONS 2026-12-16 (THE-141) wants the game to read which road is open.

**2. NPC placement is incidental (about 105 of 259 scenes name any cast member or quest object).** Examples of cast with no home: Mr Teeterlow (owns the bunting, afraid of heights) is in 0 Wickwater scenes although the bunting hunt is the region's thread; Chairsquirrel Bramwell Nutley is in 0 (his two committee colleagues are placed); the swirl-eyed frog drummer is in 0; Old Mole is in none. Firefly is placed 1 time in Wickwater, 0 in Tidesend, 7 in Tendwell, 0 in Lowmere, so whether she follows Pip is undefined in the data. Generic "stallholders", "boatfolk" and "visitors" have no count or look.

**3. Quest beats are only half pinned, both ways.**
- *Beats with no scene:* the whole opening, B25 to B35 (prelude, mid-step marsh, first puddle, first tub, the fairy and the frog, Firefly arrives, "Squirrels! Run!", catch the squirrel) has no board scene; the board starts at the Approach Boardwalk. The eleven overworld chokepoints (DECISIONS 2026-12-11: A1 to A4, B1 to B4, C1 to C3) are not on the board either. The Wickwater fetch quest is only partly traceable: reed 13 scene mentions and string 5, but the drum skin appears in 2 scenes and nothing says which one gives it.
- *Scenes with no purpose beyond looks:* Lowmere shows it cleanly (see the prototype below): 7 of 20 scenes are pinned to nothing, three of them the phase scenes the notes call quest scenes (Lamp Wall, Flood Steps, Vine Pillars). In Tidesend only 7 of 94 scenes carry a note at all, so most of its scenes (87) say nothing about what happens there beyond the `pip` line.

**4. Pickups and interactables: one set is numbered, the rest is not.** Wickwater's bunting is the only collectable with a count ("Bunting piece 1 of 6" through "6 of 6", all six present). Everything else is unnumbered prose: Tidesend's relics and lore books (Sunken Quarter, 3 scenes) and the possible Spool piece, the Tendwell rewards (lolly-cap, Participant rosette marked Otter Category), the Spool shard, Mothrag coin and winding key (story-all: "findable, where it's placed is not set"), and the in-jokes with a home (the fruit stack, THE-125 and the In-jokes milestone). No scene says "this holds a pickup" in a way the game could place it.

**5. Encounters: none planned (0 of 259).** Combat is turn-based (`scripts/combat/turn_fight.gd`), but no scene says whether a fight happens there, with what, or on which backdrop. Backdrops (`docs/story/battle-backdrops.md`) are keyed to the old hubs and roads (`battle_hub2_a`), not to districts. Fixed fights that are settled (the Clog, the Lowmere general) appear only in notes. Whether regions 1 to 3 have random or fixed fights at all is not decided; the data can leave it blank.

**6. Music and ambience: 9 scenes mention sound, 0 districts have a track.** The layered engine has moods and stingers (`docs/recipes/music.md`), and the Wickwater signature is music-driven (lanterns pulse to the Organ's snoring; tadpoles "follow the music"), but no district, region or scene names a track, mood or ambience.

**7. State variants live in notes.** The notes repeat "a lighting and water variant, not extra scenes": the festival at dusk, the rosette ceremony, Tidesend's three tide levels, the wilt creeping in after each quest, Lowmere's three fight phases. There is no field saying which scenes have variants or what switches them, though each one needs a painting and a flag.

**8. Walk areas and occluders: not a planning gap.** They are made per painting by the pipeline (`/occlusion`, the 3D editor's `walk` and `zones` export, the review queue's masks), after the scene exists. Putting them in the spec would only duplicate them. The board should show their *status* per shot (painted, walk drawn, occluders accepted), read from the review queue; that needs no spec field. NPC standing spots belong in the blockout's zones, not the spec.

**9. Smaller things found.** (a) The importer silently drops any scene field it does not know (`sceneX` in `board.html` keeps only kind, props, cam, env, overworld, artPrompt), so extra fields in a spec vanish unseen. (b) The notes caps (600 a scene, 1,200 elsewhere) and the 256 KiB board cap make prose a poor home for structured facts. (c) Regenerating a spec from its `_gen.py` drops hand edits and cameras, so structured data must live somewhere a regenerate does not clobber. (d) Region 2's scenes carry few canon notes next to Wickwater's (7 of 94 against 43 of 75), so Tidesend is the one that needs the most pinning.

## Proposal: a game-data sidecar per region
Cheapest route, with no board change and nothing a regenerate can clobber: one file beside each spec, `tools/map_board/specs/game/<region>.game.json`, checked by the new `tools/map_board/game_check.py`. It reuses what the game already reads: the snake_case Story Room ids, and the check grammar of `lines/quests.txt` (`flag:x`, `quest:x`, `item:x:n`, `woken:x`, `wake_all:Area`), plus `tide:low|mid|high`.

```
{ "cast":      [{id, name, kind: npc|boss|ambient|hypnotised|companion, at: ["District:key", ...]}],
  "quests":    [{id, title, giver: cast id, steps: [{id, at: "District:key", check, sets: [flag]}]}],
  "pickups":   [{id, kind: bunting|relic|lore|reward|joke|key, at, n: "3/6", group, sets}],
  "encounters":[{at: "District:key" or "District", foes: [ids], backdrop, when: once|always|flag, sets}],
  "gates":     [{a, b, needs: check, why, sets}],        // a or b may be "overworld:main" / "overworld:second"
  "audio":     {"District": {track, mood, amb}},
  "variants":  [{at, kind: time|tide|wilt|phase, values: [...]}],
  "flags":     {flag: "who sets it"} }
```
Region-level tables keyed by scene, not fields on 259 scenes, because the facts cross scenes (a quest has steps in four districts; a gate has two ends) and because a table is one place to count from. `game_check.py` then answers both orphan questions in one run: a cast member, quest step, pickup or gate pointing at a missing scene is a **problem**; a scene nothing pins, a spec gate with no condition, a district with no audio, a pickup group missing a number, and a `needs` flag nothing sets are **gaps**.

**Worked example: `specs/game/lowmere.game.json`** (the whole region, a proposal for the user to correct). `python3 tools/map_board/game_check.py tools/map_board/specs/lowmere.json` pins 13 of 20 scenes, finds the three quest-tail scenes with no step (Lamp Wall, Flood Steps, Vine Pillars) and the general's backdrop as a single missing id (`battle_hub4_a` is a proposal, not a painted backdrop). The checker without a sidecar just reports that nothing is pinned.

**Per-scene cost in the board, later:** one short `game` string on a scene (cast ids and pickup ids, about 40 bytes) and an icon row, with the tables kept out of `board/main` so the 256 KiB cap is untouched.

## Backfilled (2026-12-16, same PR)
All four regions now have a sidecar (`specs/game/*.game.json`); `game_check.py` finds no problems and no gaps on any. Pinned scenes (a cast home, quest step, pickup, fight, light, gate or variant): Wickwater 48 of 75, Tidesend 62 of 94, Tendwell 33 of 70, Lowmere 13 of 20. What is left unpinned is mostly plain streets, vistas, shops and centres, plus a few scenes worth a look (Wickwater's Listening Horn and First Lantern Shrine, Lowmere's three phase scenes). New in the format since the first draft: `lights` (scenes that need Firefly's light), `gates_default: open`, and `encounters` with `kind: monster_tail` (a few monster scenes ending in a quest item, per the user) or `set_piece`.

Proposed, not canon: every id marked (new), the monster tails (Wickwater's Boiler Room, Tidesend's Piling Row and Sunken Quarter, Tendwell's Wilt path and Wild Inside), the music track names, and the tide and flag conditions on gates. One inconsistency found: the Wickwater notes say the last bunting piece is at the top of the Nutkeep, but the spec puts piece 6 in the Foot Bath Garden and piece 5 at the Nutkeep top; the sidecar follows the spec.

## Order of work
1. **Done in this PR:** report, recipe pointer, `game_check.py`, all four sidecars.
2. **The user corrects the sidecars** (monster tails, items, flags) as he corrects the spec.
3. **Opening and overworld:** a decision for the user, not a data job: put B25 to B35 and the eleven chokepoints on the board as a "Monarch's Wallow" region and an overworld level, or keep them in the story docs.
4. **Landing it on the board waits** until the storage thread (Split map board data to lift size cap) has merged. After that: `board.html` reads the sidecar tables (import, a pin row on cards, orphan list in the Details panel), and the Export/Apply path carries a `game` block. Until then nothing here touches the board, the database or the artifact.

## Decided (2026-12-16, the user; in DECISIONS)
- Fights: no random encounters inside regions. A few monster-filled tails per region, each ending in a quest item; random encounters only on the 3D overworld. The sidecar's `encounters` table lists those tails (`at` a tail's scenes).
- Firefly stays with Pip from Wickwater on, in prerendered scenes and the overworld, and lights dark areas with Godot's lighting. Sidecar: a `lights` flag per scene is worth adding (dark scenes where she is needed).
- Sidecar files in the repo, 2026-12-16 (the user: "Let's do the sidecar"). The board will read them after the storage split merges.
