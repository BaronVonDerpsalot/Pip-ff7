# Which set pieces and content should become recipes (proposal, brainstorm)

Planning only, nothing built. Written 2026-12-20 for the user's question: what does a main quest like the barrow race
(THE-204) really take, and which other parts of the game deserve a slick "clone it" recipe? Costs are in Sonnet
sessions (one session is roughly one thread of a few hours); "recipe" means a worked example plus a probe, like
`recipes/quests.md` "Clone a quest".

## 1. What "done" means for a set piece like the barrow race

The issue (THE-204) says "a race, barks, a timer or rivals, `barrow_raced` on finishing" and "fits the minigame host
pattern". That is the data and the probe. The user's picture is bigger, and it is right: the issue only counts as the
race once the parts below exist. Nothing here is built; this is what each costs.

| Part | What it is | What exists now | Missing |
|---|---|---|---|
| Quest wiring | giver talk, step, flag `barrow_raced`, reward | whole quest recipe (`quests.md`) | nothing |
| Route | ordered checkpoints round Race Bend, across districts | sidecar lists the spots (b1, b2, g1, e1, f1); districts exist in 3D | a route format (`race:` block: gates in metres, laps, start line) and gates that fire as Pip crosses them |
| Race rules | countdown, timer, lap/gate order, finish, restart, a fail that is kind | none | one `Race` script that reads the route and emits `started`, `gate`, `finished`; no rubber-banding needed for a one-off |
| Pip pushing the barrow | a carry pose, steering, a wobble, speed limits | a wheelbarrow GLB (`assets/creatures/wheelbarrow`), Pip's rig, a move system (`scripts/moves/`, crate carry in THE-202 not built) | a Pip "push barrow" clip (Blender rig work, high-stakes, needs the user's yes), barrow attached to a hand-socket, a barrow-speed profile |
| Rivals | N NPCs racing: path-following at set pace with catch-up/slow-down so it is close | creatures only have the shared biped clips (walk is the only one routines use); `NpcRoutines` has walk-to-spot with side-stepping | rival clips (barrow push for 3 to 4 creature types, or reuse the walk clip with a barrow prop and say so), a `follow_route` step with a pace curve, a stumble/spill beat |
| Race UI | countdown 3-2-1, timer, position, lap, finish banner | dialogue box, quest toast, HUD hint line in the district scripts | a small `RaceHud` (generic, reused by any timed thing) |
| Commentary | barks keyed to race state (start, overtaking, last gate, win) | `bark_barrow_commentator` pool in `data/lantern_market/barks.json`, bubbles over heads | a bark trigger on race events, not only on proximity |
| Cinematic bookends | starting line cutscene, finish reaction | cutscene text format (`cutscenes.md`), works in 3D via `Story3D` | none beyond writing them |
| Audio | start horn, crowd, music stinger | music system (`music.md`), stems | a race stinger and cheer sound; tied to the Organ clock if wanted |
| Probe | drive Pip through every gate in order, out of order, and check the flag, rivals finish, save and load | the `--story` probe style | the race probe (headless, scripted input) |

Rough size: the generic engine part (route, rules, HUD, rival follower, barks on events) is 2 sessions. The Pip clip
and barrow socket is a Blender job of its own, 1 session plus the user's yes. Rival clips are optional for Christmas
if rivals are shown as simple walkers with a barrow prop. So "L" in the issue is fair only if the clip is faked
(Pip walks with the barrow parented to his hands, no new clip). The honest version is L plus a Blender task.

The point for recipes: almost none of this is barrow-specific. Route plus rules plus HUD plus barks-on-events is a
**timed course**, and the same engine runs a snail derby, Fennick's relay, the rope carry (THE-224) and tiptoe
(THE-202, with a noise meter instead of a clock). The first one pays for the engine; the second is cheap.

## 2. Candidate recipes, ranked

Rank is how often it recurs across the four regions times how much a recipe saves. "Exists" is what is in the repo
today (checked against `docs/recipes/` and `scripts/`, 2026-12-20).

