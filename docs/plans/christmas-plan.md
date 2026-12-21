# Christmas plan: Prologue plus all of Wickwater

The run from the evening of 21 Dec to 25 Dec 2026. Order, threads and stop points only: status is on the board. The earlier version of this file (18 to 21 Dec: toolkit, districts, joining) is done and in git history.

**Done when:** the user has played the Prologue and all of Wickwater start to end on the pad, in the Windows build, and said yes; then Christine gets it on 25 Dec (DECISIONS 2026-12-18 and 2026-12-21).

## Where the game stands (checked on main, 21 Dec)
- Wickwater's six districts are joined and walkable, and its main quests run from arrival to the murk push. The story probe passes in full (554 checks) and all six story chapters are in order. PR 380 adds the letter and the reasons that link the quests.
- **The Windows build has no villagers in it.** Both export presets leave out `assets/creatures/*`, a rule from when no screen used them. In the exported game 27 creature and prop files are missing, among them Mistle, Fennick, Firefly, the frogs and the sleeping Organ, and one story run logs 6,400 script errors. The story probe still says PASS there, so nothing has flagged it.
- **The game the user plays is not the game that gets built.** His local copy runs on Forward+; main still says Compatibility. Colours, shaders and the frame rates measured on 21 Dec are all from Forward+.
- The release settings are still the building ones: every region open, debug keys on. The packed game is 737 MB, and `assets/screens/`, mostly old painted screens, is 409 MB of the source.
- Nobody has played the story through by hand since the quests went in. Seven Christmas issues wait on that: THE-162, 202 to 205, 214 and 206.

## Threads
Opus and Sonnet mean 5.6. "Owns" is what no other thread edits while this one runs. Every thread merges small and often, and pulls main before each merge.

### Wave 1: start now (fits beside each other)

| | Thread | Delivers | Model, effort | Owns | Depends on, could clash with |
|---|---|---|---|---|---|
| 1 | **Fix the Windows build for Christine** | A build with every villager in it, that boots at the title, ends Wickwater on the "to be continued" card and has debug keys off for the gift copy. A check that runs the story from the packed game and fails on any missing file or script error. Old painted screens the game never opens are left out. Later regions stay shut. | Opus, medium | `export_presets.cfg`, `release.json`, `tools/build/`, `scripts/release.gd` | Nothing. Run first: every later play session uses its build |
| 2 | **Make Forward+ match your chosen look** | Forward+ set in main, every custom shader checked in both renderers with side-by-side pictures, colours brought back to the look the user picked, and a safe fallback for weak graphics cards | Opus, medium | `project.godot` rendering settings (changed through Godot), shaders, `scripts/feel/` | Merge before thread 1 cuts a gift build. Needs the user's eye on one sheet |
| 3 | **Hunt bugs with automatic playthroughs** | A player bot that walks the real route from the title to the end card, with no jumping between spots, saves and loads at each chapter, and reports stuck spots, script errors and dead ends. Fixes what it finds | Opus, medium | `tests/`, probe scripts, walk and collision fixes in `scripts/district_3d.gd` | PR 380 merged first. The steep slope at (17, 136) by Organ Courtyard already has its own thread, so leave that one alone. Thread 5 also touches the district builder: this thread has priority |
| 4 | **Bring Lantern Lake to life** (skimming on the shore already started) | Stone skimming played on the lake itself, its polish list, and real crowd and water sounds in place of the made-up ones (CC0 only). Clears two polish-due issues (THE-232, THE-234) | Opus, medium | `scripts/minigames/`, `data/minigames/`, crowd audio | None |

### Wave 2: start as wave 1 threads finish

