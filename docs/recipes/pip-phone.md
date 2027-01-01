# Recipe: Pip on the phone (Pocket Pip)

An Android app of its own (THE-447): a Pip to feed, poke and dress, which also lends the game its tilt and its microphone.
Made for Christine, but **early copies go on the user's phone only**, and the game only looks for a phone where the debug
menu is on, so never in her copy yet. To switch it on for her, change `PhoneLink.wanted()`. Not to be confused with the watching page (`companion.md`).

| What | Where |
|---|---|
| The app: him, his place, the buttons | `scripts/phone/pocket_pip.gd`, `scenes/phone/pocket_pip.tscn` |
| What he says | `lines/pocket.cfg` |
| Tilt, shake, loudness, blow | `scripts/phone/pocket_senses.gd` |
| The phone's end of the line | `scripts/phone/pocket_link.gd` |
| The game's end | `scripts/phone/phone_link.gd`, started by ScreenChanger |

## How the two talk
Both on the same Wi-Fi, nothing to type. Small JSON packets over UDP port 8790, and **the game does the calling**, so Windows
should have nothing to ask about its firewall (not yet tried on the user's PC).
1. Every 2 s the game calls the whole network ("hi"). The phone asks the person once, then always answers that game.
2. Four times a second the game says whether it wants the phone just now (`want`) and which list of clothes it has (`rev`).
   If the phone's `rev` differs, the game sends the list. Clothes are only ever added, so a new run in the game takes nothing away.
3. While `want` is on, the phone sends tilt, loudness and blow 60 times a second. Never the sound itself: just those numbers.

## Letting a game be tipped or blown on
Nothing new: `add_child(CartridgeTilt.new())`, as for the cartridge (`cartridge.md`, "Where tilt counts"). With no cartridge
plugged in the phone does for it: tilt is the move actions, a blow is `talk`. `PhoneLink._current` also has `level` (loudness, 0 to 1) and `shakes`.

## New clothes
Anything with `wear` in `lines/menu.cfg`, Tamsin's hat, and whatever is in the gear slot `bonk`. The models are packed into
the app, so a thing made after an APK was built is kept on its list but shows only after a newer APK.

## Build and check
- `tools/android/build_apk.sh --pocket "Pocket Pip <n>" <keystore> <out.apk>` (about a minute, 60 MB). Same key and next number each
  time, so it installs over the last and he keeps his things.
- `godot --headless --path . res://tests/run_tests.tscn -- only=phone_link`: the tilt sums, blow against voice and hiss, and both ends meeting.
- `tools/pocket_probe/look.tscn`: a sheet of pictures (its command is at the top of the script).
- The packaged app against the running game: put the `.pck` beside `linux_debug.x86_64` under the same name and start both.
  A computer has no tilt, so that shows the joining and the clothes only.

## Gotchas
- (2027-01-01) Godot's phone sensors and microphone are off unless the project says so (`input_devices/sensors/enable_*`, `audio/driver/enable_input`).
  The build script sets them in its throwaway copy only.
- (2027-01-01) Android's permission question puts the app in the background, so "stop listening in the background" must not forget that
  listening was wanted (`PocketSenses.resting`).
- (2027-01-01) The app targets Android API 36. From 37, Android wants a permission for talking to other devices at home
  (`ACCESS_LOCAL_NETWORK`): look again when Godot's template moves up.
- (2027-01-01) A script run with `-s` can't see the autoloads, and anything that touches Pip then fails to compile. Probe from a scene.
- (2027-01-01) The first copy showed the game's on-screen stick: ScreenChanger adds `TouchControls` to everything, and it shows itself only on a
  phone or at a touch, so pictures taken on a computer had none. An app with buttons of its own calls `TouchControls.put_away()`.
