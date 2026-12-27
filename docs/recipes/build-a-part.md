# Recipe: build a part of the game, from empty map to finished

The layer above the other recipes: what a part holds, the order to build it in, and where each piece's own recipe is.
Drawn on 2026-12-26 from what Wickwater turned out to be, for part 2 (Tidesend) first. "Part", "chapter" and "region"
mean the same thing here: one town, its people and its stretch of the story.

**Shown** means the repo or `DECISIONS.md` has it. **Suggested** means it is this page's advice, for the user to overrule.
The order below is suggested as a whole: Wickwater was not built in it, and "Sooner next time" says what that cost.

## What a part holds
The user, 2026-12-26: part 2 is "essentially more of the same, but with visual prop and NPC differences, more mini games,
more quests, a new set of bosses". Counts are Wickwater's on that day: a guide to size, not a quota.

| Piece | Wickwater has | Recipe |
|---|---|---|
| Districts | 6, with 57 squares | `region-specs.md`, `scene-builder-3d.md` |
| A look for each district, and a landmark | 6 looks; 5 made landmarks | `../plans/region-looks.md`, `../plans/district-looks.md`, `landmarks.md` |
| Houses and props of its own | one shared set of houses | `house-models.md`, `new-models.md` |
| Story chapters | 8 | `story-weaving.md`, `story-spine.md` |
| Quests | 8 main, 10 side | `quests.md` |
| Named villagers | about 20, plus the crowd | `npc-look.md`, `npc-routines.md`, `story-3d.md` |
| Minigames | 11 hosts | `minigame-spots.md`, `minigames-3d.md` |
| Rooms to walk into | 11, each with a lost thing | `rooms.md` |
| Cinematics | one a district, plus the story's turns | `cinematics-3d.md`, `cinematic-polish.md` |
| A finale that uses what the quests taught | the festival, the visitors, the murk | `story-weaving.md`, `murk-fight.md` |
| Bosses | none: fights are switched off (`fights` in `lines/menu.cfg`) | none yet, see step 7 |
| Music, place sounds, voices | a track a district, and a shared pool | `music.md`, `place-sounds.md`, `voice-studio.md` |
| Light through the day | morning to golden, then the story's own hours | `story-spine.md`, `night-look.md` |
| Small life and jokes | wildlife, weather, bins, signs, things to poke | `wildlife.md`, `rain-shower.md`, `bins.md`, `surprises.md` |
| Map, glossary, photo captions | its own entries in each | `map.md`, `glossary.md`, `photo-and-stats.md` |

## The order
Each step ends at something the user can see or play. Don't start the next before its **gate** passes, except where it
says steps can overlap. Anything over one session inside a step is still cut into MVP, test, polish (`staged-build.md`).

### 1. Agree what it is
- The user's yes to start, and the part's milestone made active, with its "Done when" rewritten for 3D (`CLAUDE.md`, "The board").
- Count open `polish-due` cards. Over the cap, no new minigame, quest or boss can start (`staged-build.md`, "Enforcement").
- Read what is settled: `grep -n <region> docs/DECISIONS.md | cut -c1-600`, its section in `../plans/region-looks.md`, its beats
  in `docs/story/story-all.md`, and any plan that names it.
- Put the design calls ("Open for the user", below) to the user in one go.
- **Gate:** the calls are in `DECISIONS.md`.

### 2. The story on one page
- The part's six beats: arrive, learn, prepare, turn, cost, finale (`story-weaving.md`, sections 1 to 3).
- Every quest gets one line: its giver, its one job, where it goes, what it pays. Start from `../plans/main-quest-chain.md`.
- Every minigame gets one line too: who hosts it, and why Pip would play it.
- Say what the last part leaves open for this one, and what this one plants for the next.
- **Gate:** the user reads the page and says yes. No dialogue is written yet.

