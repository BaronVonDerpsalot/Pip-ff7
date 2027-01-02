# Recipe: Android builds

APKs for a phone or a Fire TV Stick. Web and Windows builds, the build check and the export gotchas are in `delivery.md`; when to make a phone build is in `../planning.md`, "Phone builds".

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
