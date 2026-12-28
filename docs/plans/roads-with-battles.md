# Roads between districts: the painted look, with fights on them

Plan of 2026-12-25 for THE-276, a proposal for the user to correct. Nothing is built. Lines marked **Decided** or **Picked** are in `docs/DECISIONS.md`. The user has said yes to building the first road once three polish issues are closed.

**Changed 2026-12-28 (DECISIONS):** the first road is the one out of The Divide, not Organ Courtyard to Reed Row, and it no longer waits for polish issues to close. The road from Wickwater to The Divide stays safe. How fights start and what is at stake still stand; the painted look and the Wickwater road table don't apply to it (`side-quests.md`).

**In short:** the long roads between Wickwater's districts get the painted trees and high camera of the land before Wickwater. Foes stand on them where Pip can see them, so he can fight, sneak past or run. Most of the battle system is already built and in the game's code. The new work is the roads' look, and starting a fight without reloading the town. One road is built first, and the user plays it before the rest.

## What was settled before
- **Decided** 2026-12-22: these roads get the overworld passages' style and carry battles, first big thing after Christmas ("puts some stakes into getting around").
- **Decided** 2026-12-16: no random encounters inside regions, because the towns are full of people who wouldn't put up with monsters. The 22 December line opens the roads, not the squares and streets.
- **Decided** 2026-12-17: turn-based, Pip plus Firefly, losing is a game over back to the last save, fights in a region play on painted backdrops, ordinary foes never scale up to Pip.
- **Decided** 2026-12-19: everything outdoors is walkable, with as little loading as possible.

## What is there today (checked 2026-12-25)
- **The battle system is on main.** PR 226 was merged on 18 December; the handover and the card still read as if it were a parked draft. Its 14 tests pass, one of them a whole fight, and the pictures of a fight against a murk blob look tidy. The user has never played it, and only the debug menu opens it.
- **The foes are written too:** 60 foe files and their groups, with a simulator (`docs/plans/battle-roster.md`). The user hasn't approved the scaling or the names.
- **A fight loads its own scene, then loads the whole town again afterwards.** That is fine in the test menu, but on a road it would mean a loading wait after every fight.
- **The timed tap and the fart shows are not built.** THE-152 says Done and is in Linear's trash, but `_fart_timing()` always answers "good".
- **Fights would break in a built game:** no export preset includes `data/battle/`, and the presets leave out `murk_brute`, `murk_wraith` and `murk_wraith_choir`.

The roads, from `data/districts/wickwater.json`, at Pip's running speed of 3.45 m/s:

| Road | Length | Running | Foe groups (proposed) |
|---|---|---|---|
| Organ Courtyard to Lantern Market | 43 m | 13 s | none |
| Lantern Market to Bandstand Green | 62 m | 18 s | none |
| Lantern Market to Committee Hall (the stairs) | 70 m | 20 s | none |
| Reed Row to Bandstand Green | 145 m | 42 s | 1 |
| Organ Courtyard to Steam Baths | 185 m | 53 s | 2 |
| **Organ Courtyard to Reed Row (built first)** | 210 m | 61 s | 2 |
| Reed Row to Steam Baths | 237 m | 69 s | 2 |
| Organ Courtyard to Bandstand Green | 308 m | 89 s | 2 |
| Organ Courtyard to Committee Hall | 599 m | 174 s | 4 |

The three short roads through Lantern Market stay safe, so there is always a calm way between the market, the Organ, the bandstand and the hall.

## The look
- **Painted cards** for trees, bushes and reeds, the painted grass and dirt road, and pools, all taken from the land before Wickwater (`prologue_overworld.gd` and its card, ground and water shaders). They replace the low-poly trees within about 35 m of the road. The road keeps its bends and its place in the live town, with no loading.
- **A border of about 20 m at each end** where the town's look fades into the road's, so it doesn't change in one step.
- **The middle of the road is wild.** Lamps and strolling villagers stay near the two ends, which also tells the player where the danger starts.
- Risk: beyond the painted band the player still sees low-poly hills and roofs. Trees close to the road should hide most of them. The first road shows whether that is enough.

## The camera
- Past the border it rises and settles behind Pip, looking the way he is going, at about the height used before Wickwater. It eases round with the road, because these roads bend by 49 to 92 degrees from their straight line and one fixed direction would lose the way ahead.
- The right stick does nothing on the road, and control comes back at the far border. The cards always face the camera, so it is the quick free turning that gives them away, not a slow drift.
- If Pip turns back, the camera stays put until he has gone about 15 m the other way, then swings round once.

