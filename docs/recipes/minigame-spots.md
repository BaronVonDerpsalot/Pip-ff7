# Recipe: minigames as map creatures

Every minigame is started by a creature standing in the world (THE-192, DECISIONS 2026-12-18): walk up, press `talk`, play, and leave to find Pip where he stood. Built for the painted screens now; the 3D overworld reads the same list later.

## Where they live
`data/minigames/spots.json` is the one place. `minigames` lists each game (id, scene, title, how 3D it is). `spots` says where each stands: `screen` (the id under `scenes/screens/`), `at` (the creature's feet, in that screen's painting pixels, inside its WalkArea), `creature` (a kit folder in `assets/creatures/`), an optional `skin` and a `height_factor`. To move a minigame, edit its spot. To add one, add the game to `minigames` and a spot. `tests/test_minigame_spots.gd` fails if a game has no spot, a scene or creature is missing, or a creature stands outside the walk area or in an exit. `scratch/minigame_spots/pick_points.py <screen> <fx> <fy>` suggests a point inside a walk area, clear of the exits.

## How it works
- `Screen._ready` calls `MinigameSpots.populate`, which drops a `MinigameSpot` (`scenes/minigame_spot.tscn`, a kit creature like `scenes/creature.tscn`) under `World` for each spot on that screen. A screen not in the list is untouched.
- `MinigameSpot` is a `Villager`: it faces Pip, blocks him only at its feet (0.3 Pip-heights: a full berth sealed the lily pad pool, and `tests/test_ways_through.gd` now walks every screen with a host on it), and shows a bobbing "♪ title" when he's within range. `talk` calls `MinigameLink.start`.
- `MinigameLink` remembers the screen and Pip's spot, fades (`ScreenChanger.go`) to the minigame's own scene, which runs exactly as it does standalone, and keeps a layer on the root with a "Hold Esc / B to leave" hint. Holding `ui_cancel` for 0.7 s, or the rhythm games' tap (`RhythmStage`), calls `MinigameLink.leave`, which fades back; `Screen._arrive` puts Pip back via `MinigameLink.take_return`. Nothing is saved on the way.
- A played game sets the flag `played_<minigame id>` (GameState).

## In the 3D Lantern Market district
Each spot in `spots.json` also has `lantern_market: [x, z]` (metres). `scripts/lantern_market_3d.gd` drops the creature on a gold ring under a big bobbing "note title note" label (visible from 40 m), and when Pip is within 3.2 m the HUD says "Press Space or Enter (pad A) to play: <title>". `talk` calls `MinigameLink.start_game` (or, for `"host": "place"`, plays it there: `minigames-3d.md`), which returns to the district with Pip where he stood. Probe: `godot --headless --path . res://scenes/lantern_market_3d.tscn -- --spots` (about 2 min; the `material is null` error from the minigame under headless is the dummy renderer).

## What the host says first (THE-290)
- `talk` in the spot ("conversation res://lines/file.txt") plays before the first go, `again` before every later one. The words are in `lines/minigame_hosts.txt` (the skimming donkey's and the mushroom badger's are in `lines/lantern_market.txt`). A new game needs both: `tests/test_minigame_spots.gd` fails without them, or if a speaker has no portrait or voice.
- Say why the game exists, then roughly what to do, in the host's own trouble. No buttons: the card that follows has them, and they change.
- `district_3d.gd` (`_host_talks`) turns the two to each other and brings the camera down to the side with less in the way.
- Portraits come from `tools/portraits/faces.tscn` (add the creature to `CAST`). An unnamed animal borrows a voice of its own kind: `ALIASES` in `tools/voice/pack_voices.py` and in `assets/voice/presets.json`.
- Hear and see them all: `xvfb-run -a godot --path . --resolution 1280x720 --rendering-method gl_compatibility res://scenes/wickwater_3d.tscn -- --hosts --shot=<dir>` (about 2 minutes; without `--shot` and with `--headless` it only checks; `--game=<id>` for one).

## What the host says after a go (THE-322)
- Every time Pip comes back, the host talks about how it went, by itself, once. A first win gets `won_talk` and its pebbles instead. A quest spot's own ending wins over both.
- **The game reports it** as its win or lose card comes up: `MinigameLink.went("low" | "close" | "won" | "great", score)`, or `went_by(score, goal, great)` for a game that counts up. The best go of the visit counts. Reporting nothing means "left" (walked out, or skipped).
- **The words** are in `lines/minigame_after.txt`: the spot's `after_go` name with `_low`, `_close`, `_won`, `_great` or `_left` on the end. A `_low_2` (any of them can have one) takes turns with the first. `{Score:reed}` is "Twelve reeds" (`ScoreWords`), so write for one and for none too. Don't promise pebbles there.
- What counts: close is six tenths of the way, except zorbing (within 10 s of silver), sudoku (12 squares or fewer left) and the dance-off (six tenths of the crowd he needs). Great is well past the win: `GREAT_...` in each game, no tumbles in the platformer, gold on the hill, Frog or Toad sudoku, a win on Hard in the dance-off.
- A new game needs `after_go`, its five conversations and its reports; `only=minigame_spots` fails on missing words. `scratch/after_go/ends.tscn` ends most games early and late and prints what each reports; `-- --hosts --shot=<dir>` shows them said.

