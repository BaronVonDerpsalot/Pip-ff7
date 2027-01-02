# Recipe: build a part of the game, from empty map to finished

The layer above the other recipes: what a part holds, the order to build it in, and where each piece's own recipe is.
Drawn on 2026-12-26 from what Wickwater turned out to be, for part 2 (Tidesend) first. "Part", "chapter" and "region"
mean the same thing here: one town, its people and its stretch of the story.

**Shown** means the repo or `DECISIONS.md` has it. **Suggested** means it is this page's advice, for the user to overrule.
The order below is suggested as a whole: Wickwater was not built in it, and "Sooner next time" says what that cost.
Steps 3 to 6 were rewritten on 2026-12-28 from how The Divide, Tidesend's first district, was really made. The user hasn't yet
called The Divide ready to copy, so correct them again when he does ("Waiting on the user's verdict", at the end).

**Picking this up from another account?** Run `/pickup`, then read the newest project update on Linear: it says where Tidesend is up to and
what is next, because status never goes in a file. The parts of Tidesend that exist are the rows in `data/town_maps/joins.json`, and
`scenes/grey/tidesend.tscn` plays them (`district-joins.md`). Agreed story: `../plans/divide-story.md`, `../plans/pilot-mentor.md`.
Agreed side quests, shops, gear and fights, with their build order: `../plans/side-quests.md`.

## What a part holds
The user, 2026-12-26: part 2 is "essentially more of the same, but with visual prop and NPC differences, more mini games,
more quests, a new set of bosses". Counts are Wickwater's on that day: a guide to size, not a quota.

| Piece | Wickwater has | Recipe |
|---|---|---|
| Districts | 6, with 57 squares | `region-specs.md`, `scene-builder-3d.md` |
| A look for each district, and a landmark | 6 looks; 5 made landmarks | `../plans/region-looks.md`, `../plans/district-looks.md`, `landmarks.md` |
| Landscape of its own | hills, ponds, Lantern Lake, meadows between the squares | step 3; `town-land.md`, `town-map.md`, `village-water.md` |
| Roads between the districts | streets and paths, all safe. From The Divide on, most roads have monsters | step 6; `district-joins.md`, `road-fights.md` |
| Shops | one sash on one stall. Tidesend has a travelling cart, and specialist stalls (`gear.md`) | `posy-shop.md`, `../plans/side-quests.md` |
| Houses and props of its own | one shared set of houses | a kit made by script, no credits: `plank-kit.md`; bought models: `house-models.md`, `new-models.md` |
| Story chapters | 8 | `story-weaving.md`, `story-spine.md` |
| Quests | 8 main, 10 side | `quests.md` |
| Logic that holds in any order: lists, days, conditions, a player who wanders | from Tidesend on | required: step 7, `tidesend-days.md` |
| Named villagers | about 20, plus the crowd | `npc-look.md`, `npc-routines.md`, `story-3d.md` |
| Minigames | 11 hosts | `minigame-spots.md`, `minigames-3d.md` |
| Rooms to walk into | 11, each with a lost thing | `rooms.md` |
| Cinematics | one a district, plus the story's turns | `cinematics-3d.md`, `cinematic-polish.md` |
| A finale that uses what the quests taught | the festival, the visitors, the murk | `story-weaving.md`, `murk-fight.md` |
| Bosses | none: fights are switched off (`fights` in `lines/menu.cfg`) | none yet, see step 8 |
| Music, place sounds, voices | a track a district, and a shared pool. The Divide's song reacts to the story, and its race has its own | `music.md`, `../plans/stems.md`, `place-sounds.md`, `babble-voices.md` (a new character's voice), `sound-mix.md` (who may speak over what) |
| Light through the day | morning to golden, then the story's own hours | `story-spine.md`, `night-look.md` |
| Pip and Firefly chatting as they walk: about the place, what stands in it, and every story event | about 900, in bubbles | `npc-routines.md`, "Chat on the road" |
| Small life and jokes | wildlife, weather, bins, signs, things to poke | `wildlife.md`, `rain-shower.md`, `bins.md`, `surprises.md` |
| Map, glossary, photo captions | its own entries in each | `map.md`, `glossary.md`, `photo-and-stats.md` |

