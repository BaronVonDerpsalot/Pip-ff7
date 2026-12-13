# Recipe: builds and the itch.io link

Making the web build and the Windows build, and putting the web one on itch.io. Why these two: `DECISIONS.md`, 2026-11-13. Playable builds reach the user as a link that opens on his phone, never a big zip, and Christine only ever sees finished things.

## Once per PC
1. Install Godot 4.7.2's export templates, the official ones, version-matched to the editor. Use the editor's **Editor > Manage Export Templates**, or download `Godot_v4.7.2-stable_export_templates.tpz` from the 4.7.2-stable GitHub release. If you download it, check it against that release's `SHA512-SUMS.txt`. The game needs only `web_*`, `windows_*x86_64*`, `version.txt` and `icudt_godot.dat`. They go in `%APPDATA%/Godot/export_templates/4.7.2.stable/`.
2. The presets live in `export_presets.cfg`, which is committed: "Web" (single-threaded) and "Windows Desktop" (the game packed into the .exe, unsigned). Both skip `tools/` and `docs/`, and the creature kit and market test (`assets/creatures/`, `assets/screens/market_test/`, the lineup and crowd test scenes), which no slice screen uses. If a slice screen starts using the kit, take those out of the exclude filter, because the kit is loaded by path at runtime and a missing creature only shows when that screen runs.

## Build
Builds go to `Pip FF7/builds/`, next to the repo and never committed. On the user's PC the console exe is in `C:\Games\Godot\`. From the repo folder:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" ../builds/web/site/index.html
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "../builds/windows/Pip FF7.exe"
```

Then zip each one. For the web build, zip the *contents* of `site/` so `index.html` sits at the top of the zip: `../builds/web/pip-ff7-web.zip`. For Windows, zip the .exe: `../builds/windows/pip-ff7-windows.zip`.

## One-click builds
(Build scripts lifted from the other account's draft PR 94. GitHub also builds both on every game push to main: `recipes/ci.md`.)
- **On the PC:** double-click `tools/build/build.bat`. It imports, exports both builds, zips them as above and opens `builds/`. It finds Godot as `C:\Games\Godot\Godot_v4.7*_win64_console.exe`; anywhere else, `set GODOT=<full path to the console exe>` in a terminal first and run it from there.
- **In a cloud thread or on Linux:** `GODOT=<godot binary> tools/build/build.sh [out_dir]` does the same (out_dir defaults to `../builds`). Get the binary and only the templates the presets use (`web_nothreads_*`, `windows_*_x86_64*`, `version.txt`, `icudt_godot.dat`) from the 4.7.2-stable release on github.com/godotengine/godot-builds, check them against its `SHA512-SUMS.txt`, and unzip the templates into `~/.local/share/godot/export_templates/4.7.2.stable/`. Copy the repo without `.git` to `/tmp` first, since the import dirties tracked files. Both exports take under a minute.

## What a build holds
- **Slice only:** both presets leave out the bulk screens (`h1_` to `h3_`, `m1_`, `r12_`, `r23_` scenes and their `assets/screens/` folders), the screen index and `tests/`. That took the web download from about 139 MB to 84 MB. It boots into the marsh (the project's main scene). When a bulk screen joins the slice, take its prefix out of the exclude filter, or its exit fades to an error.
- **Debug keys: on in every build until launch** (DECISIONS, 2026-12-12; `DebugMenu.KEEP_IN_RELEASE` is the one flag, set it false for the final build). With it false, a release export keeps the look-trial actions (F2 to F12) and the project's `debug_walk_area` (F) and `debug_live3d` (F3, the pad's Back) but with no keys (`LookTrial.keys_on`). The editor and `--export-debug` builds keep them. To get them in a release export, add `dev` to the preset's custom features.
- **Phone controls** (`scripts/touch_controls.gd`, added by ScreenChanger): a stick on the left half (a light push creeps), and Talk, Fart and Run buttons on the right, driving the same input actions as the pad. They show from the start in a phone's browser (`web_android`, `web_ios`), and anywhere else once the screen is touched. Run toggles only while Pip moves, as on the pad: hold the stick, then tap Run.
- **Renderer:** the project already uses Compatibility (OpenGL / WebGL 2) on every platform, so the Web, Windows and editor builds draw the same way. The old note that cloud screenshots differ in colour came from Forward+, which the project no longer uses.

## Check before handing it over
- **Web:** start the `web-build` server in `.claude/launch.json` (it serves `../builds/web/site` on localhost:8060) and open it in the browser. The marsh and Pip should load, he should walk, and the console should show no errors.
- **Windows:** run the .exe. It opens a 1280×720 window on the marsh.
- **Both, Pip's looks:** walk him and check that he takes on the light at his feet, casts his own soft shadow (none on water), shows a reflection only inside water with a ring when he steps in, hides behind the boardwalk and stream bridge posts, and that reeds, willow fronds and water move on every screen.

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
- **An Android export needs ETC2/ASTC import turned on** (2026-12-09, side track): without Project Settings > Rendering > Textures > VRAM Compression > Import ETC2 ASTC, the export stops with a configuration error. The phone isn't in the slice, so it stays off for now. A debug APK of the slice is about 128 MB.
- **Touch positions reach `_input` on the canvas already** (2026-12-10, slice build): in the web build, `InputEventScreenTouch.position` is in 1920x1080 canvas space with the letterbox taken off, so applying the viewport's final transform again put the stick about 150 px left. When probing touch with `Input.parse_input_event`, do the opposite: feed window coordinates (`get_viewport().get_final_transform() * canvas_pos`). With CDP touches in Playwright, remember the letterbox when turning canvas points into CSS pixels.
- **An artifact can host the web build, split into text parts** (2026-12-10, slice build): publish_files caps a file at 32 MiB and won't serve `.bin`, so `index.wasm` and `index.pck` go up as base64 `.txt` parts of 22 MB raw, and a script added to `index.html` patches `fetch` to join them on load. It took three publishes (64 MiB a call) and plays on the user's phone at https://claude.ai/artifact/2MZvW8WMWWzHPvWK2xssfJ. When rebuilding, re-split from the new `site/`, copy `"fileSizes"` from the new `index.html` into the patched one, and republish every part. `python3 tools/build/web_to_artifact.py ../builds/web/site <out dir>` makes the files; publish them from a folder under `/home/user` (publish_files refuses `/tmp`). itch.io stays the route for anyone but the user.
- **Web music stuttered on a phone until the layers became plain players** (2026-12-10, slice build): a single-threaded web build plays plain OGG/WAV players through the browser's own audio ("Sample" playback), but mixes anything it can't hand over, such as an AudioStreamSynchronized, itself every frame, and that stuttered. `Music` now uses four plain players on the Web. When adding audio, keep web sounds to plain streams on plain players, with no bus effects or generators. The stutter has nothing to do with the Claude page frame, and itch.io would have done the same.
