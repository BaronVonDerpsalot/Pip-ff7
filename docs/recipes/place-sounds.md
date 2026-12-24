# Recipe: what a place sounds like (THE-312)

`scripts/place_sounds.gd` (`PlaceSounds`) gives Wickwater and the Prologue's valley and marsh their own sounds. The crowd and the lake are `crowd-ambience.md`; the music is `music.md`.

## How it works
- **Loops** (`LOOPS`): each belongs to spots on the map, is full near one, gone by `far` metres, and comes from that side. `TOWN` lists Wickwater's squares by name for each loop; ponds and pools add `trickle`. The Organ snores only while it's hushed, and the bluebells sound only while the light is in them (`when`).
- **Single calls**: birds and pigeons by day, croaks near water, an owl in the evening. In the Prologue the frogs' own pool has the croaks (`FrogChorus`), so `frogs` is off there. `SmallWildlife` says when a bird takes off or a frog jumps, for the wings and the plop.
- **Levels**: 7 dB down under a conversation, nearly silent during a staged game, 6 dB up while the music rests, only wind in the murk. It pauses with the town when Pip goes indoors.
- **Footsteps**: `district_3d.gd`'s `_ground_kind()` says `stone`, `boards`, `dirt`, `grass`, `mud` or `water`, and `GROUNDS` in `scripts/pip_sounds.gd` says which files, pitch and loudness that is.
- **A line that makes a sound**: `LineSounds` (`scripts/line_sounds.gd`) lists narration words and the sound that comes with them, such as the pot that rings, with the music sinking for it.

## Change it
- **Another square**: add its name to `TOWN`. **Another loop**: a file in `assets/audio/places/`, a line in `LOOPS`, and its spots.
- **Another recording**: a line in `places()` in `tools/audio/make_ambience.py`, then run it on the folder of Freesound previews with `places` last, and add the source to `docs/audio/sources.md`. The wind, the Organ, the marsh frogs, the bluebells and the pot are made from nothing by `tools/audio/make_place_sounds.py`.
- **Private sounds** in `local_music/sfx/` still win for `night_crickets`, `marsh_frogs` and the steps.

## Gotchas
- **Checked by numbers only** (2026-12-23): in a probe the places sit 14 to 24 dB under the music (about 2 dB by the reeds, where the track is quiet). Nobody has judged them by ear yet.
- **Finding a clean cut without ears** (2026-12-23): a spectrogram (`ffmpeg` `showspectrumpic`) shows voices, cars and bumps at a glance, and a 10 ms loudness curve gives each step's or call's start. The cloud needs `freesound.org` and `cdn.freesound.org` allowed.
- **Measure a level in the game** (2026-12-23): put an `AudioEffectRecord` on the `Effects` and `Music` buses, stand Pip somewhere, record 3 s and take the RMS. It works with `--headless`.