Tidesend adds two things Wickwater didn't have. Whether later parts get their own is the user's call each time:
- **Somebody to come home to.** Tad Fairweather is on the main path every day, with supper and a bed (`../plans/pilot-mentor.md`).
- **Days.** The main quests are dealt out over seven days, and a day ends when Pip goes home to bed, never on a clock.

## The order
Each step ends at something the user can see or play. Don't start the next before its **gate** passes, except where it
says steps can overlap. Anything over one session inside a step is still cut into MVP, test, polish (`staged-build.md`).

### 1. Agree what it is
- **Before starting a new district or region, or as soon as the user calls The Divide ready to copy:** remind him of THE-475
  (building one from a single sentence, with three stops). A reminder only: the test doesn't start without his yes.
- The user's yes to start, and the part's milestone made active, with its "Done when" rewritten for 3D (`CLAUDE.md`, "The board").
- Count open `polish-due` cards. Past the cap, still build, and tell the user the number in one line (`staged-build.md`, "Enforcement").
  One finished district opened eight (The Divide, by 28 Dec), so plan when they get cleared.
- Read what is settled: `grep -n <region> docs/DECISIONS.md | cut -c1-600`, its section in `../plans/region-looks.md`, its beats
  in `docs/story/story-all.md`, and any plan that names it.
- Put the design calls ("Open for the user", below) to the user in one go.
- **Gate:** the calls are in `DECISIONS.md`.

### 2. The story on one page
- The part's six beats: arrive, learn, prepare, turn, cost, finale (`story-weaving.md`, sections 1 to 3).
- Every quest gets one line: its giver, its one job, where it goes, what it pays. Start from `../plans/main-quest-chain.md`.
- Side quests get a line each in their own district's story page (step 5), not here, unless one crosses the whole part.
- Every minigame gets one line too: who hosts it, and why Pip would play it.
- If the part has days, say which main quests fall on which, and check no quest needs a place that opens later.
- Say what the last part leaves open for this one, and what this one plants for the next.
- **Gate:** the user reads the page and says yes. No dialogue is written yet.

### 3. Draw the first district from above
- Pick the one Pip arrives in. Draw it on the town map tool (`town-map.md`), from two or three rough drafts by an agent, never an
  empty page. The user picks one, then pushes it about. The old map board stays as the story notebook (`region-specs.md`).
- **Every district gets a shape of its own:** a horseshoe, a canal, switchbacks. Wickwater's look alike because each is a square
  with its roads spread evenly round it. First thoughts for the rest of Tidesend: `../plans/town-map-tool.md`, "Skeletons".
- **Landscape before houses** (the user, 2026-12-28: "we need more than just houses. Natural landscape needs to be worked into a map"). Give
  each district a few natural features, picked to suit it: ponds, an estuary, creeks, rock formations, cliffs, caves. Lay them out first and let
  the streets bend round them. Suggested: each one gives Pip a reason to go there, such as a view, a short cut, somebody to meet or something hidden.
  - The ground code can do all of these since The Divide got its cliff, cave, waterfall, ponds and estuary: `town-land.md`.
  - The map tool draws water, mud, creeks and smooth high ground. Ponds, streams and cliffs are written into the map file by a script for now.
- Every shape holds a lap, whether or not it will ever have a race (`town-map.md`, "Every district holds a lap"). Firm for
  Tidesend, the default for later parts.
- Anything that changes the ground, such as the tide, is drawn in from the start.
- **Gate:** the user likes the map, and `tools/town_map/lap.py` passes.

