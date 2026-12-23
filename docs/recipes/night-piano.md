# The piano that night

Pip alone on the Bandstand Green after the finale: he looks round, sits at a piano, and the player plays the song with him. Then he looks at the camera, waves, and goes on (THE-287).

- **Where it is in the story:** chapter `wk_night` in `lines/story.txt`, between `wk_murk` and `wk_road`. Trigger `night_piano` (`lines/story_3d.txt`) covers the whole village, so it starts by itself once the push is over. It sets `night_piano_done` and leaves Pip on the Green, still at night. `dream_of_her` follows at once (THE-245): he rests his eyes (he never sleeps), meets the woman in her bluebells (the `dream` step in `cinema3d.gd`) and opens them in `bluehour` light. That sets `dream_seen`, which ends the chapter.
- **The scene** is `== night_piano` in `lines/cutscenes.txt`: its shots, its two lines and its timing are all there. The `piano` step does the rest: `piano set <x,z>`, then `look`, `sit`, `play`, `wave`, `down`, `gone`, in that order.
- **The code** is in `scripts/night/`: `night_piano.gd` (the game and Pip's acting), `song_chart.gd` (the notes), `pip_pianist.gd` (his pose, laid over the idle loop; no clip and no change to his rig), `grand_piano.gd` (the piano, built from simple shapes).

## The music
- It plays the first of these it finds (`NightPiano.SONGS`): Pip's key track on a piano (`local_music/choir/piano_low.ogg`, `piano_mid.ogg`, `piano_high.ogg`), the frog choir's stems of it (`low`, `mid`, `high`: a pluck and a bell, not a piano), then the Brahms lullaby from the repo. The first two are private (`music.md`, "Pip's tune as three parts"), live in the Drive folder "Pip music" / `choir`, and are packed into Windows builds with the rest of `local_music/choir/`.
- The piano files come from `python tools/music/piano_stems_from_midi.py mystery-of-love_B_balanced_extended.mid local_music/choir` (the MIDI is in Drive, "Pip music" / `midi`).
- There's no chart to write. `SongChart` listens to the files while the scene fades in, and puts notes on the strongest strikes. The same song always gets the same notes. The arrows come first (9% of the song), then the buttons (to 18%), then both, with pairs from half way.
- Too many or too few notes: `gap` in `_load_song` (seconds between notes). Notes on wavering held sounds: `FLOOR` and `SUDDEN` in `song_chart.gd`.

## The rules of the game
- The buttons are X A Y B on a pad and J K I L on the keyboard, left to right. B is a note here, not a way out. The actions `piano_*` are made at run time.
- Nobody can fail and no score is shown. A missed note thins the tune; after six in a row it comes back whole, for anyone who would rather listen.

## Looking at it
```
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 10 \
  res://scenes/wickwater_3d.tscn -- --shot=/tmp/s --cutscene=night_piano --chapter=wk_night --square=BG.c --light=night \
  --play --every=1.2 --song=13 --flags=lm_welcomed,firefly_joined,wickwater_done
```
`--song=<seconds>` is how much of the song to play, by itself; a film goes round all the camera views in that time. Probes play 6 seconds. Tests: `-- only=night_piano`.

## Gotchas
- 2026-12-22: the lid of a grand opens to the player's right, so film from there (`FACING` 94). From the tail end the lid and the case hide Pip and his hands.
- 2026-12-22: sitting lifts his shoulders by 0.85 of his model's units. Give arm targets for the pose he is in, or a wave ends up as a fist under his chin.
- 2026-12-22: his arms are short (1.03 to the wrist). A hand beside his cheek needs x of about 1.2, just past the side of his head.
- 2026-12-22: checked against the key track's MIDI: 309 notes in 206 s, and nearly all within about 10 ms of a real one.
- 2026-12-23: a square lifts everything built into it onto the ground, so a piece that already set its own height ends up twice as high
  (the bluebell glade hung 1.5 m up). Give it `set_meta("noshift", true)`, as `_glade` in `district_3d.gd` does.
