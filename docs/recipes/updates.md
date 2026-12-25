# Recipe: updating Christine's game

The gift build (the "Windows Gift" export) updates itself (THE-268). On each start it asks the public repo's
`gift-updates` release for `update.json`. If that names a newer patch for her exact build, the game downloads it
in the background and uses it from the **next** start. A patch holds only the changed files. Saves are in
`user://saves/` and are not written; a copy is put in `user://saves_before_<version>/` before a new patch first runs.
Code: `scripts/updater.gd` (first autoload), `tools/build/update.py`.

## Once, when she is given the game
1. Build with `tools/build/build.bat` on the PC. It stamps the gift copy and keeps it in `../builds/gift-base/`.
2. The moment you know which copy she has: `python tools/build/update.py given` (newest kept), or name the very file she
   was given: `given "E:\Pip FF7.exe"`. Without that exact copy no update can be made for her, so don't empty
   `../builds/gift-base/`, and back that one file up somewhere else.

The `gift-updates` release needn't exist until the first update: until then her game asks, hears no, and carries on.

## Send an update
1. On the PC, be on a checkout holding only what she should see (a patch is everything that differs from her build).
2. Double-click `tools/build/send_update.bat`. It makes the patch, plays her game with it (every minigame, the quest chain and
   the story: a script that only breaks later in the game stops it here), says how big it is, and sends it **only when
   you type SEND**. With the `gh` program signed in it uploads by itself and makes the release the first time; without
   it, it opens the right page and folder and says what to drop where. Then it checks the page has both files.
3. She gets it by starting the game, closing it, and starting it again. The title says "Something new is ready" when it
   is downloaded and "Something new has arrived" once it is in, with the day of the update small underneath.

The two halves by hand: `update.py patch`, then `update.py send`. An agent may run `patch` freely, but `send` (or any upload
to that release) only with the user's yes for that very update.
Each patch is made against her original build, so she only ever needs the newest one.

## Her phone (Android)
The same updater, with its own builds and manifest (`update-android.json` on the same `gift-updates` release).
1. `build_apk.sh --gift` (`delivery.md`, "Android build") stamps the APK and keeps `<stamp>.pck`, `.json`, `.commit` and any
   saves in `PIP_ANDROID_BASE` (`../builds/android-base`; in the hsm cloud project, `/mnt/project-files/builds/android-base`).
2. Once she has that APK: `python3 tools/build/update.py given <stamp> --android`.
3. An update: `python3 tools/build/update.py patch --android` (needs Godot, its Linux release template and the same
   `local_music/` as her build, but no Android SDK). Sending needs the user's yes, as on PC. From a cloud thread, which
   can't upload releases with `gh release`, give him `builds/updates-android/`'s two files to drop onto the release page.
- She gets it by closing the game fully (swiped away) and opening it, twice. A patch that breaks the start closes the
  game instead of restarting it, and the next start is without it.
- 2026-12-25: a patch with no changes still holds the converted scenes (about 0.1 MB): their bytes differ each export. Harmless.
- Tested on Linux with the Android pack and a local release page. Not yet tried on a phone.

## What a patch can't change
Project settings, input keys, autoloads and `updater.gd` itself are read before the patch is in place. They need a
new full build (and `given` again). The patch script says when one of them differs. So `updater.gd` must be right in the
build she is given, and the title may only use what it has there (`changed`, `note`, `version`, `told()`).

## It is public
The release is downloadable by anyone, like the repo. The script stops if a patch would hold `local_music/` files,
whose licence may not allow that (`--allow-music` overrides). Patches are not signed: whoever can publish a release
on the repo can change her game. The address is baked into her build, so making the repo private or renaming it stops updates.

## When it goes wrong
A new patch is on trial for its first 6 seconds. A script error or no screen in that time drops it, restarts the game
and goes back to the last good one; so does failing to get that far twice. A dropped version is never fetched again,
so publish a new one. Offline, a junk manifest, a bad checksum, a half download or another build's patch all leave
the game as it was. To undo by hand, delete `%APPDATA%\\Godot\\app_userdata\\Pip FF7\\updates\\`.
Closing the game early on is not a failure and gives the try back; a crash or a kill does count.

## Test it without publishing
- `python tools/build/test_updater.py ../builds/gift-base/<base>.exe` plays a kept build against a pretend release page:
  a good update, a newer one, a broken one, two crashes, closing early, no internet, nothing published, junk, a wrong
  checksum, half a download, another build's patch.
- **GitHub does it on a real Windows machine** (`.github/workflows/updater.yml`) whenever the updater or its tools change:
  builds a gift copy, runs those cases on the .exe, makes a patch and plays the game with it. It uploads nothing.
- By hand: serve `../builds/updates/` (`python -m http.server 8765` in it) and start her copy with
  `"Pip FF7.exe" -- --update-url=http://127.0.0.1:8765/update.json`. Start twice.

## Gotchas
- **A script that doesn't parse leaves its node with no script at all** (2026-12-22, THE-268): looking at the nodes
  says all is well. The trial listens with a `Logger` (`OS.add_logger`) for script errors instead.
- **`load_resource_pack` from the first autoload is early enough** (2026-12-22): later autoloads and new
  `class_name` scripts come from the patch, tested with the release template and an exported .exe's pack.
- **With no graphics, the packaged game crashes on Windows after it has closed** (2026-12-23, THE-268, code 0xC0000374), as on
  Linux with the 3D village up. `check_build.py` passes such a run only if the game had said `CLOSING`.
- **Close a file by hand before awaited code moves it** (2026-12-23, THE-268): the first updater never installed anything on
  Windows. The function that checked the download had returned, but its local `FileAccess` was still open when the
  caller renamed the file, which Linux allows and Windows doesn't. All ten cases passed on Linux; only the Windows job
  showed it.
- **A patch deletes what the checkout lacks** (2026-12-23, THE-268): `--export-patch` marks every file her build has and this
  checkout doesn't as removed. From a cloud thread, with no `local_music/`, that would have silenced her game.
  `update.py patch` stops on it; make her patches on the PC.
- **A release build writes its log only when it closes** (2026-12-23): a killed one leaves an empty file. Close it with
  `--quit-after`, or read the state it keeps on disk.
- **Wine 9 won't start in a cloud container** (2026-12-23, "free(): invalid pointer"): use a `windows-latest` job instead.
- **`test_updater.py` wants the PC to itself** (2026-12-24): with another game running, "closed early" failed, because 60 frames took over the
  6 seconds a trial lasts and the update was rightly kept. Alone, all ten pass on the user's PC.
