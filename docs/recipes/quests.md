# Quests, npc flags and the wake-the-villagers tracker

How the quest log fits together, for anything that starts or moves a quest, gives a villager memory, or shows
progress (a pause menu's Quests page). A trial: nothing shows until J or N is pressed. Code:
`scripts/quest_log.gd`, `scripts/villager_tracker.gd`, `scripts/quest_log_view.gd`, `scripts/quest_log_panel.gd`,
`scripts/quest_toast.gd`, `scripts/quest_keys.gd`. Data: `lines/quests.txt` (its format is at the top of the file).

- **Quests are data.** Each quest in `lines/quests.txt` has a title, an optional giver and area, steps, and
  `starts:` / step checks such as `flag:mole_awake`, `item:band_part:3`, `talked:mole`, `woken:mole`,
  `quest:lost_tadpoles` or `wake_all:Marsh`. `QuestLog.refresh()` runs whenever `GameState` changes, so a quest
  usually needs no code. A step with an empty check is finished from code: `QuestLog.complete_step(id, step)`.
  A step id ending in `?` is optional. Done steps stay done even if their flag is cleared later.
- **Npc flags** live in `GameState.npcs` (`set_npc_flag`, `get_npc_flag`, `npc_flags`). Villager sets `seen`
  (on screen hypnotised), `met` (Pip in talk range), `talked` (a count) and `woken` under `npc()`: its
  `npc_id`, else its node name in snake_case. Story ids follow the Story Room's snake_case flag ids
  (DECISIONS 2026-12-08).
- **The tracker** counts the `== @villagers` list in `lines/quests.txt`, so it knows villagers on screens Pip
  hasn't reached. Add every new hypnotised villager there; `tests/test_quest_log.gd` fails if one is missing.
- **Saving**: quests and npc flags ride in `GameState.to_dict` (`quests`, `npcs`), with defaults, so older
  saves load. Loading refreshes quietly (`QuestLog.quiet_change`), so nothing toasts.
- **A pause menu** opens `QuestLogPanel.open(get_tree())` and awaits `closed` (it pauses and restores the pause
  like SaveMenu), or puts a `QuestLogView` on its own page and calls `move(-1 / 1)` on up and down.
  Notes on screen (`QuestToast`) are on from the start: one at the top when a quest starts or finishes, held until Pip is
  free. `QuestToast.steps = true` adds one per step; N turns them off and on.
- **Tests** point `QuestLog.file` at `tests/quests_sample.txt` and call `QuestLog.reread()`.

## Clone a quest in the 3D districts (worked example: the Treaty of Wetfoot, THE-173)
The Treaty of Wetfoot (Committee Hall) is the template: a giver who starts it, people to ask, a thing to read, and the
giver again to finish. Everything is data; the only code is the probe.
1. **Words**: write each conversation in `lines/wickwater.txt` (`wk_<who>_<beat>`): the giver's opener, a waiting line, a
   line for "done too early" if a step can be done out of order, the finishing talk and an after line; each helper's
   plain hello and their quest line; the read text. Copy the Story Room's own lines where they exist (say which in a
   `# Story Room: <id>` comment); new wording follows its voice and stays brainstorm.
2. **Quest**: add `== <id>` to `lines/quests.txt` with `starts: flag:<id>_asked` and one step per beat, each checking the
   flag its talk sets (`flag:treaty_pellicott`, `flag:treaty_seen`, ...).
3. **Who says what**: in `lines/story_3d.txt` give each person a `== npc` block. A plain `talk:` with `sets:` starts the
   quest; `case:` lines pick the quest version once it runs, first match wins, e.g.
   `case: flag:treaty_asked | wk_pellicott_treaty res://lines/wickwater.txt | treaty_pellicott`. Put the latest state
   first (after, finishing, too early, waiting), and join checks with `+` when a beat needs several
   (`flag:treaty_seen + flag:treaty_pellicott + flag:treaty_twitch`).