## How a fight starts
**Picked 2026-12-25: foes he can see.**
- They wander or doze on and beside the road. If Pip comes close they notice and chase him for a few metres. Touching one starts the fight.
- **Sneak:** creeping gets him past a dozing one, and there is always room to go round.
- **First strike:** a fart as they touch gives Pip the first turn. Being caught from behind gives it to them.
- **They come back** once Pip has been into another district, so a road can be worked for experience. Far stronger than them, he sends them running (already picked, 2026-12-17).
- **No fights** while a race, a chase, a carrying job or a story scene is on. Foes on that road keep away.
- The first one is a lone murk blob that can't be missed, with a few short lines to teach the time gauge.

In the fight itself, the town is frozen and hidden, not unloaded: the battle opens on top of it and closes back to the same step on the road. The backdrops are the three painted marsh clearings we already have, which match the painted road.

## What is at stake
**Picked 2026-12-25: the road is one small journey.**
- Pip's health and fart points and Firefly's light **carry over from fight to fight on a road**, and fill up again on reaching a district. Today every fight starts full, so nothing would be at stake.
- The game **saves by itself as he steps onto a road**. Losing is still a game over back to the last save, and that save is at the gate, so what is lost is the crossing.
- Winning gives experience, pebbles and frozen treats. Running away gives nothing.
- The simulator has Pip able to take about 7 hits; an early fight costs him 1 to 4 and lasts half a minute. So two in a row are felt but rarely lost. This has to be simulated again with health carried over.

One thing to fix first: Pip now reaches Wickwater at level 1, because the marsh has no fights, while the road foes are written for level 3. The first road uses the level 1 foes that already exist, and the later ones climb from there.

## What to reuse
| Piece | Use |
|---|---|
| Battle core (PR 226, on main) | All of it. Add: opening on top of the town, health carried over, foes at the right level |
| Roster, groups and simulator | The level 1 and level 3 murk blobs, bloblings and swirl-eyed frog. The core still uses its own experience and light numbers, so it has to be moved to the roster's |
| Land before Wickwater | The cards, ground, water, sky and camera |
| Existing models | Nothing new to buy: murk blob, frog, and the grim mushrooms for later roads |
| PR 227's four-region land (branch `claude/project-thread-vh5f41`, unmerged) | Only its way of putting Pip back where he stood, which was never tested. The rest is for the land between regions |

## Build stages
No Meshy or RunPod in any of them. Christine's copies stay without fights until the user says otherwise.

1. **First road (MVP), THE-276.** Organ Courtyard to Reed Row, reached from the review list. Two threads that don't share files until the end:
   - *Fights on a road*, Sonnet 5.6 at medium: the fight on top of the town, two foe groups, sneaking and first strike, health carried over, the save at the gate, level 1 foes, the export fix.
   - *The painted road*, Opus 5.6 at medium: the look, the borders and the camera.
   - Measured: frame rate on the PC against today's road, and the wait going into and out of a fight (aim: under a second).
2. **The user plays it.** Is the camera right, does the painted band hold up, is a fight worth having, are there too many? It is also the first play of the battle system, so THE-148 gets its verdict here.
3. **All six long roads**, Sonnet 5.6 at medium: foes that get harder further out, rewards, and the menu's levels and health switched back on.
4. **Make the fights funny**, Opus 5.6 at medium: one fart show with the timed tap from start to finish, then the foe that turns green and is sick (THE-153). The user judges one of each before more are made. THE-152 has to come out of the trash first.
5. **After that:** the Steam Baths fights (THE-149), then the land between regions (THE-145, THE-151), which reuses the way fights start here.

## The polish cap
Since 2026-12-28 the cap stops nothing (`recipes/staged-build.md`, "Enforcement"). What follows is how it stood when this was planned.

`docs/recipes/staged-build.md` allows no new first version while 5 polish issues are open, and 7 are. Stage 1 therefore needs one of these:
- **Three closed.** Five of the seven only wait for the user to play and say yes: mushroom stacking (THE-16), stone skimming (THE-232), the lake (THE-234), skip and easy mode (THE-271) and the light in the bluebells (THE-278). The other two are the cartridge (THE-259) and the headbutting dev log (THE-265).
- **Or the user's waiver in words** for this one piece of work, logged in DECISIONS.

## Asked and picked
1. ~~How fights start~~: picked 2026-12-25, foes he can see.
2. ~~What is at stake~~: picked 2026-12-25, the crossing.
3. ~~When to start~~: picked 2026-12-25, once three polish issues are closed.

Not asked, easy to change once the first road is played: which road is first, how many foes, the camera's height, and which roads stay safe.
