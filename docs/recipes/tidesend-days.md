# Tidesend's days, and keeping its story straight
Three things keep the districts' logic together, whatever order she does them in (the user, 2027-01-02). **All three are a required step for every
new district** (`build-a-part.md`, step 7). What is true everywhere, such as Pip never sleeping, is `world-rules.md`.

## 1. The days: `lines/days.txt`
The one file for what ends a day and what an evening at Tad's holds (`TidesendDays`; the plan is "The seven days" in `../plans/pilot-mentor.md`).
- **A new district:** `== day <district>`, with `steps:` (its main quest's steps), `over:` (the check that says its main quest is over) and `door:` (what he and Tad say about it at the
  door, in `lines/tad.txt`). Dusk over all of Tidesend, the lamp in Tad's window, the trail home and the morning all follow from it.
- **In its quest:** `goes_on()` and `next_step()` give `TadDay.HOMEWARD` while `TadDay.later_evening()`, and the scene that ends the day turns the light
  (`quay_quest.gd`, "thanks").
- **A new evening:** `== night <name>`, with `supper:` and `late:`. They come in the file's order, not the districts'. Only the bed has scenes of its
  own; the rest are staged by `TadSecondNight.later_night`. Once they run out, a night is Pip getting into bed.
- Two quests finished on one day are one evening. Nobody wakes up to another evening.
- With nothing else under way, the strip names the next district on the list.

## 2. Conditions that can never come true: `python3 tools/conditions/check.py`
Two seconds. Reads every check in `lines/`, `data/` and the code, and names the ones that can't pass: misspelt, nothing sets it, a talk nobody plays,
two that can't both hold, a `case:` that one above it always beats. `tests/test_conditions.gd` runs it, and plants one of each mistake to see that it still
finds them. Something right that waits for work not built yet goes in its `KNOWN`, with the reason.

## 3. The player who wanders: `python3 tools/run_tests.py --probes wander-1 wander-2 wander-day`
About two minutes, and every night on GitHub. It goes round the districts in any order, tries everything whether or not it is time, leaves half way, and
each time the run is saved, thrown away and loaded. Then it plays on until every day is over. It fails on: something the save forgot, a strip with
nothing on it, a talk that pays twice, an evening out of order, two of a one-off thing, or a story it can't finish. `wander-day` has new luck each day;
a failure names its seed, and `--seed=<n> --log` does exactly the same again.
- **A new district:** `acts()` lists what a player can try there, and `act(what)` tries one (`TownQuest`; the Quay's is the shortest to copy).
- It puts Pip where he needs to be, and its fights are won: it tests the story, not the walking (`playthrough-bot.md`) or the battles.
- **Better as we go:** when a bug in the story gets past it, teach it the thing it should have noticed.

## Gotchas
- **What a quest remembers goes in `KEPT`, and has no underscore** (2027-01-02): the wanderer calls out a plain `var` that isn't in it.
- **`[a, b] + OTHER` is an untyped array** (2027-01-02): given to a function that wants `Array[Dictionary]` it stops that function, and everything after it. In
  The Divide it meant the town never finished building if he came in from another district, and no test noticed. `append_array` keeps the type.
- **A timer outlives the district** (2027-01-02): a lambda on `create_timer` still runs after he has walked out. Ask `is_instance_valid` first.
- **The lamp evening waits for the flight** (2027-01-02): `dv_tad_lamp` says he has flown a plane that day, so it comes with the Sluice Works.
- **He can rest until night whenever he likes** (the user, 2027-01-02): "Pip's bed" in Tad's garage (`KartTown.rest`) sets `tidesend_late`, and again
  clears it. `TadDay.hour_now` reads it, under an evening that is due; a slept-on day clears it. A district that holds its own hour drops it in
  `hour_passed()` (the Quay).
- **The day moves on with the main quest** (the user, 2027-01-02): `TidesendDays.stage` is morning, day or golden by how many of `steps:` are
  done, and `tidesend.gd` fades to the later one once he is at ease. Day 1's steps are `== first divide`. A district with no `steps:` stays at midday.