4. **Where they stand**: in `tools/district3d/wickwater_hand.json` `extra."<District>:<key>".place`, a creature with a
   `"story": "<npc id>"` key (named skins live in `assets/creatures/*/skins/`), or `"story_shapes": {"<shape index>": id}` to make a
   board shape readable (the Treaty Stone). Lantern Market spots go in `lantern_market_hand.json`. Run
   `python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json` and commit the hand file with the data.
5. **Check**: `godot --headless --path . res://scenes/wickwater_3d.tscn -- --story` places and talks to every story NPC,
   then plays the treaty in a stumbling order and saves and loads. Add the new quest's order to the `steps` list in
   `_people_probe` (`scripts/wickwater_3d.gd`). `tests/test_lines.gd` checks every conversation the story file names
   exists and every placed story id has a block.

## Pickups, counters and rewards (worked example: Bulratha's lost tadpoles, THE-199)
The proof quest for everything beyond talking: three things to find (each counts), a finishing talk that pays out. It is
the template for the bunting (THE-200), the band parts (THE-201) and any "find N things, tell the giver" quest.
1. **A pickup is a story NPC.** Place a creature (or a `marker` sign) in the hand file with `"story": "tadpole_1"` and a
   block in `lines/story_3d.txt` with `sets: tadpole_1_found` and `on_set: tadpole_1_found | count:tadpoles_found`.
   Talk plays its found line the first time and its `again` line after, and `count:` adds 1 to the int flag only the
   first time, so a second talk can't count twice.
2. **`on_set:` effects** run the first time a talk sets that flag (`Story3D.apply_on_set`): `count:<counter>`,
   `item:<id>[:n]` (the item needs an entry in `lines/menu.cfg`), `take:<id>[:n]`, `pebbles:<n>` (`pebbles:-20` spends them; the check `pebbles:20` says he can). Join several with `|`.
3. **The quest step** checks the counter: `step find | flag:tadpoles_found:3 | ...` (the log shows 1 of 3).
4. **The giver** has `case:` lines, latest state first: after (`flag:<returned>`), reward (`asked + counter:3`, sets the
   `returned` flag), waiting (`asked`), then `talk`. The reward is an `on_set:` on the giver for the `returned` flag, so it
   pays out once and survives a save.
5. **Check**: the `--story` probe has a "3b" section that walks the quest in a stumbling order (a pickup before being
   asked, one pickup twice, the giver too early) and checks counts, reward once, save and load.
Not in the proof, add per quest: the music swelling near a pickup, hiding a found pickup, a quest-toast on each find, and
quest-specific lines per pickup (the three tadpoles share one found line).

Worked copies: Teeterlow's bunting (THE-200: six pieces, one up the Nutkeep Tree that only Firefly reaches, so that piece's
block has no `sets:` and picks its fetch line with a `case: flag:firefly_joined | ... | bunting_5_found`), and tune the
band (THE-201: three parts, a tuning talk that sets `band_tuned`).

## Lantern Market stall quests (worked examples: A taste for ripe, THE-220; Not a towel, THE-222)
A quest given by somebody at a stall needs no new creature: the stalls already have keepers.
1. **Name the keeper**: `"story_stalls": {"5": "berry_seller"}` on the square in `lantern_market_hand.json`, then run
   `layout.py`. The stall's trade goes by its index modulo 5 (0 berries, 1 carver, 2 cloth, 3 pots, 4 rope: `STALL_BARKS` in
   `scripts/district_3d.gd`), so pick an index whose bark matches. A stall that would stand in a street's mouth isn't built.
   In the Market Square, 0 is the ice cream counter, 1 the carver, 3 the pots, 5 the berries and 7 the cloth; 2, 4, 6
   and 8 aren't built. In the Dumpling Quarter 0 is the fruit stack, 1 and 2 are free. A joke with no quest needs only the npc block.
2. **Words** go in `lines/lantern_market.txt`, from `docs/plans/lantern-market-lines.md`. Speaker `Seller` has a portrait and a
   voice. Join a stall's hello and its ask into one talk: a player presses Talk once and may never come back for a second.
