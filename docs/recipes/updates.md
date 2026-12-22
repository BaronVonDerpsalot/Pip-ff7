# Recipe: updating Christine's game

The gift build (the "Windows Gift" export) updates itself (THE-268). On each start it asks the public repo's
`gift-updates` release for `update.json`. If that names a newer patch for her exact build, the game downloads it
in the background and uses it from the **next** start. A patch holds only the changed files. Saves are in
`user://saves/` and are not written; a copy is put in `user://saves_before_<version>/` before a new patch first runs.
Code: `scripts/updater.gd` (first autoload), `tools/build/update.py`.

## Once, when she is given the game
1. Build with `tools/build/build.bat` on the PC. It stamps the gift copy and keeps it in `../builds/gift-base/`.
2. The moment you know which copy she has: `python tools/build/update.py given` (newest kept; or name one).
   Without that exact copy no update can be made for her, so don't empty `../builds/gift-base/`.
3. On GitHub, make a release with the tag `gift-updates`. Nothing needs to be in it yet.

## Send an update
1. Be on a checkout holding only what she should see (a patch is everything that differs from her build).
2. Run `build.bat` first. Its build check plays the game and catches a broken script or a missing file. Rebuilding
   does not change which build is hers.
3. `python tools/build/update.py patch`. It writes `update-<version>.pck` and `update.json` to `../builds/updates/`.
4. Upload both to the `gift-updates` release, the pack first, replacing the old `update.json`.
5. She gets it by starting the game, closing it, and starting it again.

Each patch is made against her original build, so she only ever needs the newest one.

## What a patch can't change
Project settings, input keys, autoloads and `updater.gd` itself are read before the patch is in place. They need a
new full build (and `given` again). The publish script says when one of them differs.

## It is public
The release is downloadable by anyone, like the repo. The script stops if a patch would hold `local_music/` files,
whose licence may not allow that (`--allow-music` overrides). Patches are not signed: whoever can publish a release
on the repo can change her game.

## When it goes wrong
A new patch is on trial for its first 6 seconds. A script error or no screen in that time drops it, restarts the game
and goes back to the last good one; so does failing to get that far twice. A dropped version is never fetched again,
so publish a new one. Offline, a junk manifest, a bad checksum, a half download or another build's patch all leave
the game as it was. To undo by hand, delete `%APPDATA%\\Godot\\app_userdata\\Pip FF7\\updates\\`.
Closing the game early on is not a failure and gives the try back; a crash or a kill does count.

## Test on Windows without publishing
Serve `../builds/updates/` (`python -m http.server 8765` in it) and start her copy with
`"Pip FF7.exe" -- --update-url=http://127.0.0.1:8765/update.json`. Start twice. The log says `Updater: running update …`.

## Gotchas
- **A script that doesn't parse leaves its node with no script at all** (2026-12-22, THE-268): looking at the nodes
  says all is well. The trial listens with a `Logger` (`OS.add_logger`) for script errors instead.
- **`load_resource_pack` from the first autoload is early enough** (2026-12-22): later autoloads and new
  `class_name` scripts come from the patch, tested with the release template and an exported .exe's pack.