### 4. Walk it in plain grey
- Bake the map and walk it (`town-map.md`, "Walk round it"), with real physics (`TownWalker`), so paths can cross over and under.
- The landscape is in from this step, in grey too: it decides the walks, the views and where the camera can go.
- Put a marker where each quest stop goes and measure the walks between them. Move the stop, not the district.
- Try it on the phone now, as a small app of just that district (`delivery.md`, "One scene as a small app"). After that, phone builds are
  made at milestones or when the user asks, never after every job (`../planning.md`, "Phone builds"). Trying it early is how the turning tide was caught stopping the phone dead, before any people or quests were in.
- **Gate:** `--check` passes, and the user has walked it on the PC and the phone.

### 5. Finish that district, as the one the rest copy
"Finish" and "ready to copy" mean that the things the rest will share are solid: joins, people, quests, speed on the phone.
They don't close the district. It stays open for more side quests, story and places such as a cave or a cliff, added once the
rest of the town gives a feel for the room there is (the user, 2026-12-29, DECISIONS).

Everything in it, to the standard Christine would get. The order The Divide took, each piece its own thread:
1. **Houses and props:** the kit, then the budget. For Tidesend's phone copy, the busiest view stays near 2 million triangles. People cost more than
   buildings there (`plank-kit.md`, "What a phone takes").
2. **The district's own story page:** who lives here and what they want, the quest, the minigame, the homes, the landmark. The user
   marks it up as a Claude Doc. Copy the shape of `../plans/divide-story.md`. **No dialogue until he says yes to it.**
   It also answers the ten questions below, a line each ("Ten questions for every district").
3. **The look, landscape included, and one landmark** seen from everywhere (`tidesend-look.md`). Freeing The Divide's changes the skyline.
4. **The lines**, and what people wear. The user reads them before they go in.
   Somebody on the main path isn't seen, and gives nothing away, before their moment in the story: their place is shut until then, and their
   talk comes out one new thing a visit (`divide-quest.md`, "Tad's talk comes with the story").
   **Pip and Firefly's chats are part of these lines** (the user, 2027-01-02, DECISIONS): 20 to 40 about the place and its things, and one for each story event: every main
   step and every side quest (`npc-routines.md`, "Chat on the road"). A place still without its story gets the ones about its looks, and the rest with the quest.
5. **The people** (`town-folk.md`). Doors that don't open still answer a knock.
6. **The minigame or race, and the quest** (`kart.md`, `divide-quest.md`).
   **Then its side quests**, which belong to the district like its houses do (see "Side quests" below).
7. **The song**, reacting to what the quest does (`../plans/stems.md`).
- Anything to buy for the whole part is costed from this district, with a yes before spending (`CLAUDE.md`, "Money").
- **Before it is signed off:** `tools/districts/district.py <id>` says that Pip and Firefly chat about it and that story events set their chats off. In the playthrough, hear at
  least one come up straight after something has happened.
- **Gate:** the user has played it start to end and says it is ready to copy, and its polish cards are closed or put off by him.

#### Ten questions for every district
Agreed by the user on 2027-01-02 ("these are all great. Add them all"), from the next district after Bell Tower Quay on. Each gets one line on the district's story page,
settled before anything is built. "None, because..." is a fine answer. The examples are only examples.

| | Question | Example |
|---|---|---|
| A | **The first 30 seconds:** what does she see, hear and want to run to as she walks in? | planned here, not left to step 10 |
| B | **Its mood in the week:** loud, sad, silly or calm? Is it different from the districts either side? | the Sunken Quarter, quiet and with no jokes for a while |
| C | **Before and after:** what one change does Pip make that shows from anywhere, and stays? | the Quay's houses stand up straight |
| D | **The local custom:** what one odd rule does everybody live by? It gives the villagers their jokes | the Quay: nobody admits it leans |
| E | **Firefly's moment:** which small scene is hers? | Tad and the new friends mustn't crowd her out |
| F | **Its trick, used again:** where does the thing you only do here come back, once, and in the finale if it can? | climbing, digging, sneaking |
| G | **Somebody turns up elsewhere:** who, and in which district? | Bix |
| H | **A reason to go back:** what does she see early and reach later, or who has news after the next main quest? | the Sunken Quarter, walked past for days before the bell opens it |
| I | **Something to bring home:** what goes in Pip's corner at Tad's? By the goodbye on Day 7 the whole week is there | one object a district |
| J | **Help if she's stuck:** how does the new trick get easier, and does it work on pad, keyboard and touch? | easy mode, `minigames-3d.md` |