3. **Carry a thing to somebody**: `item:<id>` in the giver's `on_set:`, `take:<id>` in the receiver's.
4. **A receiver who also carries a main quest** (Mistle): put the side quest's `case:` lines first, each needing `!flag:<given>`,
   or her main-quest lines hide it for good. The probe's `_mistle_order` checks every state.
   **Two rewards for one person** (Fennick's pot and carving, THE-223, THE-221): give each order its own `case:`, check them all in
   the probe (`_pot`), and use `then:` for the line that joins them. What he was given stands on his `MusicStand`
   (`scripts/music_stand.gd`, `THINGS`: flag, thing, place). `lays:` can be given once per talk, so each hand-over shows the thing.
5. **Choices** (`> text`) can't set different flags; use them for colour, with an answer that fits them all.
6. **Check**: add the beats to `tools/quests/market_quests_probe.gd` and run
   `godot --headless --fixed-fps 60 --path . res://tools/quests/market_quests_probe.tscn -- --market-quests` (about 20 seconds;
   under a display `--shot=<dir>` saves pictures of the lines in `SHOTS`). It extends Wickwater, so the game's scripts stay as they are.

## Swirl-eyed villagers and Pip's fart in the 3D districts (THE-203)
1. **Place them** in a hand file as `{"t": "kit", "creature": "frog"|"squirrel", "skin": "<skin name>", "hue": 0.2, "h": 1.0,
   "at": [x, z], "yaw": 90, "block": 0.5, "swirl": true, "wander": 0, "story": "<npc id>"}`. It is a `KitCreature` (swirl eyes
   exist for the frog and the squirrel; see `KIT` in `scripts/kit_creature.gd`). A woken one is built without swirls.
2. **Block in `lines/story_3d.txt`**: `case: woken:<id> | <awake talk>`, `talk: <stare>` and `wake: <conversation> [file]`
   (played once, right after the fart). Add the villager to `== @villagers` in `lines/quests.txt` with the scene
   `res://scenes/wickwater_3d.tscn:<id>` and an area name; `wake_all:<area>` and `woken:<id>` are the quest checks.
3. **The fart**: `fart` (pad X, key Q) calls `let_fart()` in `scripts/district_3d.gd`: the `pip_fart` clip, a green puff, and
   every swirl-eyed villager within `FART_RANGE` (5 m) wakes (`Story3D.wake`: npc flag `woken`, swirls off, their `wake:`
   line). A cutscene's `fart` step does the same. Held, the button gives a bigger one (`scripts/fart/town_fart.gd`, 2026-12-24): a Blast or a Mega, reaching 1.5 and 2.2 times
   as far, with the marsh's timings. Anything that polls `farts_let` can read `fart_size`. Probe: `tools/town_fart_probe`. Probe: `--story`, section 3f (wakes only in range, tracker counts).

**Groups that wake together** (2026-12-22): add `"party": [{"creature", "skin", "at": [x, z] from the leader}]` to the placement: one story id,
one fart, all awake (`scripts/visitor_groups.gd`: hides them until `here:` passes, sways them, purple mist, blown off on waking). `"joins": true`
makes them dance once woken. Keep the party off the side facing the square's centre, where Pip stands to talk. The visitors' music climbs with the
number woken (`_keep_visitors` in `scripts/cinema3d.gd`), and it counts the `Visitors` roster, so more groups need no change there.

## Carrying, racing, the clock and the barks (THE-202, THE-204)
- **Carry** (`== carry <id>` in `lines/story_3d.txt`): `when:` checks, `speed:`, `zone: x,z,r | ...`, `goal: x,z,r`, `sets:`,
  `back: x,z`, `fail: <conversation>`. While it applies Pip carries a crate, slower, and running or bumping inside a zone
  fills a noise bar; full sends him `back`, the goal sets the flag. Used by Pellicott's pots (`tiptoe`).
  `needs: <check>` shuts the zones until it passes: he is put at `turn_back: x,z` and hears `shut: <conversation>`.
- **Tiptoe round the Organ**: `scripts/organ_hush.gd` ropes off the pond and makes Pip creep near it until `ch:wk_murk`.
- **Race** (`== race <id>`): `begin:` (the flag a starter's talk sets), `sets:`, `time:`, `check: x,z,r | ...` in order,
  `finish:`, `win:`/`lose:` conversations and `on_set:` rewards. A late finish clears `begin`, so the starter can restart it.
- **Day clock**: `time:` on the current chapter in `lines/story.txt` (`dusk`, `night`, `murk`) holds the light
  (`_sync_story_light`). `hold: night | <checks>` on a chapter goes first while the checks pass (the night of the pots:
  set and cleared by the cutscenes `tiptoe_night` and `tiptoe_morning`, under a fade). A cutscene's `light <name>` step changes it by hand.
- **Barks that change**: `== bark_swap <bark id>` with `when:` checks and `to: <bark id>` (the band sings the festival tune once
  `band_tuned`). New barks go straight into `data/lantern_market/barks.json` (`npc-routines.md`, "What passers-by say").
- **A placement only the story brings in**: any hand-file placement can carry `"when": "<checks>"` (the toad in the courtyard).
- **Triggers that wait for the player**: a `== trigger` with `when: ch:... + flag:... + wake_all:...` plays the moment Pip
  stands in it and every check passes, so a finale starts by itself when the last villager wakes.

Quests that need more than talking now have their mechanic here: pickups, fart-waking, a tiptoe walk, a race. The
cinematics at the turns (festival lights, visitors arriving, murk arriving and the murk push) are `== trigger` +
`lines/cutscenes.txt` blocks; add another the same way (`story-3d.md`, "Adding a cutscene").

## "What now?" nudge (`scripts/quest_nudge.gd`, `lines/nudges.txt`)
One line for the top of the quest log ("What now? ...") and one Firefly says when asked (key Y, a trial key like J and N;
only after she has joined Pip). It follows the current chapter (`lines/story.txt`): the first live main quest and its
current step, or "find <giver> in <area>" before the quest has started. Nothing is needed for a new quest: the line is
made from its `from`, `area` and step text in `lines/quests.txt`. To give a quest its own voice, add `== <quest id>` to
`lines/nudges.txt` with `log:` / `firefly:` (and `log.<step id>:`, `firefly.<step id>:`, `.start` forms); `== ch:<chapter>`
covers a chapter with no quest yet, `== default` the rest. The player can put any quest under way ahead of the story: Talk on
it in the quest log (`QuestNudge.choose`, saved in the flag `quest_followed`), and the strip, arrow and trail go by it until it is
done or let go; the murk overrides it. `tests/test_quest_nudge.gd` checks every quest it names exists.
Not done: a player-facing button (the debug key goes away in a release export; a pause-menu entry needs an input action
added in the editor).

## Making a quest easy to spot (`scripts/quest_guide.gd`, THE-236)
Every live quest shows the same three signs in the world as on the map: a gold **!** over somebody with a quest, a gold
**pointer** over whoever or wherever to go next, a **star** over a thing to find. Under the minimap a strip says what to do
now, how many are found and how far off it is; a dotted trail runs along the streets on both maps; and while the goal is out
of view a small gold arrow ahead of Pip points along the trail (the camera looks down, so anything past about 25 m is out of
view). Beside the target the bottom of the screen names it with the Talk button.
- **Every quest gets it** (the user, 2026-12-22). To try a change on a few, list them in `QuestGuide.TRIAL`; empty means all.
- **A thing to find needs a model:** place it as a `piece` (`path`, `w` or `h`, `y` off the ground) or a `shape` with
  `"block": 0`, plus its `story` id. QuestGuide hides it once `<id>_found` is set. Don't use a `marker`.
- **A stretch with no quest** (before the welcome, the festival) gets a `"ch:<id>": {"go": [...]}` entry in the map file, and a
  main quest that a cutscene starts gets a `"start"` list. `test_the_main_chain_always_points_somewhere` fails on a gap.
- **A new quest needs nothing here.** The marks come from `WorldMapData.quest_markers()` (so give its steps targets in
  `data/districts/<region>_map.json`), the words from `QuestNudge`. The quest to do now shows from 70 m, others from 32 m.
- **Somebody who is only there on their turn** (the post-runner, in one of three places) gets `here: <checks>` in their `== npc`
  block, and `runs_to: <npc id>` to dash off along the streets when it ends (`scripts/npc_turns.gd`). A placement's `when` can't do
  this: it is read once, when the square is built.
  The runner goes the whole way in sight, 8 to 17 m ahead of Pip, and whoever stands at `runs_to` only appears once she's there.
- **Somebody who goes elsewhere for a while** (Pellicott, ahead to the pond): two `== npc` blocks and placements, `here: <checks>` on
  the one and `away: <same checks>` on the other, so they are never in two places (`scripts/npc_turns.gd`).
- **An extra for doing it best** (the barrow race): `first_sets:` a flag with its own `on_set:` prize, `again:` for another go.
- **Something found that tags along** (Bulratha's tadpoles): `follows: <checks>` in its `== npc` block, with `here:` to take it out of
  its hiding place, a `sets` flag and `home: <npc id>` for who it hops to at the end (`scripts/quest_followers.gd`).
- **Something properly hidden**: target `hunt:<id>` instead of `item:<id>` in `wickwater_map.json`. The marks and trail lead to its
  square and stop there. Place it off the square in the hand file, with `stand` [x, z] (from the thing) for the side Pip talks from.
- **Two targets that take turns** in one step: `"<target>?<check>"` in `wickwater_map.json` points there only while the check passes
  (`"rope_stake?flag:rope_in_hand"`).
- **A stall set down by hand** with a story keeper: `{"t": "stall", "kind": <its place in STALL_BARKS>, "at": [x, z], "story": "<npc id>"}`
  in the district's hand file.
- 2026-12-22: a quest with no `from:` and no targets in `wickwater_map.json` gets no marks at all (the bluebells had neither). Give both.
- **Keep one quest's stops down one road.** A stop across the region costs the player a minute or more of running each way: before
  placing one, look at what comes next in `lines/story.txt` and put it on the way there.
- **Somebody worth talking to** (2026-12-23): a small cream speech bubble, within 18 m, over any `== npc` whose next line Pip hasn't
  heard (`Story3D.has_news`). It needs nothing in a new npc's block. It goes after a talk and comes back when a `case` gives them a
  new line. Never over a thing to pick up (`sets: ..._found`), a swirl-eyed villager, or somebody indoors.
- **Distinct from the rest:** doors (violet, a short faint beam) and minigame hosts (a small orange ring) are kept quiet, and the marks float, have ink
  outlines and never use a beam.
- **Check:** `godot --headless --path . res://scenes/wickwater_3d.tscn -- --guide` walks the tadpole quest and a stop in each later stretch (who is marked, the
  trail, the arrow). Add `--shot=<dir>` under a display for a picture of each step; about 2 minutes on a software renderer,
  because the 3D view is switched off (`Viewport.disable_3d`) while the squares build. Do the same in any slow picture run.

## Gotchas
- **What was invisible before the marks** (2026-12-22, THE-236): name labels are off by default (`ViewPrefs`), so a thing that is
  only a `marker` placement (the bunting, the band's reed, string and skin) was a bare gold ring on the ground, the same
  gold as a minigame host's. Give a thing to find a real model as well as a mark.
- **Never name a static function `reload()` on a script class** (2026-12-10): `QuestLog.reload()` called
  GDScript's own `Script.reload()`, which reset every static var, so the test file it had just set was lost.
  It's `reread()` now. Check a static helper's name against Script's and Object's methods.
- **A new hypnotised villager must be added to `== @villagers` in `lines/quests.txt`**, or `test_quest_log` fails (2026-12-10).
- **Something Pip wears** (2026-12-24, Tamsin's hat): `scripts/pip_hat.gd` rides his head bone, and `PipFace.wake` / `PipLive3D` put it on
  every 3D Pip, so a new wearable is a model fitted to `pip_live.glb`'s rest pose and an item with `use="hat"`-style toggling.
  Probe: `tools/quests/hat_probe.tscn -- --hat`.
- **Say who, what and where** (2026-12-22, the user's play notes on the market quests): the words that start a quest should be
  welcoming and explicit: who wants it, what they want, where to go. Assume the player knows none of the lore.
