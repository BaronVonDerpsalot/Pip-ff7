# Recipe: a music video in the game's own world

The film in Extras (THE-300) is filmed inside 3D Wickwater by a script, so any shot can be changed and filmed again in
minutes. The rig is `tools/music_video/`; the game doesn't load it. The song, the frames and the film are private: they
never go in the repo (`extras.md`, "The private files").

## The steps
1. **Get the outline from the user first**, with times. It is theirs, and it replaces anything already planned.
2. **Map the song.** Find the tempo and the moment of the first real beat, then count in bars from there (this one: 140 BPM,
   bar 0 at 40.54 s). Every shot starts on a bar and everything in it happens on a beat, so nothing needs nudging later.
3. **Write the shot list as a table**: `SHOTS` in `film_shots.gd`, name to [first bar, how many bars]. Give each part of the song
   its own time of day, so the film visibly moves on.
4. **Scout.** `film.tscn -- out=DIR view=FILE` takes stills from a list of camera places; `cover=square` lists what stands where.
5. **Stage each shot** as a `_set_<name>` (once) and a `_do_<name>(t)` (every frame, worked out from the time alone).
6. **Look at contact sheets**, one row a shot, five frames across, at `every=14`. Fix, film those shots again, look again.
7. **Film it all** at every frame, then `python3 cut.py FRAMES SONG OUT.mp4 [WIDTH]`. Look at stills from the finished film.
8. **The user judges the rough cut.** Film the final at 1920x1080 only after that.

## The parts
- `film.gd` / `film.tscn`: the streets, the camera, the light, and what to hide. `film_shots.gd`: the film itself.
- `film_pip.gd`: a Pip for the film. `film_pose.gd`: poses laid over any clip (hero, strut, giggle, wiggle, sass...), each 0 to 1.
- `film_flock.gd`: hundreds of him at once. `cut.py`: frames, split screens, title, fades and song into one film.
- `poses.tscn` and `look.tscn`: sheets for judging a pose or the run before any shot uses it.

## Running it in the cloud
Forward+ on the software Vulkan driver, with its own screen; `--fixed-fps 24` so every run gives the same film:

    xvfb-run -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --rendering-method forward_plus \
      --fixed-fps 24 --resolution 960x540 tools/music_video/film.tscn -- out=/tmp/film serve=/tmp/ask

`serve=` keeps it open: write `shot=caught,sass every=14` to `/tmp/ask` and it films those, then waits. `film_shots.gd` is read
again each time; a change to the other scripts needs a restart (write `quit`).

A full film at 960x540 took about 80 minutes with two of these, near 1 to 2 frames a second between them. For a rough cut, film
with `every=2`: `cut.py` holds each frame for two, and nobody waits an hour.

## The final, on the user's PC
Film the 1080p final there, by Remote Control: about 5.6 frames a second, so 16 minutes for 3:41, against hours in the cloud.
Same command with the Godot console exe, `--disable-vsync --resolution 1920x1080` and `every=1`; keep the window open and not
minimised. Film at Max graphics with temporary settings, because his saved ones (full screen, Medium) change the picture.
Song and film live in `Pip FF7/private/`, frames beside it, outside the repo.

## Gotchas
- **The ffmpeg on that PC can't make the game's `.ogv`** (2026-12-23), and has no x264 either. The MP4 was made with the graphics
  card's encoder and the `.ogv` with Godot's own movie writer. `build.bat` converts with the same ffmpeg, so after changing
  `christine.mp4` remake `christine.ogv` by hand, or the build may fail to.
- **`every=` sticks** (2026-12-23): the server remembers it from the last ask, so a "full" run after a quick look came out one
  frame in twelve. Say `every=1`.
- **Two Godots at once, no more** (2026-12-23): a third ran the machine out of memory, or fell back to OpenGL and hung.
- **Keep the server open** (2026-12-23): the streets take 35 to 75 s to load, a shot a few seconds.
- **The town gets in the way** (2026-12-23): villagers wander into shot, their talk floats over their heads, doors have light
  beams, and tall grass grows up in front of the lens. `_clear_path`, `hide_marks` and `MOWN` deal with each.
- **Don't look a rooftop up at filming time** (2026-12-23): the answer changed with which houses had loaded, and he once stood
  behind the wrong one. Look it up once and write the place down.
- **Pip ignores the scene's light** (2026-12-23), so he glows at night. `tint` gives him the light of the hour.
- **A shot that looks empty usually has him behind something** (2026-12-23): check one full-size frame before moving the camera.