| # | Recipe | Recurs | Exists now | A recipe would contain | Missing setup | Cost |
|---|---|---|---|---|---|---|
| 1 | **Timed course / set-piece engine** (races, tiptoe, carry, relay) | 4 to 8 times (every region wants one) | minigame host (`minigame-spots.md`), moves folder, nothing shared | `data/courses/<id>.json` (route, gates, rules, rivals, bark triggers), `Course` node, `RaceHud`, a probe that runs any course, worked example = barrow race | route format, hand-socket carry, rival follower | 2 sessions engine, +1 per new move |
| 2 | **Quest kinds beyond fetch** (escort, deliver-to, talk-chain, hold-up, timed) | every quest (about 40 in 4 regions) | talk, count pickups, treaty chain (`quests.md`); fart-wake pending (THE-203) | one worked example per kind with its `on_set:` effects, a quest-kind cheat sheet, and a `check` that lists the flags a quest needs | `give:`/`take:` item effects with a "carried item" shown on Pip (THE-222 flannel, 223 pot, 224 rope all need it), escort follow | 1 session for item carry + deliver, the rest as it is used |
| 3 | **Barks and world filler wired in** | hundreds of lines | filler recipe writes lines to the Story Room (`world-filler.md`); bark pools exist in Lantern Market | one path from Story Room return file to `barks.json`, trigger types (proximity, race event, chapter, time of day), a probe that every pool is non-empty and has no repeats in a row | a Story-Room-to-barks importer, event triggers | 1 session |
| 4 | **Cinematics, in-engine** (the cheap ones) | one per district, 22 (THE-211) | `cutscenes.md` text format; works in 3D; two exist | a shot-list template (who, where, camera, lines, flag set), camera "marks" you place in the board instead of reading painting pixels, a preview command that plays one cutscene alone | camera marks for 3D (cutscene coordinates are painting pixels today), a `--cutscene <name>` runner | 1 session |
| 5 | **Cinematics, tracked** (Flow plus Blender, showstoppers) | 3 to 5 in the game | `cinematics-tracked.md`, proven once, never used | already a recipe, but it is a manual 5-stage Blender hand job | a script that runs the stages unattended and a "plate to game" import step | 1 to 2 sessions, low priority |
| 6 | **Items, rewards, shops** | all quests pay out; shops arguably later | `[item.*]` in `lines/menu.cfg`, `on_set: item:/pebbles:`, inventory | an item-add checklist (menu.cfg entry, icon, sound, where it is found, what uses it), and a shop/stall-buy trial only if the user wants to spend pebbles | there is no shop UI; pebbles have no sink yet | 0.5 session for the checklist; a shop is 1 session and a design call |
| 7 | **NPC schedules and cast** | every populated district | `npc-routines.md`, `npc-wander.md`, `lines/routines.txt` | already good. Add: "new named villager" checklist (skin, voice-sheet entry, story id, routine, bark pool), one place | a scripted `npc_cast` command that lists which story people lack a skin, a routine or barks | 0.5 session |
| 8 | **Battles and foes** | one roster per region | `battle-data.md` is already a data-only recipe with a test | probably leave alone; add "a foe from a Meshy model" steps | none | 0 |
| 9 | **Scene dressing and props** | constant | `blockout.md`, `world-filler`, `house-models.md`, `scene-builder-3d.md`, prop trial (THE-219) | a "place props in a district" page: hand file entries, kit props, collision, how to check | the prop pipeline picks are still open | 0.5 session after THE-219 settles |
| 10 | **Minigames from scratch** | about 1 per region | `minigame-spots.md` covers hosting, not building | a "start a new minigame" template scene with leave-handling and a played flag already done | template scene | 0.5 session |
| 11 | **Music cues per quest** | every quest swell | `music.md`, stems | a `music:` effect on quest steps ("louder near pickup" from THE-199 is hand-coded) | `on_set: music:` and proximity swell as a reusable node | 0.5 session |
| 12 | **Region intake** (a new region from board to playable) | 3 more | `region-specs.md`, `world-filler`, `overworld-json.md` | it is a sequence of existing recipes in order; a checklist page | written 2026-12-26: `recipes/build-a-part.md` | done |

## 3. The pipeline needs more setup, and which bits

The user's hunch is right. Four gaps hold back "slick" workflows, in order of how much they block:

1. **No single place that says what a finished quest needs.** Add a "quest done checklist" to `quests.md`: words,
   quest entry, who says what, where they stand, pickups, rewards, nudge line, music, bark, probe order. Cost: a doc.
2. **No generic timed/steered course.** Everything in row 1 above.
3. **No way to carry an item visibly** (rope, flannel, pot, barrow, bunting). Three Lantern Market side quests and
   the tiptoe all need it. One hand-socket system serves all of them.
4. **No cutscene camera marks in 3D**, so every cinematic is positioned by trial and error.

## 4. Recommended build order

1. **Quest done checklist + item carry/deliver** (rows 2 and 11 together): about 1.5 sessions, unblocks THE-222,
   223, 224, 200 and 202 and gives the rest a pattern to copy.
2. **Timed course engine, proven on the barrow race** (row 1): 2 sessions, with the barrow clip faked (barrow
   parented to Pip's hands) and rivals as walkers with the same prop. Real push animation is a separate, later
   Blender ticket the user says yes to. Do tiptoe (THE-202) second on the same engine, to prove it is reusable.
3. **Barks wired from the Story Room** (row 3): 1 session, high volume of content to feed.
4. **Cutscene camera marks and a runner** (row 4): 1 session, needed before the 22 district cinematics (THE-211).
5. Small checklist pages as filler (rows 7, 9, 10, 12): half a session each, any time.
6. Leave rows 5 and 8 alone until something needs them.

Model: Sonnet for all of it. Opus once, at most, for the course engine's data format, since the other set pieces
copy whatever it decides.

## 5. The user's answers (2026-12-20) and the approach they lead to

- **MVP or the whole thing in one thread?** The user asked for guidance. Recommendation: **engine first with placeholder
  clips, then an asset pass.** Thread 1 builds the generic part (route, rules, HUD, rival follower, bark events, probe)
  with the barrow parented to Pip's hands and rivals walking with the same prop, and proves it plays. Thread 2, a
  separate asset pass, makes the real push clips (Pip's rig change needs the user's yes) and rival variants, dropped
  in without touching the engine. Reason: the engine is the part other set pieces reuse, and a modelled and animated
  barrow is wasted if the pacing turns out wrong. This is the same cycle as the model policy: prove the idea, then make
  it solid.
- **Rivals:** visible racers, for a finished look. Fall back to times only if it truly hurts the game; dropping to
  30 fps is acceptable if needed. Add a rival count and the frame-time cost to the course probe, so the choice is
  measured (the routines probe already prints per-tick cost).
- **Shops:** will be part of the game, timing undecided (now or later). Added to the order below as a candidate; it
  is not scheduled until the user decides. It needs a design call first: what pebbles buy, where stalls sell, and a
  buy UI (row 6 above).

## 6. Order with shops placed

1 quest checklist and item carry; 2 course engine on the barrow race (placeholder clips); 3 tiptoe on the same
engine; 4 barks from the Story Room; 5 cinematic camera marks; 6 **shop design call, then a shop recipe (1 session)**:
slot it after item carry, because a shop is "carry an item, hand over pebbles", and before any region that needs
selling; 7 the barrow asset pass (clips, rival variants) once the engine feels right.
