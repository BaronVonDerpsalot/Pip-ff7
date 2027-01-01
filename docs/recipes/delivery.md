# Recipe: builds and the itch.io link

Making the web build and the Windows build, and putting the web one on itch.io. Why these two: `DECISIONS.md`, 2026-11-13. Playable builds reach the user as a link that opens on his phone, never a big zip, and Christine only ever sees finished things.

## Once per PC
1. Install Godot 4.7.2's export templates, the official ones, version-matched to the editor. Use the editor's **Editor > Manage Export Templates**, or download `Godot_v4.7.2-stable_export_templates.tpz` from the 4.7.2-stable GitHub release. If you download it, check it against that release's `SHA512-SUMS.txt`. The game needs only `web_*`, `windows_*x86_64*`, `version.txt` and `icudt_godot.dat`. They go in `%APPDATA%/Godot/export_templates/4.7.2.stable/`.
2. The presets live in `export_presets.cfg`, which is committed: "Web" (single-threaded), "Windows Desktop" (the copy the user plays: the game packed into the .exe, unsigned, debug keys on) and "Windows Gift" (Christine's copy: the same files, debug keys off). Their `exclude_filter` lines are written by `tools/build/set_regions.py`, so change the lists there, never in the file.

## Build
Builds go to `Pip FF7/builds/`, next to the repo and never committed. On the user's PC the console exe is in `C:\Games\Godot\`. From the repo folder:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" ../builds/web/site/index.html
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "../builds/windows/Pip FF7.exe"
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Gift" "../builds/windows-gift/Pip FF7.exe"
```

Then zip each one. For the web build, zip the *contents* of `site/` so `index.html` sits at the top of the zip: `../builds/web/pip-ff7-web.zip`. For Windows, zip the .exe: `../builds/windows/pip-ff7-windows.zip`.

## One-click builds
(Build scripts lifted from the other account's draft PR 94. GitHub also builds both on every game push to main: `recipes/ci.md`.)
- **On the PC:** double-click `tools/build/build.bat`. It imports, exports both builds, zips them as above and opens `builds/`. It finds Godot as `C:\Games\Godot\Godot_v4.7*_win64_console.exe`; anywhere else, `set GODOT=<full path to the console exe>` in a terminal first and run it from there.
- **In a cloud thread or on Linux:** `tools/cloud_setup.sh --templates`, then `GODOT=$PWD/../godot/godot tools/build/build.sh [out_dir]` does the same (out_dir defaults to `../builds`; `ZIP=0` skips the zips, `CHECK=0` the check). Both exports take under a minute.

Each build also stamps the gift copy and keeps it in `../builds/gift-base/`, so it can be updated later (`updates.md`).

## What a build holds
- **The Windows builds: the Prologue and all of Wickwater, nothing else** (THE-238). The gate is on in them (export feature `christmas`, `recipes/release.md`), so later regions stay shut and the far road out of Reed Row ends on "to be continued". They leave out every painted screen but the four Prologue ones, the battle backdrops and battle test scenes, and unused creatures (the fight scene itself ships): about 320 MB, from 737 (it had crept back to 505; what to do about that: `loading.md`). A painting the 3D game still shows is listed in `KEEP_ART` in `set_regions.py`; rooms behind doors are found from `data/districts/`. New creatures and props ship by themselves.
- **The web build** (parked) still holds everything `release.json`'s `regions` opens.
- **Debug keys: on in every build until launch** (DECISIONS, 2026-12-12), except "Windows Gift", whose export feature `gift` turns them off (`DebugMenu.enabled`). With them off, a release export keeps the look-trial actions (F2 to F12) and the project's `debug_walk_area` (F) and `debug_live3d` (F3, the pad's Back) but with no keys (`LookTrial.keys_on`). The editor and `--export-debug` builds keep them. To get them in a release export, add `dev` to the preset's custom features.
- **Phone controls** (`scripts/touch_controls.gd`, added by ScreenChanger): a stick on the left half (a light push creeps), and Talk, Fart and Run buttons on the right, driving the same input actions as the pad. They show from the start in a phone's browser (`web_android`, `web_ios`), and anywhere else once the screen is touched. Run toggles only while Pip moves, as on the pad: hold the stick, then tap Run.
- **Renderer:** Windows builds run Forward+, web and phone builds Compatibility, so their colours differ a little (`renderer.md`).

## The build check
`python3 tools/build/check_build.py "../builds/windows/Pip FF7.exe"` (run by `build.sh` and by CI; about 3 minutes). It exists because the project folder has every file, so a probe run there can't see what a build is missing, and the story probe says PASS with no villagers in it.
- **Files:** follows every `res://` path and class name from the title on, plus every creature, prop and room the data names, and fails on any that is in the repo but not in the build. `--list` runs only this, in a second, and works on Windows (`build.bat` does it).
- **Runs:** plays the packed game itself on Linux with Godot's release template: the story, the main quest chain, the title, the Prologue, every minigame and the end card. It fails on a script error, a file that won't load, a FAIL line or a run that never finishes, and prints where the log is.
- **When it says a file is missing:** take it out of the DROP lists or add it to `KEEP_ART` in `set_regions.py`. Only if the game truly never opens it, add it to `ALLOWED` in the check, with why.
- It can't see looks, sound or frame rate, and it isn't Windows: play the .exe as well.

## Check before handing it over
- **Web:** start the `web-build` server in `.claude/launch.json` (it serves `../builds/web/site` on localhost:8060) and open it in the browser. The marsh and Pip should load, he should walk, and the console should show no errors.
- **Windows:** run the .exe. It opens a 1280×720 window on the title screen; start a game and walk the Prologue and Wickwater.
- **Both, Pip's looks:** walk him and check that he takes on the light at his feet, casts his own soft shadow (none on water), shows a reflection only inside water with a ring when he steps in, and, on the web build, hides behind the boardwalk and stream bridge posts (the Windows builds leave those screens out), and that reeds, willow fronds and water move.

## Android build
An APK for a phone or a Fire TV Stick on Fire OS (THE-328): the Prologue and Wickwater, both ARM chips, Compatibility renderer. By touch the stick moves through menus (an arrow key a push), Back is Esc, Menu is the pad's Start, Hint is Y, and at the piano the arrows and letters are tapped (`scripts/touch_controls.gd`). Not every screen has been played that way on a phone (THE-389). A new input that isn't move, talk, fart, run, cancel, menu or `what_now` needs a touch button of its own there.
- `GODOT=... ANDROID_HOME=... tools/android/build_apk.sh <keystore> [out.apk]` makes a debug test copy. It builds from a copy of the repo, so the ETC2/ASTC setting and the "Android" preset never reach `project.godot`, `export_presets.cfg` or Christine's Windows build.
- `build_apk.sh --gift <keystore> [out.apk] [save folder]` makes her copy: release export, debug tools off, named "Pip FF7". A save folder (her PC's `%APPDATA%\Godot\app_userdata\Pip FF7\saves`) is brought over on the first start (`tools/android/seed_save.gd`), without writing over anything on the phone.
- Private music goes in only if `local_music/` is in the folder built from, which a fresh cloud clone lacks.
- **Updates:** build again and install over the top; saves stay. It must be signed with the same keystore, or the old app has to be removed first, which loses the saves. Her copy's keystore is `android/christine.keystore` in the hsm project's files. Keep a copy on the PC; never commit it. Her copy also updates itself over the internet (`updates.md`, "Her phone"); a new APK is needed only for what a patch can't change.
- A cloud thread has a JDK. Get `platform-tools` and `build-tools;35.0.1` with `sdkmanager` (the command-line tools zip from dl.google.com), and `android_*` from the export templates.
- About 500 MB. A project file over that is refused ("File too large", 2026-12-28): `PIP_ARM64_ONLY=1` leaves out the 32-bit code, which a modern phone never uses (a Fire TV Stick does).
- `PIP_APP` and `PIP_TITLE` make a test copy an app of its own, for when the key on the phone's copy isn't to hand. Without `dl.google.com`, Ubuntu's `apksigner`, `zipalign` and `adb` packages linked into an SDK-shaped folder do.
- **When to make one:** `../planning.md`, "Phone builds". Not after every job.
- **One scene as a small app** (2026-12-27): `build_apk.sh --only <scene> <id> <name> <keystore> <out.apk> [extra files]`. The Divide is about 85 MB and takes about a minute:
  `--only res://scenes/grey/the_divide.tscn pipdivide "Pip Divide 4" <keystore> pip-divide-4.apk 'data/town_maps/*' 'lines/*' 'assets/houses/tidesend/*'`. `tools/android/slim.py` works out what the scene needs; name anything it opens by a built-up path as an extra. The busy town needs `'assets/creatures/<name>/*'` for each creature in `TownCrowd.LOOKS` and `'assets/creatures/_clips/*'`. The tenement test needs `'assets/houses/tenement_test/*'` as well, and has a button to The Divide. Give each build the next number in its name and its file name ("Pip Divide 4", `pip-divide-4.apk`): he once reinstalled the same file without a way to tell. The Divide shows the name and time for ten seconds when it opens. It also leaves a `.pck`: put it beside a copy of the `linux_debug.x86_64` template with the same name, and run that with the scene's own `-- --check` to prove nothing is missing. Parse errors before the import step are only the first run without a class list.
- **The Divide with its kart race** (Pip Divide 8, 2026-12-27, about 105 MB) needs these extras on top: `'assets/audio/places/*' assets/audio/ambience/lake_lapping.ogg
  assets/audio/skim/plop.ogg 'data/kart/*' 'assets/creatures/{hedgehog,otter,frog_slim,newt}/*'` (one argument each) `'assets/creatures/_clips/*' assets/pip/fart.wav 'assets/audio/pip/*' assets/ui/ui_theme.tres data/minigames/spots.json`.
  Before sending it, run the `.pck` left beside it with the editor binary from an empty folder (`--main-pack <pck> --script <probe.gd>`): that is how the missing menu theme showed.
- **The Divide with its people** (Pip Divide 9, 2026-12-27) needs these on top of the race's: `'assets/creatures/{frog,frog_granny,teeterlow,mouse_child,squirrel_gent,squirrel_lady,tadpole,firefly_real}/*'`
  (one argument each; `frog/skins/*` too), `'assets/portraits/*' 'assets/voice/*' 'scripts/fluid/*' assets/audio/rooms/knock.ogg`.
- **The Divide with its garage** (Pip Divide 10, 2026-12-27, about 145 MB): the same extras as Pip Divide 9, nothing more.
- **The Divide with its quest and its song** (Pip Divide 12, 2026-12-27): on top of those, `'assets/audio/rooms/*' 'assets/audio/pokes/*' assets/audio/skim/skip_1.ogg assets/audio/town/whumph.ogg
  assets/music/screen_music.json 'local_music/tracks/divide/*' 'local_music/sfx/*'`. The song and private sounds are copied into `local_music/` first (`music.md`). The Android templates come out of the same
  export templates `.tpz` (`android_debug.apk`, `linux_debug.x86_64`), which `cloud_setup.sh --templates` leaves out.
  Several threads make these: look in the project files' `android/` and the memory note for the next free number just before building, and never copy over a file that is there (2026-12-27: one copy replaced another's for a minute).
- **The Divide with Tad's first day** (Pip Divide 13, 2026-12-28): on top of those, `'assets/creatures/tad/*' 'assets/creatures/tad/skins/*' 'assets/houses/tad/*'`.
- **Tidesend, with districts joined** (Pip Divide 14, 2026-12-28): the scene is now `res://scenes/grey/tidesend.tscn`, which opens each district by a path in `joins.json`. So on top of all those, name
  each one's scene and script: `scenes/grey/the_divide.tscn scenes/grey/strand_road.tscn scenes/grey/strand.tscn scripts/towns/the_divide.gd scripts/towns/strand_road.gd scripts/towns/strand.gd`.
- **The Divide with its landscape and Posy's cart** (Pip Divide 16, 2026-12-28, about 160 MB): on top of those, `'assets/houses/posy/*' 'local_music/tracks/vespa/*'`.
- **Tidesend with its road fights** (Pip Divide 17, 2026-12-28, about 170 MB): on top of those, `'assets/creatures/murk_blob/*' 'data/battle/*' 'data/battle/foes/*' 'data/battle/groups/*' 'assets/combat/backdrops/marsh/*'
  scenes/combat/turn_based.tscn scripts/combat/turn_fight.gd 'assets/pip/live3d/*' assets/screens/marsh/marsh_willow_bg.jpg 'assets/music/olympus/*'`. To check it, run `scratch/road_fights/strand.gd` against the `.pck` (`--main-pack <pck> --script`): the
  first try went black, because Christine's exclude list left the fight's scene out. A one-scene build no longer uses that list (`add_preset.py`).
- **Pipdoku as a phone app** (2026-12-27): portrait, touch only, `scripts/pipdoku/pipdoku_app.gd` on top of the badger's sudoku.
  `build_apk.sh --portrait --only res://scenes/pipdoku/pipdoku_app.tscn pipdoku2 "Pipdoku <n>" <keystore> pipdoku-<n>.apk 'assets/pipdoku/*'
  'assets/audio/pip/*' assets/pip/fart.wav 'lines/*' 'assets/minigames/platformer/kenney/*.ogg*' 'assets/new_models/sym_*' 'assets/new_models/ice_cream_cone*'
  'assets/fonts/alegreyasans/*'`.
  Without the last two the symbols fall back to the plain built shapes, with no error. About 87 MB.
  Pip's suggestions are always right and a wrong symbol goes red even where it fits, unlike the badger's rock. Look at it with
  `tools/pipdoku_probe/look.gd`. Pipdoku 1 (id `pipdoku`) was signed with wgv's key; from 2 on the id is `pipdoku2` and the key is
  m35's (`android/m35-test.keystore` in its project files), so 2 sits beside 1 and later ones install over 2.
- **The full copy no longer fits by itself** (2027-01-01): arm64 only it was 537 MB, and the project files stop at exactly 524,156,928 bytes,
  leaving a cut-off file behind. Building from a copy of the clone with `assets/houses/tenement_test` deleted (only the debug menu's test
  town uses it) gave 519 MB, so the next one will need more cut. Signed with wgv's `android/debug.keystore`, app id `com.pipster.pipff7jan`.
- **Screenshots of an APK without a phone:** unzip its `assets/`, run the Linux editor binary with `--path` on that folder under `xvfb-run`,
  `--rendering-method gl_compatibility`, and send an `InputEventScreenTouch` to bring up the touch buttons.
- **Gotcha** (2026-12-25): a `.gdignore` in a folder keeps it out of the export even when `include_filter` names it.

## itch.io
- Upload the web zip as an HTML game and tick "This file will be played in the browser". Use a 1280×720 viewport with the fullscreen button on, and leave "SharedArrayBuffer support" off, since the build is single-threaded.
- Keep the page private: Draft (secret link) or Restricted (password). Christine only gets finished products (`DECISIONS.md`).
- The Windows zip can go on the same page as a download.

## Downloads
`preprocessing/_inbox/` is unsorted browser downloads (Chrome saves there). Never import from it; only from named `preprocessing/<name>/` folders. Whoever uses a download moves it into its `<name>/` folder first.

## Gotchas
- **Export to `index.html`, then zip it yourself** (2026-11-13, M3): exporting straight to a `.zip` path didn't make a zip. Godot wrote loose files and saved the HTML page under the `.zip` name.
- **A browser doesn't see the pad until a button is pressed** (2026-11-13, M3, from Godot's web export docs). Press a pad button before using the stick. Button mapping can also differ between browsers, so if the pad misbehaves, try another browser or the Windows build.
- **Windows warns about the unsigned .exe** (2026-11-13, M3): SmartScreen shows a blue warning the first time. Click "More info", then "Run anyway".
- **Tapped keys don't walk Pip in the browser pane** (2026-11-13, M3): repeated key taps sent from the browser tools left Pip standing still, because he reads keys held down from frame to frame. When testing the web build in the browser pane, send `keydown`, wait about a second, then `keyup` to the canvas from `javascript_tool`.
- **Computer use finds the .exe by its file name** (2026-11-13, M3): asking for "Pip FF7" failed, while "Pip FF7.exe" (the process name) worked. Its `hold_key` then walked Pip in the window. When checking the Windows build with computer use, request access to `Pip FF7.exe`.
- **A hidden browser pane runs the web build at about 3 fps** (2026-11-20, M5): with the pane hidden, a one-second key hold moved Pip only a fraction of his normal distance. When the pane is hidden, toggle run with Shift and hold keys longer, or show the pane first.
- **Grab the canvas to inspect the web build** (2026-11-20, M5): pane screenshots come back at 800×450, too small to judge the shadow or ripples. When you need detail, grab `canvas.toDataURL()` inside a double `requestAnimationFrame` from `javascript_tool`, then draw crops (or a two-frame difference) onto an overlay canvas and screenshot that. The difference of two frames shows the shadow and shader motion plainly.
- **No need to clear `site/` before exporting** (2026-11-20, M5): `rm` on `../builds/web/site/*` was blocked by Claude Code's safety check. The export overwrites the same file names anyway, so export over the old files.
- **A cloud thread can export both builds headless** (2026-12-09, side track): with Godot 4.7.2 and its templates from the GitHub release (`recipes/godot.md`), `--export-release "Web"` takes seconds after a second `--import`. Serve `site/` with `python3 -m http.server` and open it in Playwright's Chromium with `--use-angle=swiftshader --enable-unsafe-swiftshader`. It runs, but at about 4 fps on the software renderer, so use it for errors and screenshots, never for frame rate.
- **Touch positions reach `_input` on the canvas already** (2026-12-10, slice build): in the web build, `InputEventScreenTouch.position` is in 1920x1080 canvas space with the letterbox taken off, so applying the viewport's final transform again put the stick about 150 px left. When probing touch with `Input.parse_input_event`, do the opposite: feed window coordinates (`get_viewport().get_final_transform() * canvas_pos`). With CDP touches in Playwright, remember the letterbox when turning canvas points into CSS pixels.
- **An artifact can host the web build, split into text parts** (2026-12-10, slice build): publish_files caps a file at 32 MiB and won't serve `.bin`, so `index.wasm` and `index.pck` go up as base64 `.txt` parts of 22 MB raw, and a script added to `index.html` patches `fetch` to join them on load. It took three publishes (64 MiB a call) and plays on the user's phone at https://claude.ai/artifact/2MZvW8WMWWzHPvWK2xssfJ. When rebuilding, re-split from the new `site/`, copy `"fileSizes"` from the new `index.html` into the patched one, and republish every part. `python3 tools/build/web_to_artifact.py ../builds/web/site <out dir>` makes the files; publish them from a folder under `/home/user` (publish_files refuses `/tmp`). itch.io stays the route for anyone but the user.
- **Web music stuttered on a phone until the layers became plain players** (2026-12-10, slice build): a single-threaded web build plays plain OGG/WAV players through the browser's own audio ("Sample" playback), but mixes anything it can't hand over, such as an AudioStreamSynchronized, itself every frame, and that stuttered. `Music` now uses four plain players on the Web. When adding audio, keep web sounds to plain streams on plain players, with no bus effects or generators. The stutter has nothing to do with the Claude page frame, and itch.io would have done the same.
- **Web build size: 265 MB to 114 MB pck, and what holds it** (2026-12-19, THE-166): the Web preset now leaves out dev screens, unused houses and creatures, and the painted Wick screens except `market_square/bg.jpg`, and the big painted backgrounds, motion plates, house jpgs and creature textures import as lossy (`compress/mode=1`, quality 0.8) instead of lossless. Results: `index.pck` 265 to 114 MB, `index.wasm` 40 MB (the stock template, 10 MB gzipped; the pck gzips to about 106 MB, because the textures are already compressed). The Wickwater probe passes from the exported pck: `godot --headless --main-pack site/index.pck res://scenes/wickwater_3d.tscn -- --probe` (about 3 min, prints PASS/FAIL, and any `Failed loading` line means a file was excluded that a script loads). To find where bytes are, list the pck (header v3: dir offset at byte 32, then path, offset, size, md5, flags per file) and map `.godot/imported/` names back through the `.import` files. Things to remember: an `exclude_filter` entry beats an `include_filter` one, so keeping one file from an excluded folder means excluding its siblings by name (the 7 interior `_bg.jpg` files are kept this way; `m1_toad_interior_day_01` is still out). Never set lossy on masks, depth maps or palette lookups (`creatures/palettes/`, `frog_areas.png`). Still big: music 21 MB, Pip's two 2048 textures 5.6 MB (VRAM), props 11 MB, creature glbs 21 MB. Engine-side options that need the editor: ETC2/ASTC import and a custom template without unused modules.
- **Release templates refuse `--main-pack` and a scene on the command line** (2026-12-21, THE-238): 4.7's are built without path overrides. Put the pack beside the template under the same name (`pip` and `pip.pck`; an .exe with the pack inside works under that name too), and open a scene with `-- --open-scene=res://...` (`scripts/renderer_relaunch.gd`). `check_build.py` does both.
- **Test a build with the release template, not the editor binary** (2026-12-21, THE-238): the editor binary has the `editor` feature even when it runs a pack, so anything that asks for it behaves as in the project.
- **A creature a script names must be in the build** (2026-12-22): the murk fight used `murk_blob`, which `DROP_CREATURES` in `tools/build/set_regions.py` left out, so the blobs were missing from the exported game only. The file check now follows `creature = "..."` in scripts too. A run that "stopped with code -6" or "-11" after `Pages in use exist at exit` crashed in Godot's own shutdown with no graphics, not in the game; the check lets only that through. It follows the `cast` lines in `lines/cutscenes.txt` too, since the general (`general_dark`) was missing from his own scene (2026-12-23, THE-295).
- **"Stopped with code -11" beside FAIL lines isn't a second bug** (2026-12-23): the check looks for `PROBE RESULT PASS`, so a run with one failed check reads as a crash, because the no-graphics renderer often crashes while closing. Read the FAIL lines first.
- **A painting hung in a room must be in `KEEP_ART`** (2026-12-23, THE-307): `picture("<screen>")` in `scripts/rooms/` builds its path from the name, so four walls in the sweet shop and the cat's room were bare in the package only. The build check now follows them.
- **A built game holds only the imported sound, not the `.ogg`** (2026-12-24): `FileAccess.file_exists("res://...ogg")` is false in it, so the private
  one-off sounds were silent in the packaged game only. Ask `ResourceLoader.exists` first, then the raw file.
- **Simple graphics restarts the game with an argument** (2026-12-24): a check that takes any argument for a probe turned autosave and saving on
  closing off for that player. Ask `RendererRelaunch.players_run()`.
- **Python on Windows reads files as cp1252** (2026-12-24): `build.bat` stopped at the file check on the user's PC over one byte. Name
  `encoding="utf-8"` in every tool that reads the repo.
- **Try a build without touching the real saves** (2026-12-24): start it with `APPDATA` set to an empty folder, and it keeps its own `user://` there.
