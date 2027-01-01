# Recipe: the in-game review list

Anything the user has to see or hear to judge goes on a list inside the game: **V** on the keyboard, or **R3** (click
the right stick) on the pad, after **L3 + R3** (both sticks) has unlocked the debug things for that run. The list is of **spots**, each with a number, a name and the letters still to judge ("502  Tad's garage  (a b c)"). Pick a
spot, then an item: **Take me there** jumps with the story set up, and a small card in the bottom right says what to
look for. V / R3 again takes the verdict (good, needs work and why, skip), then shows the rest of the spot: judge any
of them in any order, and whatever isn't judged stays on the list. "(here)" marks what needs no second jump. Code: `scripts/review/review_list.gd`. Not in
Christine's copy.

The card hides and shows with **U**, or by holding R3. In a game opened with **Review**, R3 works from the start.
An item's page offers **Teleport** rows for places its lines name (`ReviewList.DIVIDE_PLACES`, Wickwater's squares), and
**Make it happen now** for what would otherwise wait on chance (`"make": "rain"` or `"clock"`). Give a new item about
something random a way to set it off. `"light": "night"` in an item's `jump` makes it night in a Tidesend town, also where no story does.

## Spots, numbers and letters
The list is grouped into **spots** (`ReviewList.STOPS`, an item's `"stop"`): things judged from about the same place.
They are listed by number, which is the order to walk them in: in from the causeway, north, the
road, the test towns, then what can be judged anywhere. Each has a fixed number (`SPOT_NO`, 501 up, so no item's number is one) and its items are lettered under it by item
number: the user says "502" and works down a, b, c. An item keeps its own `#` number, which opens its spot too. A spot
with a place has **Teleport to this spot** (`SPOT_AT`) and a line on how to find it without knowing the names
(`WHERE`). Teleporting in The Divide takes the walk-in story as told.

## Parts
The user, 2027-01-01: review in chunks by place, without judging shared things twice. The list shows one **part** at a
time (`ReviewList.PARTS`, in order): the Swamp Wood, Spawnbury's Strand, The Divide, shared things, then everything else.
**Wrap up this part** copies only that part's verdicts and waiting notes, plus notes not copied before. **Next part**
moves on, and what isn't judged stays. An item's part follows its spot (`SPOT_PART`). Give one about something met in
more than one place (an effect, gear, movement, a screen) `"part": "shared"`, so it is judged once.

## The old game
Everything before The Divide was finished and played at Christmas, and the user wants none of it changed: "All review
items from this point on are excluding the old game, unless they say so specifically" (2026-12-28). Its items carry
`"parked": "old game"`, which keeps them off the list with their files and verdicts intact; delete the line to bring one
back. Don't add items about the old game, and don't apply new review notes to it, unless the user says so.

## Waiting on a fix
An item the user judged "needs work", or said something to fix about without a verdict, comes off the list while the fix
is built: `"parked": "waiting on a fix: <what>"`. **The job that lands the fix** deletes that line in the same PR, bumps
`rev`, sets `"new": true`, rewrites `look` and `hint` to say what changed and ask only about that (what he already praised isn't asked again), and sets
`order` to 1. Nothing is passed until he says so.

**What an item needs.** `jump.needs` names states of The Divide's story (`ReviewList.STATES`: `tad_home`, `cousins_met`, `evening`,
`day_after`), written into the jump's town, flags and district; `jump.items` puts things in Pip's bag, and `jump.pebbles` sets what he has to spend. Give every item whose thing
only exists at some point of the story the state that brings it about, and jump to it once to see that it is there. An item's page
in The Divide also has a "Story:" row for each state, so the user can set one himself. A new state is one entry in `STATES`.

An item that jumps to The Divide can set `"told": true` in `jump`, so the walk-in story doesn't take the camera.

## Frame rate
Each verdict on an item he went to carries how the game ran since that jump (`scripts/review/frame_stats.gd`): average fps,
the slowest 1%, the longest stutter and when it came, the place, and the setup (device, graphics chip, resolution, quality,
renderer, frame cap). Menus, loading screens, the debug menu and time in another app aren't counted. It is in
`results.json`, `results.md` and "Copy my reviews", where each setup is said once and lettered. A verdict given without
going there, or after under 3 seconds of play, has none, and neither do older ones.

## Small items, and a full play-through only at the end
The user, 2027-01-01: the trouble with a play-through item was that its subtasks "were massively far apart from each other
either geographically or chronologically... Fixing them individually, or in small groups, with their own teleports, is much
less daunting." A full play-through is for "okay, everything is fixed, have a full play through and say what you think.
Don't forget to comment on X y and z". Many small tasks inside one play-through, with nothing to keep them apart, is "not my
cup of tea".
- One item asks about things that are close together in place and story, and has its own jump to them. Beats far apart
  are separate items.
- Add a full play-through item only once the fixes are in: their overall view, with a few named things to comment on.

## Open it (the user)
On the PC, double-click **Review** in the Pip FF7 folder (it calls `tools/review/review.bat`). It gets the latest
main, imports, and opens the game. It never discards or overwrites local work: if it can't update, it says why in
yellow and opens what is there. New untracked files that main now has are moved to `Pip FF7/review-aside/`. A `.import` file Godot rewrote that main also changed is put back first.

## Nothing gets left off
`tools/review/check_review.py` flags a change to `scripts/`, `scenes/`, `assets/`, `data/` or `lines/` that adds or
edits no item (`scripts/review/`, `scripts/debug/` and `data/review/` don't count). Run it with no arguments at every pickup, and give each flagged commit an item (its `pr` is the
commit's PR number). Nothing to see or hear? Say `Review: none (why)` on its own line in the commit message, and in a
squash merge's message; for one already on main, `Review: none for #123 (why)` in any later commit. GitHub runs it on
every push too (`.github/workflows/review-items.yml`): a warning on a branch, a red cross on main, never a block.

## Add an item (the job that made the thing does this, in the same PR)
One file per item, `data/review/<short_id>.json`, so two jobs never collide:

```json
{
	"no": 171,
	"who": "me",
	"stop": "lake_and_races",
	"title": "Stone skimming and lake sounds",
	"look": ["Talk to the donkey on the jetty and throw a few stones.", "Listen for the lapping and the splash."],
	"pr": 402, "card": "THE-232", "added": "2026-12-22", "order": 80,
	"jump": {"chapter": "wk_arrive", "flags": {"lm_welcomed": true, "firefly_joined": true}, "at": [397, -22]}
}
```

- `no`: the number shown beside the title, which the user reads out on a call. One more than the highest in
  `data/review/`; never changed or reused (`only=review` fails on a missing or doubled one).
- `part` (optional): `"shared"` for something met in more than one place ("Parts").
- `stop`: its spot, a key of `ReviewList.STOPS`: where it is judged from. One without it is listed under "Not sorted
  yet". Spots are listed by number.
- `ask`: the big question it comes under on a review call (`divide`, `tad`, `race`, `fights`, `pip`, `talk`;
  `QUESTIONS` in `tools/review/spots.py`). Leave it out if it can't be judged by talking: it needs a switch, a number
  read off the screen or other hardware.
- `new`: `true` on an item that is new, or changed since the user's last run. The call asks about these only if they are
  playing or have played the latest version; the tidy-up after a run takes it off.
- `hint` (optional): a few words for the call's note-taker when the title isn't enough, above all what changed in an item
  that is back after a fix.
- `who`: who has to judge it; most pressing first by group, `order` within it.
  `me` needs the user (funny, sounds or feels right, taste, their PC, pad or cartridge); `benefit` Claude can check
  much of it but the user's call adds something; `probably` Claude could likely pass it from probes and screenshots;
  `claude` is plain does-it-work that a probe settles.
- `first` (optional): the item is met in the first 45 to 60 minutes of play; the number is its place in play order
  (tens, so others fit between). Those head the list, whatever their `who`.
- `look`: one to three short lines, in plain words, saying what to do and what to judge.
- `jump`: `scene` (default Wickwater 3D), `at` [x, z] in that scene (a spot inside a stall is nudged clear), or `game`
  (a minigame id from `data/minigames/spots.json`), or `entry` (a painted screen's entry point). `chapter` opens
  that story chapter with the earlier ones done (`lines/story.txt`); `flags` are story flags to set. A Wickwater
  jump wants `lm_welcomed` and `firefly_joined`; a Prologue one wants `prologue`.
- `checks`: quest checks to make true that aren't flags, inside `jump`: `["wake_all:Organ"]`, `["woken:organ_1"]`.
- `towns`: how far a town's own story has got, as a save keeps it (`{"divide": {"drained": true, "heard": {…}}}`), inside `jump`. It needs
  `district` too: without one the town loads its own try-out save over what the jump set.
- `light`: `"day"`, `"dusk"` or `"night"`, inside `jump`: turns a Tidesend town's light to it on arrival, whatever the story says (`TownDusk`).
- `quest`: the quest the item is about (or a list, in order). The strip, marks and trail follow it, side quest or not,
  until it's done. Give every item about a quest one. It goes inside `jump`, not beside it.
- `people`: who to talk to, story id to the flag their first talk sets, `{"vesper_wick": "vesper_met"}`. Each gets a gold
  mark, the strip names who is left and they stay outdoors until he has met them. Give every item about villagers one.
- `see`: places to go and look at, in order, `[{"at": "OC.c", "say": "See the Organ's pool.", "h": 6}]`. `at` is a square
  id, a placed person's id or `[x, z]`; `say` is the strip's line; `near` (default 9 m) is how close counts as there; `h`
  lifts the mark over something tall. The last one stays marked. Give every town item with no quest or people one, unless
  the thing is right where it starts: then the mark sits there by itself, never on the chapter's own quest.
- `marsh_3d`: `true` shows the Prologue's marsh in 3D for that item only (`marsh-3d.md`).
- `hold`: seconds before the prompt appears (an opening shot). `order`: lower shows first.
- Keep private story reasons out of `title` and `look`: the repo is public.
- Check it: `only=review` in the tests, then jump to it yourself.

## Read the verdicts (at every pickup, on an account that can reach the PC)
Then tidy the list for next time (`review-call.md`, "Then tidy the list for next time").

The game writes `Pip FF7/review-results/results.md` (and `results.json`, and a screenshot for each "needs work"),
next to the repo and never in git. Run from the editor or `builds/windows/`, it finds that folder; a copy run from
anywhere else writes to `%APPDATA%/Godot/app_userdata/Pip FF7/review/`.

**Notes that don't judge anything.** With an item in hand, "Add a note, and carry on" keeps a thought and leaves the item open. The next
verdict on it takes them all along ("Send my 3 notes" is the quick way), joined with " / ". Until then they are in `drafts.json` and under
"Notes so far on items not judged yet" in `results.md`: read those too, they are not verdicts, and the item stays.

**Write a note** (on the list, a spot's sheet and an item's sheet) takes a thought that belongs to no number. It is saved
with where he was (scene, district, exact place, which way he was looking) and a picture, `note_<time>.png`, in `notes.json` and under "Notes" in `results.md`, and copied under `NOTES:`. File each like a General
note (`review-call.md`): on the card it plainly belongs to, or on the board.

A phone keeps them where nothing else can read them: **Copy my reviews**, near the foot of the list, copies every
verdict and every note on a line (`dialogue-notes.md`) as text to paste into the project chat. Notes copied before are
marked, never left out. Screenshots stay behind, and the text says which verdicts have one. While an item is in hand, the
Hide / Show button at the top puts its card away and back, and "Put it down" drops the item unjudged.

- **Good:** comment it on the card, close what it closes, delete the item file. A Good can carry a note ("Good, and here's why..."): put it on
  the card word for word, as it says what to do more of. An idea in it goes to the board.
- **Needs work:** file or reopen the card with the reason, note and screenshot. When the fix lands, bump the item's
  `rev` (start at 2) and it asks him again.
- **Skip:** leave it. It stays at the bottom of his list.

## What a jump does to his game
The run he was in is put aside, saves go to `user://review/saves/`, and the title screen or "Finish reviewing" puts
the real run and save folder back. Settings and key choices are his own throughout.

## Gotchas
- 2026-12-29: "Copy my reviews" can be too long to paste once many verdicts are kept. On the PC, read the saved files instead: `Pip FF7/review-results/results.md`, `results.json` and `notes.json`. To fix later.
- 2026-12-22: district music and the private sounds are only in a build made where `local_music/` is, so on the PC.
  A CI or cloud build is silent there.
- 2026-12-22: a cloud software renderer takes over a minute to stream Wickwater in, so a screenshot taken sooner
  shows Pip on bare grass.
- 2026-12-22: check which commit the PC's copy was on (`git log -1` there) before treating a note as current: one batch of
  notes was about a build several fixes old. To compare from the cloud, deepen the shallow clone first (`board-and-tools.md`).
- 2026-12-30: a road fight pauses the game and runs on top of it, so a jump out of one, or one that ended behind the list, left the
  next place paused: Pip in a T-pose, unable to move, with the list still working and no error logged. `ScreenChanger.go` now drops
  the fight and unpauses, and the list holds the fight still while it is open (`RoadFight.hold`). Anything else that runs while the
  game is paused needs the same. Check: `python3 tools/run_tests.py --probes jump`.
- 2026-12-31: before filing a note about looks, read `quality` in its `results.json` entry. Low turns off the tilt-shift and drops the smallest stars and the water reflections, and two notes made on Low read as bugs.
- 2026-12-31: any argument after `--` that `RendererRelaunch.players_run` doesn't know makes the game think it is a probe: the Review copy's `--review` did, so Tidesend never saved and the menu asked for a save toad. Add a new launcher argument there, and put engine options (`--rendering-driver`) before the `--`, where they are read.
- 2027-01-01: in Tidesend an `at` Pip can't walk on lands him at the town's entrance with no error, and the tests don't notice. `scratch/window_rooms/stop.tscn -- --item=<id> --pic=<file.png>` (with `--fixed-fps 60`) takes a picture of where an item really lands.