| | Thread | Delivers | Model, effort | Owns | Depends on, could clash with |
|---|---|---|---|---|---|
| 5 | **Make the festival and finale a showpiece** | The three big moments (festival lights, visitors arriving, murk push) with proper camera moves, light, music and timing, the road lamps lighting up at the end, and the barrow race's rivals and markers | Opus, medium; high if the first pass falls flat | `lines/cutscenes.txt`, cinematic scripts, barrow race | PR 380 and thread 2. The barrow push animation already has its own thread; build on it once it is in main. Painted shots need RunPod credit |
| 6 | **Fix the play session list** | Everything from the user's notes and the crash logs, must-fix first. One thread, reopened after each session (THE-169) | Opus, medium | Whatever the list names; it asks the owning thread first | The user has played |
| 7 | **Build Tidesend in 3D** | Region 2 walkable end to end from its board plan, with its own look, villagers and gates, then a recipe for the next region | Opus, medium | `tidesend` data, hand and scene files | Thread 1's gate, so it stays out of the gift. Changes to the shared district builder go in as small separate merges |
| 8 | **Start the general's boss fight** | The battle system finished off its handover list, then the general's three phases playable in the battle lab, with the helpers arriving in phase 2 | Opus, medium | `scripts/combat/`, `data/battle/`, `scenes/combat/` | None in the game itself. The user tries the current fight first if he can: nobody has judged it |

### Wave 3: long jobs that carry on past Christmas

| | Thread | Delivers | Model, effort | Owns | Depends on |
|---|---|---|---|---|---|
| 9 | **Build Tendwell in 3D** | Region 3, from thread 7's recipe | Opus, medium | `tendwell` files | Thread 7 |
| 10 | **Move the bandstand games into the world** | Keep the band awake and the frog choir played at the real bandstand (`minigames-3d.md`) | Opus, medium | `scripts/minigames/` | Thread 4 |
| 11 | **Build Lowmere and place the general** | Region 4 and the fight in its real place | Opus, medium | `lowmere` files | Threads 8 and 9 |
| 12 | **Tidy the board** | Finished and dead issues closed or moved out of the Christmas milestone | Sonnet, medium | Linear | Any time. Closing issues needs the user's yes on the list |

Run three or four at once. If something has to give, threads 1, 2, 3, 5 and 6 are Christmas; the rest can stop at any point.

## Day by day
- **Mon 21, night:** wave 1 runs. The user answers PR 380.
- **Tue 22:** first play session, in thread 1's Windows build: the Prologue (THE-162), then as far into Wickwater as is fun. Threads 5 and 6 start; 7 and 8 as slots open.
- **Wed 23:** full play from title to end card (THE-168). By the evening, new Christmas features stop, and thread 1 cuts a `christmas` branch. From then on only fixes go into it, while the long jobs keep merging to main.
- **Thu 24:** fixes in the morning, nothing new after noon. Then the final build is played on Christine's machine (THE-170).
- **Fri 25:** the user's yes, and she gets it (THE-171).

## Hopping accounts
One account at a time. The free reset on each must be used by 24 Dec, 23:59 Pacific, which is 07:59 on the 25th in London; double usage runs to 3 Jan, 4 pm Pacific. A reset is worth most when the account is nearly empty, so use it then. Launch-page terms, read 21 Dec.
- Good places to hop: after wave 1 has merged, after the Tuesday fix list, and after the `christmas` branch is cut. Not in the middle of Thursday's final test.
- Before a hop, say "swapping". Each thread pushes, merges what it can and finishes its baton (`docs/planning.md`, "Handover and wind-down").
- On the next account, start with `/pickup`, then carry on from the first unfinished thread above. All three accounts need rules block v2026-12-21 pasted in.

## Only the user can do
1. Answer PR 380, so threads 3 and 5 build on the real story.
2. Play: once on Tuesday, all the way through on Wednesday, one list of notes each time.
3. Look at the Forward+ picture sheet.
4. Top up RunPod (THE-14) if the painted models should survive: $2.61 left at $0.01 an hour lasts until about 30 Dec, and painting anything shortens that.
5. Try the build on Christine's machine early, ideally Tuesday. The board's target laptop, assumed here to be hers, probably has integrated graphics (THE-206), and every real frame rate so far is from the user's PC.

## What to cut first
1. Threads 7 to 12: none of them is in the gift.
2. The barrow race's rivals and polish; the plain timed race works.
3. Painted shots in the cinematics; the live 3D versions stay.
4. Minigames that misbehave: take the creature out of `data/minigames/spots.json`.
5. Never cut: the opening fakeout, the main quest to the murk push, the "to be continued" card, the user's own play-through, the test on Christine's machine.

## Polish cap
Four `polish-due` issues are open (THE-227, 232, 234, 236) and the cap is five. Thread 4 clears two and the user's look at the ground cover clears THE-227, so threads 7 and 8 fit without a waiver if those go first.