## Getting to a game, and coming back from it (THE-322)
- **Somebody sends him.** A new game wants a mention from the people a quest already takes Pip past: a `then:` on a giver's or a pickup's talk in `lines/story_3d.txt`, a one-line set in `lines/street_talk.txt` ("The games, until Pip has had a go"), or a chat in `lines/road_chat.txt`. All of them check `!flag:played_<id>`, so they stop once he has been. Passers-by lines are tied to one chapter each, so the games don't drown the story's news.
- **A first win is noticed.** The game's `done` in `minigames` names the flag it sets when won. When Pip is back beside the host, the host says `won_talk` by itself, once, and gives `MinigameSpots.WIN_PEBBLES`. Say the pebbles in the words, as nothing else shows them. `again_won` replaces `again` after a win, for a host whose trouble is over. Quest spots (`sets`) have their own ending instead.
- **A game that waits for the story** has `when` and `closed`: until the checks pass there is no title over the host, and Talk gets the `closed` words, which should say who to see (the band's frog sends him to Fennick).
- On the Prologue's screens the hosts stand back while a story scene is still to play, and come in when the last one is over (`Screen._bring_hosts`), never on top of Pip.
- Conduct the choir (`scenes/rhythm/frog_choir.tscn`) is parked: no host, no instructions, can't be lost. The scene is kept for a rebuild.

## Gotchas
- A minigame that changes scene itself must call `MinigameLink.leave()` when `MinigameLink.active()`, as `RhythmStage` does, or it strands the player in the menu. No other game changes scene.
- Spots stand on screens that exist but may be gated by `release.json`; the editor ignores the gate, so they can all be probed.
- Probe: a throwaway scene under `tools/_probe/` that moves Pip beside the spot, presses `talk`, waits, checks the scene is the minigame's, holds `ui_cancel`, and checks Pip is back at the same point (done 2026-12-18 for all 12).
- **The shape of a finished minigame** (2026-12-22, THE-255; copy `scripts/minigames/frog_duet.gd`): a first card that says what to do and which button starts, a win and a lose card that both offer another go with `talk` and a tap of `ui_cancel` to leave (`MinigameLink.leave()`, only when `MinigameLink.active()`), and prompts that follow whatever was last touched (`_input` watches for pad or key; `GameSettings.binding_name(&"talk", pad)` gives the button as the player has it set).
- **A stick push is many events** (2026-12-22): `event.is_action_pressed("move_left")` is true for every wobble of the stick, so one push counted as several answers. Take keys and the D-pad from `_unhandled_input`, skip `InputEventJoypadMotion`, and read the stick in `_process` with a "back to rest first" latch.
- **Wait with a tween, not `get_tree().create_timer`** (2026-12-22): a scene timer runs on through the pause menu and wakes up after the scene has gone. `create_tween().tween_interval(s)` on the game's own node does neither.

## A minigame that is a step in a quest
The sneak past the Organ (`pond_lullaby`) is the example. On the spot: `when:` checks (joined with +) say when the host is there at all, `sent_by` is the story NPC whose talk ends in the game (they stand near enough to the spot to take the Talk button from it, so without it their "off you go" went nowhere: THE-307), `won` is the flag the game sets when it's won, `sets` is the quest's flag (set on a win or a skip, not on walking out), `lands: [x, z]` is where Pip comes out, and `after` is the talk that follows. Leave `light` off the stage if the story already holds the light, or it changes and changes back.

## Easy mode and skip (THE-271)
- In any minigame started from the world, pad Start or Tab opens a card: carry on, easy mode, skip. Easy mode is also in Options ("Easy minigames"). All of it is `scripts/minigames/minigame_assist.gd`.
- **A new game gets easy mode by one line** in `MinigameAssist.EASY`: its script path and what to multiply each exported number by. Put difficulty in `@export`s and it needs no other code; constants ask `MinigameAssist.easy()`. `tests/test_minigame_assist.gd` fails if a named property is renamed.
- A number the game copies once in `_ready` only changes on the next visit. Read it live where it matters (`nod_off_3d.gd` does, for the gas refill).
- Skip leaves and sets `skipped_<id>`, which counts as getting through it for a quest spot (below).
- The two failable set pieces (tiptoe, barrow race) are in `district_3d.gd`: after two fails the same card offers try again, easy mode, or skip, and skipping sets the block's `sets:` flag and pays its `on_set`.
- Symbol sudoku asks `easy()` itself: Pip's hints are then always right, instead of every third one. So do the frog duet (six notes to win, five slips), fart flight (four bumps) and Mushroom Snake (longer to turn away from a wall). The dance-off also has its own Easy, Normal and Hard, picked on its first card.
- Probe: `godot --headless --path . res://tests/run_tests.tscn -- only=minigame_assist`; pictures: `scratch/minigame_assist/shot.tscn`.