### 3. The map, on paper
- First, anything whose shape decides the ground: for Tidesend, the kart lap (`../plans/kart-racing.md`, "The track comes
  before the town") and the tide. Drive or walk it in grey boxes until it is fun, then fit the town round it.
- Every district's shape holds a lap, whether or not it will ever have a race (`town-map.md`, "Every district holds a lap"). Firm for
  Tidesend, the default for later parts.
- Then the districts and scenes (`region-specs.md`). All four regions already have a spec and a game-data file in
  `tools/map_board/specs/`, written before 3D: correct them against step 2, don't start again.
- **Gate:** `spec_check.py` and `game_check.py` pass, `tools/town_map/lap.py` passes for each district drawn on the town map, and the plan picture from `layout.py --png` looks right to the user.

### 4. The whole town, grey and walkable
- Build it with the shared town builder (`town-builder.md`): a hand file, data, a kit and a scene. Never a copy of
  `scripts/wickwater_3d.gd`. If the builder can't do something this part needs, add it to the builder.
- Wire it up now, while it is empty: the road in from the last part and the flag it sets, the way out, saving and loading,
  the map and district names, the debug menu's places, and `release.json`.
- Put a marker where each quest stop goes and measure the walks between them. Move the stop, not the district.
- Make a Windows build with it in, and run it.
- **Gate:** the walk probes pass, the built game opens it, and the user has run about in it.

### 5. One district, properly finished
- Pick the one Pip arrives in. Give it everything: houses, props, look, landmark, light, sounds, a handful of named
  villagers with plenty to say, one quest, one minigame, one room.
- Settle here what the rest will copy: the house set, the triangle budget (`new-models.md`), the prop style, the villagers' look.
- Cost the models for the whole part from this one, and get a yes before spending (`CLAUDE.md`, "Money").
- **Gate:** the user has played it and said yes, and the frame rate holds on the PC (`fps-logging.md`).

### 6. The story, start to end, plain
- Chapters in `lines/story.txt`, every main quest working, the finale and any boss as a rough stand-in. Text and standing
  about is fine; a missing step is not. Steps 6 and 8 can run side by side, in different files.
- A quest is not finished without its marks, trail and map entry (`quests.md`, "Making a quest easy to spot"), and a line from
  whoever Pip just helped saying who is next (`story-spine.md`).
- Teach the playthrough bot the part, playing it well and badly on purpose (`playthrough-bot.md`).
- **Gate:** the bot finishes it from the last part's save, and the user has played it through once.

### 7. The set pieces
- Minigames, side quests and bosses, each as its own staged build. Minigames are 3D from the start.
- **The first boss is built properly before anyone writes a boss recipe**, and that recipe is then written from it (the user agreed,
  2026-12-26). Until then: `../plans/battle-design.md`, `../plans/battle-roster.md` and `battle-data.md`. The user had not yet
  played a fight on 25 Dec (`../plans/roads-with-battles.md`), so let them play one in plain form before dressing it.

### 8. The other districts
- One thread a district, copying step 5. Shared files (the hand file, lines files) are the clashes: one thread at a time in each.
- **Gate:** each district is seen by the user as it lands, not all at the end.

### 9. The big moments
- Staging, camera and music for the arrival, the turn, the finale and one scene a district, on top of a story that already
  works (`cinematics-3d.md`). The finale has people Pip helped in it.

### 10. The life in between
- More for villagers to say on a second and third visit, routines and jobs, wildlife, weather, bins, signs, things to poke,
  lost things, glossary and photo captions. This is the step to fill with whatever turns up.

### 11. Try to break it
- In this order, since each makes the next cheaper: the bot, the visual sweep (`visual-sweep.md`), a read of every line by
  somebody who doesn't know the lore, loading and size (`loading.md`), then the critic (`game-critic.md`).
- **Gate:** nothing stops, sticks or crashes, in the built game as well as the editor.

### 12. Hand it over
- The user plays it start to end on the pad and works through the review list (`review-list.md`).
- `/housekeeping`, then the ◆ sign-off, which only the user closes.
- Open it in `release.json` (`release.md`) and send it to Christine only on the user's word (`updates.md`). Check first
  whether it fits in an update: project settings, input keys and autoloads need a whole new build.
- Correct this page from what the part taught.

## Sooner next time
What Wickwater did late, and what it cost. The history is shown; the lesson drawn from it is suggested.

| Wickwater | So next time |
|---|---|
| Quests were built, then the walks were found too long. Moving stops took the main story from 9.0 to 7.5 km (22 Dec) | Measure walks in the grey town (step 4) |
| The Windows build had no villagers in it, and nothing said so until 21 Dec | Build from the grey town on (step 4) |
| Houses were made from words, tried from a free kit, then remade from concepts (18 to 23 Dec) | Settle the house set in one district (step 5) |
| 28 town models were slimmed on 25 Dec, after the town was full of them | Budget before the first batch (step 5) |
| Quests were hard to pick out until marks were added to all of them (22 Dec) | Marks are part of a quest (step 6) |
| Nine minigames were moved from painted or flat scenes into 3D (22 and 23 Dec), and got a reason to be played after that | 3D from the start, reason written first (steps 2 and 7) |
| All the dialogue was audited on 24 Dec and much of it fixed, because it leaned on lore the player hasn't met | Each line stands alone from the first draft (`npc-routines.md`, "What passers-by say") |
| Landmarks came last, when squares were so full that one couldn't fit where it was wanted (23 Dec) | A landmark goes in before the stalls (step 5) |

From watching the first playthrough (the user, 2026-12-25), two more:
- Christine talks to everyone and doesn't tire of it, so villager talk is worth more than its cost suggests.
- She wanders off the main quest, so every quest has to survive being met out of order.

## When something new turns up
It will (the user, 2026-12-26: "I'm sure, during creation, there will be more new things"). So:
1. Build one of it, properly, inside whichever step it belongs to. Don't build tools for a second one yet.
2. When it has been played, write its recipe and give it a row in `INDEX.md`.
3. If every part should have one, add it to "What a part holds". If it changed the order, change the order.

If it is a change of direction rather than an extra, it needs the user's yes and a `DECISIONS.md` line first.

## Open for the user
Ask at step 1, once per part. Answers go in `DECISIONS.md`, not here.
- How many bosses, and where in the story?
- Are ordinary fights in this part, and only on the roads or in the town too?
- What is the one thing this part has that no other does? (Tidesend's canon has the tide.)
- Which old minigames come back changed, and which are new?
- How big is it? Tidesend's plan is 8 districts and 94 scenes, against Wickwater's 6 and 76.
