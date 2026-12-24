# The piano that night

Pip alone on the Bandstand Green after the finale: he looks round, sits at a piano and plays the whole song, very well, with nothing for the player to do but watch (DECISIONS, 2026-12-24). Then he looks at the camera, waves, says hi, and goes on (THE-287).
The game with notes to catch is only in `murk_push` ("Against the murk", below).

- **Where it is in the story:** chapter `wk_night` in `lines/story.txt`, between `wk_murk` and `wk_road`. Trigger `night_piano` (`lines/story_3d.txt`) covers the whole village, so it starts by itself once the push is over. It sets `night_piano_done` and leaves Pip on the Green, still at night. `dream_of_her` follows at once (THE-245): he rests his eyes (he never sleeps), meets the woman in her bluebells (the `dream` step in `cinema3d.gd`) and opens them in `bluehour` light. That sets `dream_seen`, which ends the chapter.
- **The scene** is `== night_piano` in `lines/cutscenes.txt`: its shots, its two lines and its timing are all there. The `piano` step does the rest: `piano set <x,z>`, then `look`, `sit`, `play`, `gaze`, `wave`, `down`, `gone`, in that order. `wave &` runs on under his line, and `down` waits for his arm.
- **The code** is in `scripts/night/`: `night_piano.gd` (the performance, the game and Pip's acting), `song_chart.gd` (the notes), `pip_pianist.gd` (his pose, laid over the idle loop; no clip and no change to his rig), `grand_piano.gd` (the piano, built from simple shapes).

## The performance
- **The shots** are `SHOTS` in `night_piano.gd`: each is one slow move (where from and to, looking at what, how wide), and the next is a cut on the nearest beat. The first grows out of wherever the scene left the camera; the last comes to rest with the song. About 11 seconds each (`SHOT_SECONDS`), so the private track gets all 17 and the lullaby 8, spread through the list. `share` makes one longer, `eyes` and `head` pose his face for it.
- **Skip** is small, in the bottom black bar: Cancel, or a click. It goes straight to the last shot, and he still says hi.
- Every strike in the song presses its key, and the clear ones leave the strings as a spark. The fireflies gather as it goes on.
- Seeing every shot takes about two minutes: "Looking at it", with `--song=34 --every=1`.

## The music
- It plays the first of these it finds (`NightPiano.SONGS`): Pip's key track on a piano (`local_music/choir/piano_low.ogg`, `piano_mid.ogg`, `piano_high.ogg`), the frog choir's stems of it (`low`, `mid`, `high`: a pluck and a bell, not a piano), then the Brahms lullaby from the repo. The first two are private (`music.md`, "Pip's tune as three parts"), live in the Drive folder "Pip music" / `choir`, and are packed into Windows builds with the rest of `local_music/choir/`.
- The piano files come from `python tools/music/piano_stems_from_midi.py mystery-of-love_B_balanced_extended.mid local_music/choir` (the MIDI is in Drive, "Pip music" / `midi`).
- That script also retimes the MIDI: a note within 34 ms of the tune's own pulse (0.1385 s a tick, 108 beats a minute for this track) is moved on to it, and the beats are struck a little harder. No note is dropped.
- There's no chart to write. `SongChart` listens to the files while the scene fades in, finds the beat and follows it to the end, and asks for notes on the beats: every other beat at first, each one from 12% of the song, and from a third in the stronger notes half way between two. The same song always gets the same notes. The arrows come first (9% of the song), then the buttons (to 18%), then both, with pairs from half way.
- Too many or too few notes: `EVERY_BEAT`, `BETWEEN` and `stands_out` in `song_chart.gd`. Easy mode has fewer beats and nothing between. A song with no beat to be found gets its strongest strikes instead (`_write`).
- To see a chart: `scratch/night_piano/chart.gd`.

## The rules of the game (only against the murk)
- The row is laid out as a pad: the arrows in a cross on the left, the buttons in a diamond on the right (J K I L on the keyboard; the pad letters follow Options > Controls > Pad buttons, `GameSettings.pad_button_name`). The right-hand button is a note here, not a way out. The actions `piano_*` are made at run time.
- Presses that all land early or all late are the screen's or speakers' delay: the judging moves to them, up to 90 ms (`_learn`).
- Nobody can fail and no score is shown. A missed note thins the tune; after six in a row it comes back whole, for anyone who would rather listen.

## Against the murk
The game is how the murk is beaten, in `== murk_push` (`piano set <x,z> turn=<degrees> murk`; `foe` in the code). About 66 seconds of the song. Each note caught flies into the murk and pushes it back, each one missed lets it creep in, and eight in a row is a great push. Beaten, it ends on the next beat. Still standing when the song should end, the song goes on for up to 40 seconds with each note worth more, and then it goes down anyway: it can take longer but can't be lost.
- How much has to be caught: `ENOUGH` (the share of the notes) and `GIVES_BACK` (what a miss undoes). Where the murk stands: `MURK_STRONG` and `MURK_BEATEN`.
- He sits in the gap in the crowd with his back to the murk, and is filmed from over the pond, so the murk stands over him.
- To look at it: `--cutscene=murk_push --chapter=wk_murk --square=OC.c --light=murk --at=0,200 --wake=organ_1,organ_2,organ_3 --flags=lm_welcomed,firefly_joined,murk_arrived,cutscene:murk_arrives,cutscene:general_glimpse`, with the rest as below.

## Looking at it
```
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 10 \
  res://scenes/wickwater_3d.tscn -- --shot=/tmp/s --cutscene=night_piano --chapter=wk_night --square=BG.c --light=night \
  --play --every=1.2 --song=13 --flags=lm_welcomed,firefly_joined,wickwater_done
```
`--song=<seconds>` is how much of the song to play, by itself; a film goes round all the camera shots in that time. Add `cutscene:festival_lights,cutscene:general_glimpse,cutscene:dream_of_her` to the flags, or those play too. Probes play 6 seconds. Tests: `-- only=night_piano`.

## Gotchas
- 2026-12-22: the lid of a grand opens to the player's right, so film from there (`FACING` 94). From the tail end the lid and the case hide Pip and his hands.
- 2026-12-22: sitting lifts his shoulders by 0.85 of his model's units. Give arm targets for the pose he is in, or a wave ends up as a fist under his chin.
- 2026-12-22: his arms are short (1.03 to the wrist). A hand beside his cheek needs x of about 1.2, just past the side of his head.
- 2026-12-22: checked against the key track's MIDI: 309 notes in 206 s, and nearly all within about 10 ms of a real one.
- 2026-12-23: a square lifts everything built into it onto the ground, so a piece that already set its own height ends up twice as high
  (the bluebell glade hung 1.5 m up). Give it `set_meta("noshift", true)`, as `_glade` in `district_3d.gd` does.
- 2026-12-24: "presses land off the beat" was not lag. The notes sat within 10 ms of a real strike, but the loudest strikes were chosen and in
  picked guitar half of those fall between the beats. Check a chart against the beat, not only against the sound.
- 2026-12-24: from the piano's tail the music stand and the lid's prop hide his face, and closer than about 1 m the camera is inside his
  head. The moon stands north-north-west (-0.42, 0.36, -1): to have it beside him, film from the south and look a little left of him.
