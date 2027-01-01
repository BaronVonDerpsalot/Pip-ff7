# Recipe: music

How the slice's music is made and how it reacts to the game. Decisions: DECISIONS, 2026-12-08 (slice music; the system approved, Olympus only a placeholder).

## How it works
- `scripts/music.gd` (`Music`) is a layered, adaptive engine. A **track** is a folder of stems plus a `track.json` (`scripts/music/music_track.gd`, `MusicTrack`, documents every field): fixed `bpm`, `beats_per_bar`, `loop_beats`, `first_beat` (where beat 0 falls in the files), the stems, the **moods** and the **stingers**. All stems play as layers of one `AudioStreamSynchronized`, so they stay sample-locked.
- Moods are stem mixes in order from calm to intense (explore, tension, battle by convention). That order is a ladder: `level` 0 is the first mood, and between two whole levels each stem's gain crossfades linearly between the two mixes.
- Three ways to steer it: `set_mood("battle")` crossfades from the next bar (or `"beat"`, `"phrase"`, `"now"`) over the track's `fade_beats`, timed on the music, and stays there. `drive(level)` every frame holds it at a point on the ladder and eases back to the set mood once you stop. `play_stinger("danger")` lands the stinger's hit on its next beat or bar (a `pickup_beats` lead-in starts that much early) and ducks the music under it by `duck_db`.
- **Two more, for stems** (THE-365). `shape("talk", {"beat": 0.1})`, called every frame while something is true, keeps only so much of each part from the next beat, and lets go by itself; any number multiply, and each can muffle (a low-pass on the Music bus). `stop_band()` stops everybody dead, then brings them back one at a time on the beat. A shape names jobs, not files: `parts` in `track.json` says which stems are the `beat`, `low`, `body` and `tune`.
- Time comes from `BeatClock` (the rhythm games' clock, PR 42) following Music's own player (`BeatClock.follow`). Scheduling uses `audio_time()`, where the mix is, so frame timing doesn't move a stinger. A stinger that starts a frame late is skipped in by that much, so its hit stays on the beat.
- One Music lives under the tree's root (`Music.ensure`, called by every `Screen`), so it plays on through screen changes. It starts on Olympus; `play_track("res://assets/music/<track>/track.json", fade)` switches, keeping the mood of the same name.
- Olympus (`assets/music/olympus/`) is four flat Filmstro renders, ambient, uneasy, alert and full. Each mood plays one of them, so it blends exactly as before. `scripts/mole_music.gd` (`MoleMusic`) drives it from the hypnotised mole: ambient beyond 12 Pip-heights, uneasy by 6, alert from 3.5, full at his fart range and through his waking, then easing home. The combat spikes drive it to battle.
- `assets/music/placeholder/` is synthesised stems (pad, pulse, drums, brass at 96 bpm) and three stingers, made by `tools/music/make_placeholder_stems.py`, with no licence. It stands in until real Filmstro stems arrive.
- `scenes/music_lab.tscn` (F6) is for listening: left and right change mood on the next bar, up and down pick a stinger, talk (E or A) plays it, fart (Q or X) switches track. It shows bar and beat, each stem's level and what fired when. `Music` prints every scheduled and fired event as `[Music <time>]`.

- `borrow(path)` lets something short take the music over and `give_back()` puts the place's own back, playlist and all. Fights use it (`FightMusic`).
- **Fight music** (THE-151): `FightMusic` follows how the fight is going, `even`, `well`, `badly` or `wire` (both sides at 30% health or less), and changes on a beat. The lines are its constants.
  - Now it plays a stand-in, `assets/music/olympus/fight.json`: Olympus's renders as four moods, with a heartbeat of our own (`tools/music/make_heart.py`) on the wire.
  - The road's fights have a pool of their own (below, "Tidesend's other districts, and the road's fights"). What follows is for all the other fights.
  - **To put the real one in:** cut the Uppbeat pack with `python3 -I tools/music/cut_stems.py <unpacked pack> local_music/tracks/fight --start .. --bpm .. --beats ..`. That's all: it wins over the stand-in wherever it is on the machine. The `parts` it writes decide who plays when (`FightMusic.PARTS`): everybody when it's going well, a quieter tune when even, no tune and soft drums when badly, drums and bass alone on the wire. For a finer mix, give its `track.json` moods called `even`, `well`, `badly` and `wire`, and those are used instead.
- The victory tune (`assets/music/victory/victory.ogg`) is our own: `tools/music/make_victory.py` writes it, an 8 second fanfare and then a loop from 8.0 s (`Combat.VICTORY_LOOP`).

## Adding a Filmstro track
1. In Filmstro, keep the tempo fixed and export **stems** (or flat renders at fixed slider settings, as Olympus is), WAV 48 kHz stereo. Keep the WAVs and the licence in `../kept-assets/music/<track>/`, never in the repo.
2. Cut every stem to the same loop at the same samples (`make_loops.py`, with the track's own loop numbers, below). The loop should be a whole number of bars and start on a downbeat. Otherwise, set `first_beat` to the seconds where the first downbeat falls.
3. Copy `assets/music/placeholder/track.json` into the track's folder and fill in the bpm, loop length, stems, moods and stingers. `tests/test_music.gd` checks that every `track.json` reads cleanly and that every stem is exactly one loop long.
4. Play it in `scenes/music_lab.tscn`: changes should land on the bar, and stingers on their beat.

## Gisa: the band minigame's stems
Gisa (`assets/music/gisa/`) is a Filmstro track exported as four instrument stems (percussion, plucked strings, strings, tuned percussion), one per frog in `scenes/minigames/band_awake.tscn`. The game sets each stem's volume itself from how awake its frog is, so the moods in its `track.json` are only there to keep `MusicTrack` and the tests happy. The source WAVs and licences are in `../kept-assets/music/Filmstro/Stem minigame/`.
- 80.36 bpm, a 72-beat loop (2,580,500 samples, 53.76 s) starting 1.75 s in. 72 beats was the best repeat by spectrogram match (0.85; 32 and 56 beats came close). The length was refined by waveform correlation of the mix; percussion and tuned percussion match the seam at 0.93 to 0.97, the strings don't (-0.1), so the one-second crossfade carries them. If the seam sounds wrong by ear, try a 56-beat loop from 7.75 s.
- Remake: `python tools/music/make_loops.py --track gisa --start 1.75 --len 2580500 --names percussion,plucked,strings,tuned <the four WAVs in that order> assets/music/gisa`.
- Its downbeat is unmeasured, as Olympus's was: `first_beat` is 0. Nothing in the minigame waits on the bar.

## Making the loops again
1. Export each state from Filmstro as WAV (48 kHz stereo). Filmstro names every export "Ambient", so rename them as they come out. Keep the WAVs and the licence PDF in `../kept-assets/music/olympus/`, never in the repo (the licence names the user).
2. Check the four are the same length; `make_loops.py` refuses if not.
3. `python tools/music/make_loops.py ambient.wav uneasy.wav alert.wav full.wav assets/music/olympus` (needs numpy and ffmpeg). Vorbis q5 gives about 1 MB per state.
4. The `.import` files set `loop=true`, `bpm=62`, `beat_count=64`; `Music` also sets `loop` in code, so a reimport can't break it.

A different track needs its own loop numbers (`START`, `LOOP_LEN` in `tools/music/make_loops.py`). They were found by matching mel spectrograms of all four renders against themselves for the repeat with the best match (Olympus repeats every 61.94 s; nothing longer matched well), then refining the length to the sample by waveform correlation.

## The Divide's two banks (private tracks)
`scripts/towns/divide_music.gd` (`DivideMusic`): the Duchess's bank plays the pool `divide_duchess` (Indian), the Archduke's `divide_archduke` (French, the bank Pip arrives on), and Tad's evening `uppbeat_night`, all in `screen_music.json`. **To swap a song or add one**, change that list. Without the files it does nothing.
- They are different songs at different tempos, so they never play together. The change comes 7 m past the middle of the water (`GIVE`): one song fades out and then the other fades in (`FADE`, `swap_pool`'s `parted`), each side picks its song up where it left off, and a line says whose side he is on, with or without the tracks.
- Both sides keep their own songs after the bridge lands. The music still holds its breath while it falls.
- A race changes nothing about who has which bank, whoever wins: it has its own song, and then the bank Pip is on gets its own back.
- It replaced one song split into two halves (Swings & Roundabouts, PR 810 to 916).
- Talking and murk turn a whole recording down and muffle it. A track cut into stems with `parts` has its beat and tune taken out instead.
- Check it, and the road's and its fights' music: `scratch/divide_music/pools.tscn` (its first lines say how; `-- --none` for a machine without the tracks). `film.tscn` films The Divide's part.

## Tidesend's other districts, and the road's fights
- A district plays what `screens` in `screen_music.json` says for its scene (`strand_road`: `uppbeat_road`), when it opens and when Pip crosses into it. One built next door stays quiet until then. Only Tidesend's districts extend `grey_town.gd`, so the old game isn't touched.
- Fights opened by `RoadFight` pick from `uppbeat_fight`, never the same twice running. Every other fight keeps `local_music/tracks/fight` or the stand-in, so **a pack put in `tracks/fight` changes the old game's fights too**.
- A track in that pool that is a whole recording follows the fight only by loudness and a low-pass (`FightMusic.WHOLE`). Cut it with `cut_stems.py` into the same folder and it follows by instruments, with nothing else to change.
- There is no night on the road, and in The Divide only Tad's one evening, so the night pool's tracks are in the road's pool as well.

## The race's song (private stems)
`scripts/kart/kart_music.gd` (`KartMusic`), made by every `KartRace`, plays the track named by `music` in `data/kart/<course>_race.json`, an id in `screen_music.json`. Without the file it does nothing and the town's song plays on.
- **To swap the song:** cut another pack, add its id to `tracks`, and change that one word. Its `track.json` needs `parts` called `beat`, `low`, `body`, `tune` and `lead` (what joins, from last place to first).
- Vroom Vroom Vespa was made with `python3 tools/music/cut_stems.py <unpacked pack> local_music/tracks/vespa --start 4.0656 --bpm 120.6 --beats 224 --stems drums,bass,guitar,piano,other --gain piano=2,other=2.6`, then the `parts` by hand. Ready-made: project files, `music-choir-private/tracks/vespa/`.
- `Music.hurry(to)` plays the music faster, and as much higher. Call it every frame, like `shape`. The clock counts the track's own seconds, so beats still hold.
- Check it: `scratch/divide_music/race.tscn` races on autopilot and prints every change (`--pace=`, `--wet=`, `--sound`); `check_race.py` beside it fits the stems to the recording.

## Private sound effects (Uppbeat)
A private sound does nothing until it is in `local_music/` on the PC: one left only in a project's files is never heard (2026-12-22).

`Sfx` (`scripts/sfx.gd`) plays `local_music/sfx/<name>.ogg` if it is there and is silent if not. Uppbeat files never go in the repo (their licence bans redistributing the audio). Masters: the user's downloads (also Drive "Pip music" / `uppbeat`); `python tools/audio/make_uppbeat_sfx.py <downloads> local_music/sfx` cuts and levels them (run it on the PC: without this folder he hears none of them, 2026-12-22). Wired: `menu_click`, `quest_complete`, `marsh_frogs`, `fireworks`. A Windows build carries them only if the presets' `include_filter` lists `local_music/sfx/*`.

## Gotchas
- **A song read on the spot holds the game still** (2027-01-01): 100 ms in the cloud, near half a second on a laptop. The pool, `give_back` and lists now read on another thread while the old song plays on (`_play_soon`); `play_track`, `play_track_once` and `borrow` still read at once, for scenes that count beats. A test that looks at a song just asked for must wait until `music._requested` is null.
- **ffmpeg's `-ac 1` is 3 dB louder when it is fed floats** (2026-12-27): it doesn't scale its mono down then. When cutting stems to mono, average the two sides yourself (`cut_stems.py` does), or drums and bass come out hot.
- **Filmstro names every stem's WAV after the first stem** (2026-12-10, band minigame): all four Gisa zips held a file called "Gisa Percussion.wav", but the audio differed (checked by md5). When unzipping Filmstro stems, go by the zip's name, never the WAV's.
- **Win: a recording checks the timing to the millisecond** (2026-12-09): `--write-movie out.avi --fixed-fps 60` with a tester autoload that fires stingers and a mood change at off-beat moments. Onsets were then found in the AVI's audio with ffmpeg and numpy, measured from the music's first sample. With the pad turned almost off, the stinger hits and the first battle kick landed within 10 ms of their beat. When the engine's timing changes, try this again.
- **Olympus's downbeat is unmeasured** (2026-12-09): an onset fold of the full render at 62 bpm found no clear beat phase (peak 1.2 times the mean), so `first_beat` is 0. Olympus has no stingers, so nothing depends on it yet. Before giving it stingers, find the downbeat by ear in the music lab.
- **Filmstro renders fade in and out** (2026-12-08, M6): about a second of fade-in and seven seconds of fade-out, so the whole file can't loop. When adding a Filmstro track, cut a loop from the middle. A pool track is `make_loops.py --track <name> --start 2 --len <(seconds - 11) * 48000> --names main <wav> assets/music/<name>`, loudness-matched first (`ffmpeg -af loudnorm=I=-18`), with the three moods all `main`.
- **Win: Movie Maker records the game's audio in the cloud** (2026-12-08, M6): `xvfb-run ... godot --rendering-method gl_compatibility --write-movie out.avi -s probe.gd` wrote the mixed audio, so the blend could be measured (about -35 dB ambient to -22 dB full) and listened to without the PC. When checking sound from a cloud session, try this.

## Rhythm games: a recorded track in place of the generated tune
The rhythm prototypes (`scenes/rhythm/`) play generated ChipSynth tunes, and their charts are counted in beats, so a recorded track (a licensed Filmstro render, say) drops in without touching a chart:
1. Import the track (Ogg is best). In its import settings tick loop, and set BPM and beat count; set loop offset if the loop doesn't restart at 0. The looped part should be a whole number of bars.
2. Open the game's scene, select its root, and under "Recorded track" set `track`, plus `track_first_beat`: the seconds from the file's start to its first downbeat, where the game's beat 0 falls. `track_bpm` can stay 0 when the import has a BPM.
3. Run the tap-along calibration first, then play and listen: the frogs bob and the cues land on the track's beats.

The frog choir's croaks still sing the generated tune's chords (`CHORDS` in `frog_choir.gd`, C Am F G); a real track needs its own chords there or they clash.

## The tunes the minigames play (2026-12-22)
| Game | Music | Where |
|---|---|---|
| Keep the Band Awake | Gisa's four stems (Filmstro) | `assets/music/gisa/` |
| The Frog Choir | "Frere Jacques", a round in three stems, 100 bpm | `assets/music/nursery/jacques_*.ogg` |
| Dance-off | the market's track, 90.02 bpm, first bar at 1.187 s (private; without it, a made-up groove) | `local_music/tracks/market/` |
| Mushroom stacking | Lajuda, then Kiwano from level 3 (Filmstro), each in three strengths | `assets/music/lajuda/`, `assets/music/kiwano/` |
| The Cypress Banks sneaks | our own spy tune, 112 bpm, six stems and three stingers that follow how nearly he is seen (`tools/music/spy_tune.py`) | `assets/music/spy/` |
| Lullaby Tiptoe | Brahms' Lullaby, 3/4, 76 bpm | `assets/music/nursery/brahms_lullaby.ogg` |

**Music that builds with the play** (mushroom stacking): export a Filmstro track at Low, Medium and Max, cut the same loop from all three (`make_loops.py`, same `--start` and `--len`), and play them together in one `AudioStreamSynchronized`, fading between them with `set_sync_stream_volume`. They stay in step because it is one stream. Level them there, not in the files: Low came out 9 to 12 dB quieter than Max. The source zips are in `../kept-assets/music/Filmstro/mushroom stacking/`.

The nursery tunes are public domain, typed in and rendered with the FluidR3 soundfont (MIT) by `tools/music/nursery_tunes.py`, so they may be shipped. To swap in a recording: a steady tempo, its bpm and the second of its first downbeat (`RhythmStage3D`'s `clock.use_track`); the choir needs three stems of equal length, the band four.

## Pip's tune as three parts (private, for the piano scene)
The frog choir used to sing Pip's key track. It now belongs to the piano scene after the finale (`night-piano.md`), which was saved for as "a very special cinematic that uses the current Frog Choir track", so no minigame plays it. That scene plays a piano version, made by `tools/music/piano_stems_from_midi.py`.
- The tune is a MIDI transcription of a ripped CD track, so the MIDI and the stems are **never committed**: `local_music/` is git-ignored. Masters are in the private Drive folder "Pip music" (`midi/` and `choir/`), which every account's Drive connector reaches. Keep it out of web builds and the public repo.
- Making the MIDI: Basic Pitch (`pip install "basic-pitch[onnx]"` in a **Python 3.11** venv; 3.13 fails building numpy) with `--onset-threshold 0.4 --frame-threshold 0.2 --minimum-note-length 90 --minimum-frequency 80 --maximum-frequency 2200`, then each note rings up to 0.6 s longer without crossing the same pitch's next onset. The user judged this "B balanced" version nearly bang on. Thinning it (merging same-pitch re-hits, dropping weak mid notes) "lost too much": don't.
- Making the stems: `python tools/music/choir_stems_from_midi.py tune.mid local_music/choir` (low below MIDI 55, mid 55 to 71, high 72 and up: 1,281, 3,296 and 1,064 notes for the first track).
- The band for the murk fight and the full-length piano (`tools/music/band_from_midi.py`) come from a second MIDI of the same song, private in the same way: `night-piano.md`, "The band".

## District music: plain recorded tracks per screen (private)
Most regions have no fights, so their music is whole recorded tracks, not stems. `assets/music/screen_music.json` says which track each screen plays (scene file name -> track id -> `track.json`); `ScreenMusic.apply` (called from `Screen._ready`) asks `Music.play_track_once`, which fades from the old track over `fade_seconds` and ignores a screen asking for the track already playing, so a whole district keeps one track. A screen not listed, or whose track isn't on this machine, leaves the music alone. Move a track by editing the json.
- The tracks are ripped CD recordings: private, so they live in the git-ignored `local_music/tracks/<id>/` (`main.ogg` + `track.json`) and in the private Drive folder "Pip music" / `ripped`, never in the repo or a public web build. Make them with `python tools/music/make_plain_tracks.py local_music/tracks organ=file.mp3 market=file.mp3 ...` (needs ffmpeg; it loudness-matches each to about -16 LUFS and loops the whole file).
- `Music._load_stem` falls back to `AudioStreamOggVorbis.load_from_file` for an `.ogg` the editor hasn't imported, so a freshly copied `local_music/` plays at once.
- **Pip's farts and footsteps in 3D** (`scripts/pip_sounds.gd`): `local_music/sfx/fart.ogg`, `step_wood.ogg` (squares and streets) and `step_grass.ogg` (meadow and marsh) win over the repo's sounds, with numbered takes (`step_wood_2.ogg`) picked at random. Every screen and minigame takes its fart from `PipSounds.fart_stream()`, the next in a shuffled rotation (all heard before any repeats) of the private takes and the repo's short CC0 ones (`assets/audio/pip/fart_N.ogg`, `tools/audio/make_farts.py`) together; one sung to a note uses `tuned_fart()`, which leaves the short ones out. They're private (Uppbeat, copied from the project files' `music-choir-private/sfx/`) and packed into Windows builds. The repo's steps are synthesised stand-ins (`tools/audio/make_step_sounds.py`). Which ground takes which steps is `place-sounds.md`.
- **Pools, so no place loops one track** (THE-284): `pools` in the json lists track ids per pool, and `Music.play_pool` plays them in turn: a track stays for whole times through, at least 90 s, then it fades right out, the music rests for 18 to 32 s (`POOL_REST_S`, THE-312) so the place itself is heard, and the next comes in. Crossing into another district doesn't end a rest; a scene asking for its own track does. `wickwater` is Estuary, Lotis and Autumn (Filmstro renders in `assets/music/`, so every build has them); `marsh` is Olympus and Lotis, used only where its playlist's tracks are missing. A pool id works wherever a track id does; `screen_prefixes` gives every `m1_` screen the marsh pool.
- **Playlists play in order** (2026-12-24): a `playlists` entry with a pool's id wins over the pool (`Music.play_list`): each track once through, the next crossfading in over the last `list_fade_seconds`, no rest, round again. `marsh` is `marsh_own` ("A Shine Upon Inkwater Marsh") then `sky` ("A Yearning for the Sky", `local_music/tracks/sky/`), so the Prologue hears those two and nothing else.
- **3D Wickwater** has no screens, so `DistrictMusic` (`scripts/district_music.gd`, ticked by `district_3d.gd`) plays `district_pool` everywhere, and a district with its own recorded track (`districts`) plays that on arrival, then takes turns with the pool (until 2026-12-25 it was only every third change, about 8 minutes of unbroken play, so it was hardly heard and the three pool tracks came round and round). It acts only after Pip has stood 1.5 s on another district's square or street. In a district with no track of its own, a pool track already playing carries on; a rest is never broken. Set `district_music.held = true` while something else (a festival) owns the music.
- **Fades are equal power** (linear gain on a sine and cosine), 8 s. The earlier fade ran in dB, which left both tracks near silent half way and sounded like a cut.
- **The marsh frogs have a place** (`FrogChorus`, the Prologue's 3D walk): frogs and notes on one pool, louder as Pip nears, the music ducking. A sound he is asked to listen for needs something to walk to.
- **A hum Pip is following ducks the music** (`Music.hush`, called every frame by `StoryHum`): up to 16 dB down right beside it.
- The 3D marsh and the Prologue's marsh screens play the `marsh` pool, the end card `exit`, the credits `credits`; the title fades to silence. A minigame with `"own_music": true` in `data/minigames/spots.json` gets silence, and the district's pool starts again when Pip is back.
- **The Windows build carries the tracks** only if `local_music/` is filled on the machine that builds it (both Windows presets list `local_music/tracks/*` and `choir/*`; the Web preset excludes `local_music/*`). CI has no `local_music/`, so its builds can't leak them. A cloud thread gets ready-made copies from the project files, `music-choir-private/` (`tracks/` -> `local_music/tracks/`, the three `.ogg` -> `local_music/choir/`). Win (2026-12-22): `--export-pack "Windows Desktop"` then `--main-pack` with the scene logged the organ track playing from the pack, no export templates needed.
- The old painted marsh screens are left out on purpose: the mole's music (`MoleMusic`) steers Olympus's moods there.
- Plain tracks loop the whole file (an abrupt jump at the end; fine for now). The tempo is a nominal 60 bpm, so nothing beats-synced should use them.
- Cloud check (2026-12-18, THE-176): Organ Courtyard started its track, the next Organ screen didn't restart it, Market Square faded to its own, and a screen with no track left it playing. The Drive connector can't download files over 10 MB: "I Was the Sun" (11 MB) needs a smaller copy.
