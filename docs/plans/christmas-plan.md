# Christmas plan: Prologue plus all of Wickwater

The run from the evening of 21 Dec to 25 Dec 2026. Order, threads and stop points only: status is on the board, and the newest roll-up for taking this over cold is the latest project update on the Linear project "Pip FF7" (`/pickup` reads it first). The earlier version of this file (18 to 21 Dec: toolkit, districts, joining) is done and in git history.

**Done when:** the user has played the Prologue and all of Wickwater start to end on the pad, in the Windows build, and said yes; then Christine gets it on 25 Dec (DECISIONS 2026-12-18 and 2026-12-21).

**The goal, in the user's words (21 Dec):** "I really want to get this thing published as fakeout, prologue and ch1. If we have time after that, then we'll keep going. Big thing is, I'm looking for polish." Chapter 1 is Wickwater. So polish on those three comes before any new content, and the later regions wait.

**What polish means here.** Judge every change by whether Christine would notice it in play, in this order:
1. Nothing breaks the spell: no stuck spots, missing models, debug labels, placeholder words or sudden silence.
2. The big moments land: the fakeout, first sight of Wickwater, the festival, the murk push, the end card.
3. The world feels alive between them: light, movement, sound, villagers with something to say.
4. Every press feels good: walking, talking, farting, menus, minigames.

## Landing: Thursday 24 Dec, every account
How all three accounts get their last work into Christine's copy. The live queue and who is merging are on THE-170, not here. There are no clock times (DECISIONS, 2026-12-24): the cut comes when the user says so.

| When | What |
|---|---|
| Now | **Finish what is started**; start only what the user asks for. Each account comments on THE-170: every unmerged piece (branch or PR, what it is, its class from the list below, how far it is), or "nothing left" |
| When a piece is ready | Merge it in the order below, one at a time. A piece that isn't ready doesn't hold up one that is |
| The user says "cut" | Nobody merges anything until GitHub's Tests and Builds have both finished on main's last commit (about 5 and 10 minutes; a run on main that has started always finishes) |
| Both green | m35, and only m35, cuts the `christmas` branch |
| After the cut | Main is open again, but nothing on it reaches the gift. Only fixes for things that spoil the gift go to `christmas`, through m35 |

**The order.** What an update can't fix later goes first; what can arrive later goes last.
1. **Main green.** If Tests or Builds is red on main, that is fixed before anything else merges.
2. **What an update can never change:** project settings, input keys, the autoloads (`updater.gd`, `screen_changer.gd`, `weather.gd`, `ui/game_menu.gd`) (`recipes/updates.md`).
3. **Fixes** to anything that stops, sticks or crashes, and anything that changes saves.
4. **Shared scripts** other work sits on: dialogue, menus, `district_3d.gd`, `story3d.gd`, minigames.
5. **Words, sounds, pictures, models.**
6. **Tools and docs** the game doesn't load: any time before the user says "cut", they hold nobody up.

**Merging, one at a time.**
- Comment `Merging #<PR> (<account>)` on THE-170, unless someone else's is still open. Then merge `origin/main` into the branch, import, probe what changed, squash-merge, and edit the comment to `Merged #<PR>`. A `Merging` older than 30 minutes has lapsed.
- After merging main in, check `data/review/` for two items with the same number: git joins them without a conflict.
- Leave THE-170 and THE-171 out of PR titles and bodies: Linear closes a card when a PR naming it merges.
- Didn't make it: push the branch, open a draft PR that says why, and put it on THE-170 as "after Christmas".

**The gift, once the branch is cut** (steps in THE-170's checklist and THE-300's handoff):
1. Build on the user's PC from `christmas` with `tools/build/build.bat`. Only that PC has the private music and film.
2. The whole `builds/windows-gift/` folder goes to her, with `christine.ogv` and the other private files beside the .exe.
3. The user and Christine play on the user's laptop first and move to hers a couple of days later (DECISIONS, 2026-12-24), so
   the game is tried on her laptop (an AMD chip nobody could test) before it is installed there.