**And a second visit:** Christine talks to everyone, so everybody with a name has something new to say the second time (suggested: that is the minimum).

#### Every house matters, at three volumes
From The Divide on; the old game stays as it is. The user's idea (2026-12-29): with few houses, a lot of them can have somebody or
something interesting attached. The volumes and rules are the coordinator's, agreed by the user (DECISIONS).
- **Most houses, one small secret:** a voice, a smell, a goose. Ten seconds, asking nothing of him. Written as the district is dressed.
- **Some, a thread to pull:** something changes over several visits.
- **A handful, a proper story:** he gets inside, there's a side quest, and it stays different afterwards.
- The threads and stories go in after the whole town is laid out, when the gaps are known.
- **No markers on the small ones**, so finding them feels like being nosy.
- **Houses know about each other**, and remember what Pip did, farts on doorsteps included.
- The district's story page (piece 2) says which houses are which.

#### Side quests
The user, 2026-12-28, wants a lot more of these, "RDR2 style (ie someone calling for help from the side of the road)", and named three things
missing: a reason to do them, givers who look different from everybody else, and a way to hold and track several. The rest here is suggested.
- **Leave places for them on the map** (step 3): a spot beside a road or a piece of landscape where somebody could be in trouble.
- **Pip comes across them.** He hears or sees the trouble before any mark shows, and walking past is fine.
- **Small:** one job, close by, a few minutes. A mix of quick ones that end on the spot and a few that go in the log.
- **Each pays in something Pip can use or show**, besides pebbles, and somebody remembers it afterwards.
- **Three shared pieces**, built once for every district. The board says which are done.
  - Spending: Posy's cart is the first shop, and the way to add another (`posy-shop.md`). Wickwater's only thing for sale is a sash.
  - Givers: they call out to Pip before he sees them. Posy does, and `sound-mix.md` has how (`CALL`).
  - Tracking: the log lists every live quest and any one can be followed (`quests.md`). A town's quest shows once it has started (The Divide's
    is `divide_gate`, `divide-quest.md`). People in trouble: `in-trouble.md`. Gear and levels: `gear.md`, `levels.md`.
  - The agreed plan for all three: `../plans/side-quests.md` (THE-379).

