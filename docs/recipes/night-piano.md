# The piano that night

Pip alone on the Bandstand Green after the finale: he looks round, sits at a piano and plays the whole song, very well, with nothing for the player to do but watch (DECISIONS, 2026-12-24). Then he looks at the camera, waves, says hi, and goes on (THE-287).
The game with notes to catch is only in `murk_push` ("The band" and "Against the murk", below).

- **Where it is in the story:** chapter `wk_night` in `lines/story.txt`, between `wk_murk` and `wk_road`. Trigger `night_piano` (`lines/story_3d.txt`) covers the whole village, so it starts by itself once the push is over. It sets `night_piano_done` and leaves Pip on the Green, still at night. `dream_of_her` follows at once (THE-245): he rests his eyes (he never sleeps), meets the woman in her bluebells (the `dream` step in `cinema3d.gd`) and opens them in `bluehour` light. That sets `dream_seen`, which ends the chapter.
- **The scene** is `== night_piano` in `lines/cutscenes.txt`: its shots, its two lines and its timing are all there. The `piano` step does the rest: `piano set <x,z>`, then `look`, `sit`, `play`, `gaze`, `wave`, `down`, `gone`, in that order. `wave &` runs on under his line, and `down` waits for his arm.
- **The code** is in `scripts/night/`: `night_piano.gd` (the performance, the game and Pip's acting), `song_chart.gd` (the notes), `pip_pianist.gd` (his pose, laid over the idle loop; no clip and no change to his rig), `grand_piano.gd` (the piano, built from simple shapes).

## The film (the night's own song)
When `local_music/choir/night_love.ogg` is there (5:19 of "Mystery of Love", private, made for this), the performance is a film cut to it: `NightFilm`, `scripts/night/night_film.gd`. Without it the shorter performance below plays, as before.
- **What happens:** a velvet curtain opens on the moon (bars 4 to 12), the notes wind up out of the strings (24), the piano leaves the ground on its own piece of the Green (40), up through lanterns (44), across the moon (57), through the cloud (61), sails on it (72), and at the loudest part has fireworks and rings of lanterns (87 to 96). Then nothing: the stars draw a leaf (97 to 103). He comes down (107), lands (116), and the lights go out one by one. A leaf comes down on his head.
- **It is told the time and shows what belongs there.** The song is exactly 100 beats a minute, so everything is written in bars of 2.4 s. `SHOTS` is the camera, `TRACKS` every number that changes (how high, how many lanterns, how much wind), `COLOURS` the sky, the cloud and the light. To move a moment, change its bar.
- **Space:** everything is in the piano's own space, and the whole of `NightPiano` goes up (`aloft`). Pip is put on the ground by `ground_y`, which adds it. The lanterns, blossom and notes are placed by their shaders (`film_*.gdshader`), so they cost no script time.
- **The moon is hung for each shot** (`moon`: degrees right of and above the middle of the picture, and its size). It isn't in one place, and nobody has ever minded that in a film.
- **Light:** it tints the village's own ambient and sun, and gives them back in `_exit_tree`. Pip isn't lit by lights but by what is in `FairyLights.lamp_lights`, so its two lamps are put in there, brighter than white.
- **To look at it:** the command in "Looking at it" with `--film-at=5,46,93 --film-to=/tmp/s` in place of `--song` saves a picture at each of those bars, and closes. `--film-at=all` takes two of every shot. `--song=40` runs the whole film in 40 seconds.
- **The song file** is on the user's PC and in the project files (`night-piano/choir/`), never in the repo. It has to be in `local_music/choir/` before a gift build is made: an update can't bring it.

## The performance without it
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

## The band
With its music on the machine, `murk_push` is the long version: the whole song, 5:19 (`scripts/night/murk_band.gd`, DECISIONS 2026-12-24). Pip starts alone and the notes the player lands pull in a frog on bass, the heron on cello, a badger with one drum, a goat on viola, a mouse on a pipe, everyone else singing, and the sleeping Organ. Without the files it is the short fight in "Against the murk", so a build without `local_music/` still works.
- **Very easy, and it can't be lost.** 55% of the notes since the last arrival (`ENOUGH`) brings the next one in on their bar; with none at all they come 4 bars late (`PATIENCE`). A press may be 0.24 s out. On easy, any arrow will do for an arrow and any button for a button.
- **A miss is felt at once and gone in half a second:** the tune drops out, the band is muffled, a wrong key sounds, everyone trips, the note's place shakes red, the rope of names at the top goes slack and the murk leans in. The next note caught mends it.
- **The shape,** in bars of 2.4 s: arrivals at 8, 16, 24, 32, 40, 48 and 80; one button on the beat from 72; the peak at 88; the murk puts the lights out at 96; everyone back for the last chorus at 108; the murk goes at 124 and he finishes alone. `TIDE` is the murk's strength, `BLAZE` the light, `VIEWS` the camera and `SAYINGS` the words, each by the bar.
- **The music** is `python tools/music/band_from_midi.py` (its header has the recordings to fetch). Who plays when is `PLAN`, how loud is `MIX`. It is all recordings of real players and a real crowd, long and joined up, with a drum that only keeps the beat. The piano is the star: the whole band together is held `UNDER` dB below it, moment by moment, the crowd is only a warmth at the back, and each string note stops as the next begins. Bells play only in the dark at bar 100: over a chorus they took the tune off the piano, and the user had them out. The first go, General MIDI with chords off the beat, was turned down ("super cheesy", "quite reggae").
- **Private files,** in `local_music/choir/`: `band_tune`, `band_under`, `band_bass`, `band_cello`, `band_drum`, `band_viola`, `band_flute`, `band_choir`, `band_organ` and `band_plonks` (all `.ogg`), and `band_song.json`. `night_love.ogg` from the same script is the whole song on the piano alone.
- **To look at it:** the command in "Against the murk" with `--song=<seconds>`, and `--song-from=<seconds>`, `--song-speed=<times>` and `--song-fumble=<n>` (misses the note on every nth beat). Tests use a made-up song (`MurkBand.rehearsal`).

## Against the murk
The game on the piano alone. It is how the murk is beaten, in `== murk_push` (`piano set <x,z> turn=<degrees> murk`; `foe` in the code). About 66 seconds of the song. Each note caught flies into the murk and pushes it back, each one missed lets it creep in, and eight in a row is a great push. Beaten, it ends on the next beat. Still standing when the song should end, the song goes on for up to 40 seconds with each note worth more, and then it goes down anyway: it can take longer but can't be lost.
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
- 2026-12-24: colours tuned on a cloud still in the Compatibility renderer came out milky in Forward+, which the PC runs: one sums what's on the screen, the other linear light. The film's shaders end in `as_seen` or `as_added` (`film_colour.gdshaderinc`) and get their colours as a Vector3 (`_raw`), so both look the same. A Color is turned linear on its way in, even with no `source_color`. Pip has the same trouble with the lamps near him: the film's own are deeper there (`_on_him`), and his eyes take little of them (`point_share` in `pip_toon.gdshader`), or they go grey.
- 2026-12-24: Forward+ stills can be taken in the cloud: `apt install mesa-vulkan-drivers`, point `VK_ICD_FILENAMES` at the `lvp` file in `/usr/share/vulkan/icd.d/`, and run with `--rendering-method forward_plus`.
- 2026-12-24: hiding the villagers once isn't enough in a five-minute song: their routines bring them out of their doors. `_keep_abed` puts them back every frame.
- 2026-12-24: his shut-eye pose leaves a slit of white from close by. `eyes_shut` 1.2 closes it (the turn goes a little past the blink's).
- 2026-12-24: the top of his head is 0.66 m over his head bone when he stands 1.03 m tall, so anything put on his head goes higher than it looks.
- 2026-12-24: in a cloud still of the real village, set the flag `cutscene:night_piano` if you start the scene by hand, or its trigger starts it a second time on top.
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
- 2026-12-24: fireworks and sky lanterns aimed at the houses are out of a low camera's picture. For a stage filmed from close by, 11 m behind it
  and 9 m up is where they show.
- 2026-12-24: the heron has no arm bones, so the kit's clips break on it. It uses the action `own`, and its cello's bow moves by itself.