4. Her run goes with her: copy her save folder across rather than clearing it. Every copy of the game on one PC, the
   project included, shares `%APPDATA%\Godot\app_userdata\Pip FF7\`, so on the user's laptop hers needs a folder of its
   own (`recipes/delivery.md`, "Try a build without touching the real saves").
5. `python tools/build/update.py given` for that exact copy, and keep `builds/gift-base/`. Without it she can never get an update.

## Where the game stands (checked on main, 21 Dec)
- Wickwater's six districts are joined and walkable, and its main quests run from arrival to the murk push. The story probe passes in full (554 checks) and all six story chapters are in order. PR 380 (merged) adds the letter and the reasons that link the quests.
- **The Windows build has no villagers in it.** Both export presets leave out `assets/creatures/*`, a rule from when no screen used them. In the exported game 27 creature and prop files are missing, among them Mistle, Fennick, Firefly, the frogs and the sleeping Organ, and one story run logs 6,400 script errors. The story probe still says PASS there, so nothing has flagged it.
- **The game the user plays is not the game that gets built.** His local copy runs on Forward+; main still says Compatibility. Colours, shaders and the frame rates measured on 21 Dec are all from Forward+.
- The release settings are still the building ones: every region open, debug keys on. The packed game is 737 MB, and `assets/screens/`, mostly old painted screens, is 409 MB of the source.
- Nobody has played the story through by hand since the quests went in. Seven Christmas issues wait on that: THE-162, 202 to 205, 214 and 206.

## Threads
Opus and Sonnet mean 5.6. The model picks below predate the 22 Dec rule: for a thread not yet started, pick again from `docs/planning.md`, "Models and effort". "Owns" is what no other thread edits while this one runs. Every thread merges small and often, and pulls main before each merge.

### Wave 1: start now (fits beside each other)

| | Thread | Delivers | Model, effort | Owns | Depends on, could clash with |
|---|---|---|---|---|---|
| 1 | **Fix the Windows build for Christine** (THE-238) | A build with every villager in it, that boots at the title, ends Wickwater on the "to be continued" card and has debug keys off for the gift copy. A check that runs the story from the packed game and fails on any missing file or script error. Old painted screens the game never opens are left out. Later regions stay shut. | Opus, medium | `export_presets.cfg`, `release.json`, `tools/build/`, `scripts/release.gd` | Nothing. Run first: every later play session uses its build |
| 2 | **Make Forward+ match your chosen look** (THE-240) | Forward+ set in main, every custom shader checked in both renderers with side-by-side pictures, colours brought back to the look the user picked, and a safe fallback for weak graphics cards | Opus, medium | `project.godot` rendering settings (changed through Godot), shaders, `scripts/feel/` | Merge before thread 1 cuts a gift build. Needs the user's eye on one sheet |
| 3 | **Hunt bugs with automatic playthroughs** (THE-239) | A player bot that walks the real route from the title to the end card, with no jumping between spots, saves and loads at each chapter, and reports stuck spots, script errors and dead ends. Fixes what it finds | Opus, medium | `tests/`, probe scripts, walk and collision fixes in `scripts/district_3d.gd` | PR 380 merged first. The steep slope at (17, 136) by Organ Courtyard already has its own thread, so leave that one alone. Thread 5 also touches the district builder: this thread has priority |
| 4 | **Bring Lantern Lake to life** (skimming on the shore already started) | Stone skimming played on the lake itself, its polish list, and real crowd and water sounds in place of the made-up ones (CC0 only). Clears two polish-due issues (THE-232, THE-234) | Opus, medium | `scripts/minigames/`, `data/minigames/`, crowd audio | None |

### Also running since the evening of 21 Dec

| | Thread | Delivers | Model, effort | Owns | Depends on, could clash with |
|---|---|---|---|---|---|
| 5 | **Polish the fakeout and prologue** (THE-241) | The first minutes, from the fake old game to Wickwater's gate, at gift quality | Opus, medium | `scripts/fakeout/`, the marsh and Prologue overworld scenes, `lines/prologue_map.txt` | Thread 2 sets the look; use its result, don't retune shared shaders here |

**The standing critic** (Opus, medium, with Sonnet helpers for the bulk of the screenshots; the user's yes, 21 Dec) judges and never builds. It plays the same route through the fakeout, Prologue and Wickwater each time, first when thread 2 has merged and then after each batch of fixes, and gives the user the five flattest moments with a fix for each. If its account runs out, start one on the next account.

### Wave 2: Wickwater polish, as wave 1 threads finish

| | Thread | Delivers | Model, effort | Owns | Depends on, could clash with |
|---|---|---|---|---|---|
| 6 | **Make the festival and finale a showpiece** | The three big moments (festival lights, visitors arriving, murk push) with proper camera moves, light, music and timing, the road lamps lighting up at the end, and the barrow race's rivals and markers | Opus, medium; high if the first pass falls flat | `lines/cutscenes.txt`, cinematic scripts, barrow race | Thread 2. The barrow push animation has its own thread; build on it once it is in main. Painted shots need RunPod credit |
| 7 | **Make Wickwater amaze at first sight** | A staged reveal as Pip comes through the gate, one memorable sight in each of the six districts, and small life in between (lanterns, steam, water, creatures busy with something) | Opus, medium | `tools/district3d/wickwater_hand.json`, `data/districts/`, district dressing | Threads 2 and 3. Keeps within the frame rates in `quality-presets.md`. Start with one district, show the user, then do the rest |
| 8 | **Make every press feel good** | One pass over what Christine touches: talking, menus, quest messages, map, saving, fart and footstep sounds, music fades, pad and keyboard prompts. Placeholder text and floating debug name tags gone | Opus, medium | UI scenes and scripts, `scripts/feel/` once thread 2 is done with it, sound effects | Thread 2. Thread 4 owns crowd and water sounds |
| 9 | **Fix the play session list** | Everything from the user's notes and the crash logs, must-fix first. One thread, reopened after each session (THE-169) | Opus, medium | Whatever the list names; it asks the owning thread first | The user has played |

### Later: only once the gift is ready

| | Thread | Model, effort | Depends on |
|---|---|---|---|
| 10 | **Tidy the board**: finished and dead issues closed or moved out of the Christmas milestone | Sonnet, medium | Any time. Closing issues needs the user's yes on the list |
| 11 | **Move the bandstand games into the world** (`minigames-3d.md`) | Opus, medium | Thread 4 |
| 12 | **Build Tidesend in 3D**, then Tendwell from its recipe, then Lowmere with the general. On hold at the user's word, 21 Dec | Opus, medium | The gift is delivered, or the user says there is time |
| 13 | **Start the general's boss fight**: the battle system, then the general in the battle lab. Paused at the user's word, 21 Dec, and put at the back of the queue on 29 Dec (DECISIONS): don't start it without their word. When it does start, pick up from its baton | Opus, medium | The fakeout, Prologue and chapter 1 are done |

Run three or four at once. As a wave 1 thread finishes, its slot goes to 6, then 7, then 8.

## Day by day
- **Mon 21, night:** wave 1 and the fakeout and prologue polish run.
- **Tue 22:** first play session, in thread 1's Windows build: the Prologue (THE-162), then as far into Wickwater as is fun, noting anything that feels flat as well as anything broken. Threads 6 to 9 start as slots open.
- **Wed 23:** full play from title to end card (THE-168). The cut moved to Thursday evening (DECISIONS, 2026-12-23).
- **Thu 24:** see "Landing" above. Then the final build is played on Christine's machine (THE-170).
- **Fri 25:** the user's yes, and she gets it (THE-171).

## Hopping accounts
One account at a time. The free reset on each must be used by 24 Dec, 23:59 Pacific, which is 07:59 on the 25th in London; double usage runs to 3 Jan, 4 pm Pacific. A reset is worth most when the account is nearly empty, so use it then. Launch-page terms, read 21 Dec.
- Good places to hop: after wave 1 has merged, after the Tuesday fix list, and after the `christmas` branch is cut. Not in the middle of Thursday's final test.
- Before a hop, say "swapping". Each thread pushes, merges what it can and finishes its baton (`docs/planning.md`, "Handover and wind-down").
- On the next account, start with `/pickup`, then carry on from the first unfinished thread above. All three accounts need rules block v2026-12-21b pasted in.
- Keep two unmerged branches: `claude/project-thread-kocazc` (the boss fight's findings) and `claude/project-thread-vh5f41` (the only copy of the after-Christmas overworld, THE-145).

## Only the user can do
1. Say what "amaze" looks like when a first result is shown: thread 7's first district and thread 6's first cinematic set the bar for the rest.
2. Play: once on Tuesday, all the way through on Wednesday, one list of notes each time.
3. Look at the Forward+ picture sheet.
4. Top up RunPod (THE-14) if the painted models should survive: $2.61 left at $0.01 an hour lasts until about 30 Dec, and painting anything shortens that.
5. Try the build on Christine's machine early, ideally Tuesday. The board's target laptop, assumed here to be hers, probably has integrated graphics (THE-206), and every real frame rate so far is from the user's PC.

## What to cut first
1. Threads 10 to 13: none of them is in the gift.
2. The barrow race's rivals and polish; the plain timed race works.
3. Painted shots in the cinematics; the live 3D versions stay.
4. Minigames that misbehave: take the creature out of `data/minigames/spots.json`.
5. Never cut: the opening fakeout, the main quest to the murk push, the "to be continued" card, the user's own play-through, the test on Christine's machine.

## Polish cap
Four `polish-due` issues were open on 21 Dec (THE-227, 232, 234, 236) and the cap is five. This plan is mostly polish, so the count should fall: thread 4 clears two, and the user's look at the ground cover clears THE-227.