### 6. The rest of the town, grey and joined up
The order from here (the coordinator's reading of the same line): one play-through of the first district by the user, then all
the other districts in grey and joined up, then the main story roughly from start to end, then the extras wherever there's room.

- Draw and walk the other districts (steps 3 and 4), all of them grey before any more are dressed, so the walks across town are known.
- **Join each district to the last as it is drawn** (`district-joins.md`): an exit on opposite sides, a row in `joins.json`, and Pip walks through a pass between
  them with no loading screen. Put the exits on the map with that in mind in step 3. Never copy a town's script.
- **A road with fights is a map of its own** between two districts, with three clearings for foes (`district-joins.md`,
  "A road with fights on it"; `road-fights.md`). Its shape gets drafts and landscape like a district's. The road in from Wickwater stays safe.
  The user kept the Strand road's length (about 48 s at a run) on 29 Dec; other roads vary, some much longer
  (`DECISIONS.md`). Dress the way between the fights before the clearings (30 Dec, `road-dressing.md`).
- Wire it into the game while it is mostly empty: the road in from the last part and the flag it sets, the way out, the map and
  district names, and `release.json`.
- What a district remembers goes in the player's save from the start, under its own key in `GameState.towns` (`district-joins.md`, "Saving").
- Make a Windows build with it in, and run it.
- **Gate:** the built game goes from the last part, across every district, and back from a save, and the user has run about in it.

### 7. The story, start to end, plain
- Chapters in `lines/story.txt`, every main quest working, the finale and any boss as a rough stand-in. Text and standing
  about is fine; a missing step is not. Steps 7 and 9 can run side by side, in different files.
- A quest is not finished without its marks, trail and map entry (`quests.md`, "Making a quest easy to spot"), and a line from
  whoever Pip just helped saying who is next (`story-spine.md`).
- Teach the playthrough bot the part, playing it well and badly on purpose (`playthrough-bot.md`).
- **Its logic is checked, in every section** (the user, 2027-01-02, DECISIONS; `tidesend-days.md`): `tools/districts/district.py <id>` has nothing missing,
  its day is in `lines/days.txt`, `tools/conditions/check.py` finds no condition that can't come true, and the player who wanders
  (`run_tests.py --probes wander-1 wander-2 wander-day`) finishes the story with it in.
- **It keeps the world's rules** (`world-rules.md`, "A new district"): `tools/world_rules/check.py` and the `world-rules` probe pass with it in.
- **Gate:** the bot finishes it from the last part's save, those checks pass, and the user has played it through once.

### 8. The set pieces
- Minigames, bosses and any side quest that crosses districts, each as its own staged build. Minigames are 3D from the start.
- **The first boss is built properly before anyone writes a boss recipe**, and that recipe is then written from it (the user agreed,
  2026-12-26). Until then: `../plans/battle-design.md`, `../plans/battle-roster.md` and `battle-data.md`. The first fights
  he can walk into are on the road out of The Divide (`road-fights.md`). He judged those good on 28 Dec.

### 9. Dress the other districts
- One district at a time in the order of step 5, starting with its story page. What the kit, look and people recipes already do should come
  out by itself; what a district adds is its shape, landmark, people and quest. Shared files are the clashes: one thread at a time in each.
- **Same kit, its own style.** Ordinary buildings come from The Divide's kit, changed for each district so it feels different but plainly
  related: its own paint, trims, roofs and a few shapes nobody else has (the user, 2027-01-01, DECISIONS). Made by script in `tools/plank_kit/`,
  so it costs no credits. Meshy is for what the kit can't make: the landmark and the odd things.
- **Meshy models start from a picture made in Meshy**, asked for in the usual Ghibli wording (`new-models.md`, "The steps").
- **How many at once** (the user, 2027-01-02, DECISIONS). For now he plays each district and reads its lines before the next one starts, because mistakes copy. He expects that to
  pay less each time as the lessons go into this page, and to play several new ones together later. Suggested test for when: two districts running come back with notes only about
  themselves, and nothing the next one would have repeated. Then build two at a time, then three. One with a big new trick (the insult game, the Sunken Quarter) still goes alone.
- **Gate:** each district is seen by the user as it lands, until the line above says otherwise.

### 10. The big moments
- Staging, camera and music for the arrival, the turn, the finale and one scene a district, on top of a story that already
  works (`cinematics-3d.md`). The finale has people Pip helped in it.

### 11. The life in between
- More for villagers to say on a second and third visit, routines and jobs, wildlife, weather, bins, signs, things to poke,
  lost things, glossary and photo captions. This is the step to fill with whatever turns up.
- The houses' threads go here (step 5, "Every house matters").

### 12. Try to break it
- In this order, since each makes the next cheaper: the bot, the visual sweep (`visual-sweep.md`), a read of every line by
  somebody who doesn't know the lore, loading and size (`loading.md`), then the critic (`game-critic.md`).
- **Gate:** nothing stops, sticks or crashes, in the built game as well as the editor.

### 13. Hand it over
- The user plays it start to end on the pad and works through the review list (`review-list.md`).
- `/housekeeping`, then the ◆ sign-off, which only the user closes.
- Open it in `release.json` (`release.md`) and send it to Christine only on the user's word (`updates.md`). Check first
  whether it fits in an update: project settings, input keys and autoloads need a whole new build.
- Correct this page from what the part taught.

**What copying The Divide taught** (the Strand, 2027-01-01: the first copy, one night, not yet judged by the user). A district now writes its own story page, map, lines,
`<name>.gd`, `<name>_folk.gd` and `<name>_quest.gd`, and gets the rest:
- **Came across as it was:** houses, strangers and shut doors, talk, the camera in a conversation, the quest strip and trail, scattered stones, the save, walking in from next door.
- **Had to be freed first, and now is:** the guide (`town_guide.gd`), the talk camera (`tidesend_town.gd`), the helpers that place people (`town_folk.gd`) and what a bench looks at (`town_dressing.gd`, rule `view`).
  They were typed to The Divide's own people.
- **Still The Divide's alone:** its song, the dusk, Posy, the race and the washing game. A district without them is quiet.
- **The lists.** A new district has to be written into about a dozen shared lists, and one left out is silent: people with no voice, windows dark at night. `python3 tools/districts/district.py <id> --fix`
  fills in what needs nobody's taste and says what is left, with the file. Run it once the lines are in and again before merging; `tests/test_districts.gd` holds every dressed district to it. Found another such list? Add a check to the script.
- **Order that worked:** story page, houses, models, lines, dressing, people, game, quest, pictures, then voices and faces. The whole-quest test player found more than pictures did.
- **The lines went in before the user had read them,** on his say-so for this one. That is no rule for the next.

**What building one in a single night taught** (Bell Tower Quay, 2027-01-02, THE-478, not yet judged by the user; the whole account is on THE-475).
- **The list to agree first.** "A district MVP" meant nothing until it was written down. This is what the user agreed to: dressed, with day and night looks; its one new mechanic; its story, with new characters and
  lines; its foes and a fight; one side quest and some loot; music, sounds and review items.
- **What the user adds every time, so offer it unasked:** buildings as unlike the last district's as the Strand's are from The Divide's; one or two things that are only there to be beautiful; a fun way
  down; a place to sit that changes with the light; a toy with no point; and the place being two towns (here, high and low tide).
- **Order that worked:** the plan and the yes, buildings, the new mechanic with a bot that plays it, the map, the spectacle, lines, people, quest, toys, then pictures of each. Build the mechanic first: everything else hangs on it.
- **A check that plays the quest** found the scene order, the reach of every foe and the pay, in 20 seconds a run. Pictures found everything else: too small, too sparse, a camera inside a roof.

## Sooner next time
What Wickwater did late, and what it cost. The history is shown; the lesson drawn from it is suggested.

| Wickwater | So next time |
|---|---|
| Quests were built, then the walks were found too long. Moving stops took the main story from 9.0 to 7.5 km (22 Dec) | Measure walks in the grey town (step 4) |
| The Windows build had no villagers in it, and nothing said so until 21 Dec | Build from the grey town on (step 6) |
| Houses were made from words, tried from a free kit, then remade from concepts (18 to 23 Dec) | Settle the house set in one district (step 5) |
| 28 town models were slimmed on 25 Dec, after the town was full of them | Budget before the first batch (step 5) |
| Quests were hard to pick out until marks were added to all of them (22 Dec) | Marks are part of a quest (step 7) |
| Nine minigames were moved from painted or flat scenes into 3D (22 and 23 Dec), and got a reason to be played after that | 3D from the start, reason written first (steps 2 and 8) |
| All the dialogue was audited on 24 Dec and much of it fixed, because it leaned on lore the player hasn't met | Each line stands alone from the first draft (`npc-routines.md`, "What passers-by say") |
| Landmarks came last, when squares were so full that one couldn't fit where it was wanted (23 Dec) | A landmark goes in before the stalls (step 5) |

And from The Divide (27 and 28 Dec), the same way:

| The Divide | So next time |
|---|---|
| Karts were tried on a grey lap first, then one whole race was built and judged before any second track | One of a new thing, proven, before a plan for many |
| Tad went onto the main path after the quest was built, so his first day had to be threaded back through it | Settle who is on the main path in step 2 |
| The town was drawn as streets, houses and a harbour, and the wish for ponds, cliffs and caves came once it was finished enough to walk | Landscape goes on the map before the houses (step 3) |
| Tad's garage was open, and he told Pip everything, before the story had brought him in | Shut it until his moment, and let his talk out with the story (step 5) |
| Pip slipped through rail corners on the first climbable buildings, and it was the user who found it | Push him off every ledge in the check, as `--check=rest` now does |

From watching the first playthrough (the user, 2026-12-25), two more:
- Christine talks to everyone and doesn't tire of it, so villager talk is worth more than its cost suggests.
- She wanders off the main quest, so every quest has to survive being met out of order.

## When something new turns up
It will (the user, 2026-12-26: "I'm sure, during creation, there will be more new things"). So:
1. Build one of it, properly, inside whichever step it belongs to. Don't build tools for a second one yet.
2. When it has been played, write its recipe and give it a row in `INDEX.md`.
3. If every part should have one, add it to "What a part holds". If it changed the order, change the order.

If it is a change of direction rather than an extra, it needs the user's yes and a `DECISIONS.md` line first.

## Waiting on the user's verdict
Built by 28 Dec and on his review list. **Fill in the last column from his notes, with the date, and correct the step it belongs to.**
An empty box means nobody knows yet, so don't copy that thing into a second district or road.

| What | Step | His verdict |
|---|---|---|
| Walking from one district into the next with no loading | 6 | Tweak, 1 Jan: the next district only loads near its far end, and dressing pops in at the border with a slowdown |
| The road out of The Divide: its length and its three clearings | 6 | Good, 29 Dec: keep this length, vary other roads, give reasons to explore. Bends not mentioned |
| Fights on that road: foes he can see, sneaking past, the battle itself | 6, 8 | Good, 28 Dec |
| The Divide's landscape: cliff, cave, waterfall, ponds, estuary | 3 | Tweak, 28 Dec: reed isles hard to find, the lookout bench can't be sat on; the rest praised. Later the same day, on the phone: all good but the talk on the bench, which should be cinematic. Good, 29 Dec |
| Posy's cart: being called over, the shop, clothes on Pip | 5 | Good, 29 Dec |
| Tad's voice, and his talk coming out with the story | 5 | Tweak, 29 Dec: needs a way to trigger him at his spot to judge it. Good, 31 Dec: love the voice, though syllables sometimes repeat over each other |
| The sound mix: one voice at a time, music under it | 5 | Good, 28 Dec |
| Bell Tower Quay, built in one night: the climb, the bell and the tide, the leaning street | 5 | |
| The Divide as a whole: is it ready to copy? | 5 | No, 28 Dec (the Heron's stall blocks the bridge) |

**Before starting a new district or region, or as soon as the user calls The Divide ready to copy:** remind him of THE-475
(building one from a single sentence, with three stops). A reminder only: the test doesn't start without his yes.

## Open for the user
Ask at step 1, once per part. Answers go in `DECISIONS.md`, not here.
- How many bosses, and where in the story? (Tidesend has the Clog on day 6. Any others aren't settled.)
- Where are the ordinary fights? (Tidesend: most roads after The Divide, and some corners of districts, still to be chosen.)
- What is the one thing this part has that no other does? (Tidesend: the tide, and racing.)
- Is there somebody Pip comes home to, and does the part run in days? (Tidesend: Tad, and seven.)
- Which old minigames come back changed, and which are new?
- How big is it? Tidesend's plan is 8 districts and 94 scenes, against Wickwater's 6 and 76.
