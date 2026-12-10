# Recipe: builds and the itch.io link

Making the web build and the Windows build, and putting the web one on itch.io. Why these two: `DECISIONS.md`, 2026-11-13.

## Once per PC
1. Install Godot 4.7.2's export templates, the official ones, version-matched to the editor. Use the editor's **Editor > Manage Export Templates**, or download `Godot_v4.7.2-stable_export_templates.tpz` from the 4.7.2-stable GitHub release. If you download it, check it against that release's `SHA512-SUMS.txt`. The game needs only `web_*`, `windows_*x86_64*`, `version.txt` and `icudt_godot.dat`. They go in `%APPDATA%/Godot/export_templates/4.7.2.stable/`.
2. The presets live in `export_presets.cfg`, which is committed: "Web" (single-threaded) and "Windows Desktop" (the game packed into the .exe, unsigned). Both skip `tools/` and `docs/`, and the creature kit and market test (`assets/creatures/`, `assets/screens/market_test/`, the lineup and crowd test scenes), which no slice screen uses. If a slice screen starts using the kit, take those out of the exclude filter, because the kit is loaded by path at runtime and a missing creature only shows when that screen runs.

## Build
Builds go to `Pip FF7/builds/`, next to the repo and never committed. On Mike's PC the console exe is in `C:\Games\Godot\`. From the repo folder:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Web" ../builds/web/site/index.html
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" "../builds/windows/Pip FF7.exe"
```

Then zip each one. For the web build, zip the *contents* of `site/` so `index.html` sits at the top of the zip: `../builds/web/pip-ff7-web.zip`. For Windows, zip the .exe: `../builds/windows/pip-ff7-windows.zip`.

## One-click builds
- **On the PC:** double-click `tools/build/build.bat`. It imports, exports both builds, zips them as above and opens `builds/`. It finds Godot as `C:\Games\Godot\Godot_v4.7*_win64_console.exe`; anywhere else, `set GODOT=<full path to the console exe>` in a terminal first and run it from there.
- **On GitHub:** the "Tests and builds" workflow (`.github/workflows/ci.yml`) runs `tests/run_tests.tscn` headless on Godot 4.7.2 for every push to main and every pull request, and shows a red cross on the commit if a test fails. On main it also exports both builds; open the run from the repo's Actions tab and download `pip-ff7-web-…` and `pip-ff7-windows-…` from its Artifacts (kept 14 days; GitHub wraps each zip in another zip). To build any branch, pick "Tests and builds" in the Actions tab, then "Run workflow".
- **In a cloud thread or on Linux:** `GODOT=<godot binary> tools/build/build.sh [out_dir]` does the same as the .bat (out_dir defaults to `../builds`). The workflow uses it too.
- The workflow checks out without LFS: only `.ogv` loops go through LFS and no screen uses one. When one does, set `lfs: true` in both checkout steps, or that screen builds black.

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
