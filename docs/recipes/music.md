# Recipe: music

How the slice's music is made and how it reacts to the game. Decisions: DECISIONS, 2026-12-08 (slice music; the system approved, Olympus only a placeholder).

## How it works
- One track, Filmstro's **Olympus** (a slice placeholder; another track needs only new renders and loop numbers), rendered four times at flat slider settings: ambient (all down), uneasy (Depth up), alert (Momentum up), full (everything up). They live in `assets/music/olympus/` as `olympus_<state>.ogg`.
- `scripts/music.gd` (`Music`) plays all four as layers of one `AudioStreamSynchronized`, so they stay sample-locked, and blends them by a `level` from 0 (ambient) to 3 (full): neighbouring states crossfade, everything else is silent. It lives under the tree's root (`Music.ensure`, called by every `Screen`), so it plays on through screen changes, and eases back to ambient when nothing drives it.
- `scripts/mole_music.gd` (`MoleMusic`, a node on the marsh) drives it from the hypnotised mole: ambient beyond 12 Pip-heights, uneasy by 6, alert creeping in from 3.5 and full at his fart range (1.8, where a fart would wake him), then full from the fart through his waking lines and walk aside, held 4 s, then easing home. Distances are the villager's own measure (`Villager.pip_distance`). All the numbers are exports on the node.
- The loops are 64 beats at 62 bpm (61.94 s), cut from the same samples in each render, so a change of level never jumps the music.

## Making the loops again
1. Export each state from Filmstro as WAV (48 kHz stereo). Filmstro names every export "Ambient", so rename them as they come out. Keep the WAVs and the licence PDF in `../kept-assets/music/olympus/`, never in the repo (the licence names Mike).
2. Check the four are the same length; `make_loops.py` refuses if not.
3. `python tools/music/make_loops.py ambient.wav uneasy.wav alert.wav full.wav assets/music/olympus` (needs numpy and ffmpeg). Vorbis q5 gives about 1 MB per state.
4. The `.import` files set `loop=true`, `bpm=62`, `beat_count=64`; `Music` also sets `loop` in code, so a reimport can't break it.

A different track needs its own loop numbers (`START`, `LOOP_LEN` in `tools/music/make_loops.py`). They were found by matching mel spectrograms of all four renders against themselves for the repeat with the best match (Olympus repeats every 61.94 s; nothing longer matched well), then refining the length to the sample by waveform correlation.

## Gotchas
- **Filmstro renders fade in and out** (2026-12-08, M6): about a second of fade-in and seven seconds of fade-out, so the whole file can't loop. When adding a Filmstro track, cut a loop from the middle.
- **Win: Movie Maker records the game's audio in the cloud** (2026-12-08, M6): `xvfb-run ... godot --rendering-method gl_compatibility --write-movie out.avi -s probe.gd` wrote the mixed audio, so the blend could be measured (about -35 dB ambient to -22 dB full) and listened to without the PC. When checking sound from a cloud session, try this.

## Rhythm games: a recorded track in place of the generated tune
The rhythm prototypes (`scenes/rhythm/`) play generated ChipSynth tunes, and their charts are counted in beats, so a recorded track (a licensed Filmstro render, say) drops in without touching a chart:
1. Import the track (Ogg is best). In its import settings tick loop, and set BPM and beat count; set loop offset if the loop doesn't restart at 0. The looped part should be a whole number of bars.
2. Open the game's scene, select its root, and under "Recorded track" set `track`, plus `track_first_beat`: the seconds from the file's start to its first downbeat, where the game's beat 0 falls. `track_bpm` can stay 0 when the import has a BPM.
3. Run the tap-along calibration first, then play and listen: the frogs bob and the cues land on the track's beats.

The frog choir's croaks still sing the generated tune's chords (`CHORDS` in `frog_choir.gd`, C Am F G); a real track needs its own chords there or they clash.
