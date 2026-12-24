# Recipe: the murk fight (keep the ring awake)

The turn before the toad's finale (THE-205). Nine people stand round the organ's pond; the murk keeps knocking them out and
Pip runs between them, farting to keep their energy up. While enough are awake the tune climbs; three verses and the push starts.

| What | Where |
|---|---|
| The sums (energy, blobs, verses, surge, easy mode) | `scripts/murk/murk_fight_rules.gd`, constants at the top |
| People, blobs, camera, sounds, the "Stuck?" card | `scripts/murk/murk_fight.gd` |
| Bars, arrows, song panel, shouts | `scripts/murk/murk_fight_hud.gd` |
| The people | three `organ_*` in `lines/story_3d.txt`, six more in `EXTRAS` in `murk_fight.gd` |

- It runs in chapter `wk_murk`, from the flag `murk_arrived` until all of Organ are `woken`; winning sets that, and the
  `murk_push` trigger does the rest. Finished verses are kept in the flag `murk_verses` (it survives a save).
- Too many asleep is a **surge**: the murk takes back this verse, Firefly's flash gives everyone some energy, and it carries on.
  Nothing restarts. After two surges, or 110 s on one verse, easy mode and "Skip this bit" are offered.
- Winning it only sets up the finale: the last blow is Pip's piano (`night-piano.md`, "Against the murk").
- The tune's stems and the edge of the murk follow how many are awake, so `murk_arrives` has no `track` step.
- While it is on: strollers are sent off, the minimap hides, the camera draws back until the whole ring is in view, Pip
  runs (his own run or walk comes back after), and a fart makes nobody sick. An npc entry marked `juggled` belongs to the fight, one marked `fled` is out of the way: other scripts skip both.

## Why Firefly eats it
Murk is wind gone bad. Firefly lives on Pip's wind, so she can eat it, but only if it holds still, and it only holds still for a
beat. It is said three times, a little more each time: `general_glimpse` (she ate a bit), `murk_arrives` (it has to hold still) and
`murk_push` (somebody has to stamp). The beat is the toad's NO, set up in `reed_row_foot`. Change one, change them all.

## Tuning
Change `LASTS` (seconds from full to asleep) and `EVERY` (seconds between blobs), one number per verse. Then run the bots:
```
godot --headless --path . res://tests/run_tests.tscn -- only=murk_fight
```
They print wins out of 20, surges and seconds. The aim is "possible but difficult": careful wins every time in about 90 s, ordinary
nearly always with a verse lost here and there, sloppy seldom, sloppy with easy mode always. A step of 1.5 s in `LASTS` and
0.3 s in `EVERY` took ordinary play from 19 wins in 20 to 7.

## Look at it
```
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 20 \
  res://scratch/murk_fight/shot.tscn -- --murk --shot=/tmp/m
godot --headless --path . --fixed-fps 60 res://scratch/murk_fight/shot.tscn -- --murk --arrive   # from the cutscene, no pictures
```

## Gotchas
- (2026-12-22) A bot "stuck" in open ground was a paused game: the "Stuck?" card had opened. Print `get_tree().paused` before
  looking for blockers. The card's clock now starts at Pip's first fart.
- (2026-12-22) At walking pace the third verse is a stalemate (3 minutes, no win), so the fight switches running on. Change Pip's
  speed and the fight changes with it: run the bots again.
