# The NES cartridge prop (pre-game fakeout blow, THE-88)

Status: a wanted direction, not a build. Nothing here is final. Status of the work lives on THE-88; the decisions are in `DECISIONS.md` (2026-12-16, board corrected 2026-12-22).

The board is a **Seeed XIAO nRF52840 Sense**: built-in accelerometer and gyro (LSM6DS3TR-C) and PDM mic, Bluetooth LE and USB-C, no camera, no Wi-Fi, and not an ESP32. The user described it as "the xiao seeed sense one. Accelerometer and mic" (22 Dec); the model name is our inference from that, since it is the XIAO Sense with both built in. Check the name on the order or in the Arduino board list with the first test sketch.

## What it is
A 3D-printed NES cartridge shell with the XIAO nRF52840 Sense and a battery inside. At the end of the fakeout Pip says "blow on the cartridge". The player holds the real cartridge and blows into it; the board hears it and tells the game, and the reboot cinematic starts. This replaces the planned phone web page plus online relay as the primary route. The hidden controller button stays as the backup, always on.

## How the cartridge talks to the game
The game probably runs on a machine connected to a TV, and the gift moment must not fail. So the ranking is by "fewest things that can go wrong on the day", not by cleverness.

| Option | How it works | For | Against |
|---|---|---|---|
| **A. HID over USB-C** (recommended first) | The board's native USB makes it look like a keyboard or gamepad. Blow = one button press. | No Godot code or plugin: it is just another input. Powers the board from the machine. Nothing to pair, no network. | A cable. Works only if the machine has a free port. |
| **B. HID over Bluetooth LE** (recommended for the day, if it tests well) | Same press, sent as a Bluetooth keyboard or gamepad. Battery powered, no cable. | Still just an input to the game. No Wi-Fi needed. Pair it once beforehand. | Pairing can be fussy on the day (a TV box or console-style machine may not allow it). Test on the actual machine. |
| **C. USB serial** | Board prints "blown" over the cable. | Simple firmware. | Godot has no built-in serial support, so it needs a plugin or helper program. Option A is simpler. |

Recommendation: write firmware that sends the same single key or gamepad button over **USB and Bluetooth LE both**, so the cartridge works on a cable on the day if Bluetooth misbehaves. The game gets one new input action (for example `blow`), added in the Godot editor per `CLAUDE.md`, and the hidden controller button maps to the same action. Then the game cannot tell the three apart, and the cartridge is one more input device rather than a networked system. A live "blow strength" meter, if ever wanted, can go over a gamepad axis. Wi-Fi is not an option on this board. BLE gamepad support in the firmware is to be proven by the first sketch; Seeed recommends their "nRF52 Boards" Arduino package for Bluetooth work.

Safety net on the day: the hidden button, plus a plain keyboard key, both on the same action. Pair and test the cartridge on the real machine the day before.

## Firmware requirement: surface every sensor
The user (22 Dec): "When you do build, can you build with maximum potential in mind? Ie surface every sensor?" No build yet; he is still figuring it out.

So the firmware, when it is written, sends everything the board can sense and not only the blow: accelerometer (all three axes), gyro (all three axes) and mic (level and blow detection to start with), plus whatever else the first sketch finds the board can report, such as battery voltage. The game then picks what it uses.

**Open point to test:** a standard gamepad report may not carry all of this (too few analogue axes, or too coarse). Test what reaches Godot over Bluetooth. If it falls short, options include a custom Bluetooth service with a small helper on the laptop, alongside the plain gamepad so the blow still works with nothing extra installed.

## Firmware as written (22 Dec)
`tools/cartridge/`, run by `docs/recipes/cartridge.md`. It differs from the sketch above in two ways: the blow **holds** button A for as long as it is heard (the fakeout fills while `talk` is held, so there is no new `blow` action and no game change), and tilt is off until switched on. The section below is the reasoning behind the detector.

## Wanted next: sing to Pip (not built)
The user (22 Dec): "I'd really like it if the board could do the recorded and sent audio though, instead of the laptop", and the game then plays that exact take back, dreamy. Wanted soon; Friday is not mandatory. Blow and tilt come first.
- The board records to its own 2 MB flash (at 16 kHz, 16-bit mono that is about 60 s), then sends the clip to the laptop over USB or Bluetooth. Both are unwritten and untested.
- The laptop needs a small receiver that writes a WAV into the game's `user://` folder; the game loads it at run time and plays it through reverb.
- The mic is a tiny one, so expect roughly phone-call quality. The dreamy effect should suit that.
- **The recording never goes in this repository or any build that is shared.**

## Blow detection on a PDM mic
The board has a digital PDM microphone, read with the chip's PDM peripheral (about 16 kHz, mono). A blow is not sound in the usual sense. Air hitting the mic port makes loud, sustained, low-frequency rumble that speech, claps and music don't have. So:

1. Read audio in short frames (about 20 ms). For each frame compute overall loudness and how much of it is low frequency (a simple low-pass filter, or a small FFT, below roughly 300 Hz).
2. Keep a running estimate of the room's background level, so a noisy room doesn't trigger it.
3. A frame counts as "blowing" when loudness is well above background and most of it is low frequency.
4. Fire when blowing is sustained for about 0.3 to 0.5 seconds. Claps and speech are too short or too uneven. Also send a blow level (0 to 1), so a future on-screen meter can fill up.
5. Lock out for a few seconds after firing, so one blow is one event.

Thresholds can only be set from real data. Early on, the firmware should log levels so we can tune them with real blows, speech, claps and a noisy room. A mic port that is a small hole at the cartridge's top edge (the slot where the console end goes) makes the blow land on the mic. A thin foam or fabric over the hole cuts spitty noise.

The mic is soldered to the board itself, so the shell's hole has to line up with the board, not with an add-on.

## Power and charging
- The user's choice (16 Dec) stands: a USB power bank with a button, plugged into the board's USB-C port.
- **Option: a small LiPo instead.** The board has its own LiPo charger (BQ25101, per [Seeed's wiki](https://wiki.seeedstudio.com/XIAO_BLE/)), charging from USB-C at about 50 mA by default or about 100 mA with pin P0.13 driven low. A single cell soldered to the board's battery pads avoids the bank's cut-off and takes far less room. At 50 mA a 500 mAh cell needs 10 hours or more to fill, so about 100 to 250 mAh charges in a sensible time and should be plenty for one evening (an estimate until the draw is measured). Check the pad polarity against Seeed's pinout before soldering, and use a cell with its own protection.
- Many power banks switch off when the draw is small, and a board listening on a mic can look like that. If the bank is used, test that it stays on, or use a "low-current mode" bank.
- Run the board in sleep until a wake-up, or turn it on only for the fakeout. A switch on the shell is the cheapest answer.

## Printable shell, rough approach
**Model, 23 Dec (THE-299):** https://claude.ai/artifact/2mhiyGLdWagfkrtpN5euF4 (opens only for the account that made it; source copy in that account's project files, `cartridge-shell/`). Not printed or tried. About 124 x 183 x 23 mm (narrow enough for both halves on one A1 plate), against 120 x 134 x 17 for a real one, because the bank and its straight cable are long.
- **Measured by the user:** bank 67 x 17 x 138 mm. USB-A cable from the narrow end, needing 40 mm to bend (no right-angle cable). Bank button 10 x 4 mm, 8 mm from the cable end, central on the thin right side. The board is in its own case, 26 x 27 x 8 mm, USB-C socket central on the short end.
- **Layout:** the bank stands cable end down, which puts its button on the cartridge's left. The board's case sits by the mouth slots, socket up. Spare cable winds round two pegs. Undo the four M3 x 16 screws to charge the bank.
- **Still guesses:** the 8 mm is read as the gap to the button's near edge; how far the button stands out; the plug sizes; that the port is central. The blow needs retuning once it is all inside (`docs/recipes/cartridge.md`).
- **Mic:** on the board's top, reset-button side, at the end away from USB (Seeed's front pinout). The case goes in USB up with its flat top facing the front half; the blow slots reach the gap over it.
- **Label:** printed on paper by the user (90.8 x 149.3 mm) and glued to the flat front. On top goes a 1.6 mm raised silhouette of Pip jumping (about 79 x 99 mm), then a paper Pip cut to the same line. His picture is a render of `pip_live.glb`, posed with a copy of `tools/stills/render_pip.py`; the pose and scripts are with the source copy, in `pip-art-source/`.
- Cable to hand is 955 mm; by calculation it winds round the pegs in about five turns. Printer: Bambu Lab A1.

- Real NES cartridge: about 133 mm tall, 120 mm wide and 20 mm thick, with the stepped top, the grip ridges on the back and the label recess on the front. Measure a real one before modelling, since this is from memory.
- Two halves (front and back), joined by four screws in the corners like the original, with a pocket for the board, a tray for the battery and a recess for the USB-C port at the bottom edge.
- Cut openings: a mic hole near the top edge, a small switch slot, and optionally an LED window.
- Print flat with the label side down for a clean face. Use a printed or stuck-on label with a Pip-themed fake game title.
- Make it a prop, not a working cartridge: the connector end is just a mould-like detail.
- This is the user's CAD and print job. The agent side is to draft dimensions and a cut list, and later to make an OpenSCAD or similar model if asked.

## Beyond the fakeout: the cartridge as a controller (ideas, not commitments)
Because option A/B makes the cartridge a plain input device, it can serve later parts of the game with firmware changes only. Inputs by what the board has:
- **Blow**: built in (the mic). Also gives a strength level.
- **Hum or whistle**: built in (the mic). Pitch can be read from the same audio; harder to detect reliably than a blow, so it needs tuning.
- **Clap or tap on the shell**: built in (the mic), cheap to detect.
- **Shake or tilt**: built in (the accelerometer and gyro). Gives tilt in two axes, shakes and taps.
- **Button**: one extra button on a spare pin. Optional.

Minigame ideas that fit the settled regions (not planned, not scheduled):
- **Wickwater, the Organ and the lanterns**: hum or whistle to "play" a note the Organ answers; blow to light or gutter lanterns in a pattern.
- **Tidesend, the tide bell**: tilt the cartridge to rock the tide, or tap it to ring the bell in time.
- **The "Hello" snap game (the user's idea, fits the sleeping Organ scene)**: words pop up on screen like a game of snap. When "Hello" appears, the player must say hello back within a short window, or Pip gets cheeky and shouts "HELLO!?!". Detecting that something was said is easy: the cartridge mic (or the laptop mic) hears a loud voice-like burst in the window. Telling "hello" from other words is not: that needs speech recognition, which is a much bigger job. Decided for now (the user, 2026-12-16): any shout counts, and the on-screen word is what makes it a game.
- **Anywhere, Monkey Ball style (the user's idea)**: tilt the cartridge to roll a ball or Pip in a bubble through a short course, such as a wobbling jetty in Tidesend or the flooding basin in Lowmere. Needs tilt sent as a live level, not a single press: a gamepad stick over USB or Bluetooth carries that with no extra code, so this favours the gamepad form of option A/B.
- **Tendwell, growth**: blow steadily to make a seed sprout, with the blow level as how fast it grows.
- **Lowmere**: the fight's phases already use music, flooding and vines; the same hum, tilt and blow inputs could drive them.

Note: the blow only needs one button press, but tilt, shake and a blow meter need analogue values, so the firmware should present itself as a gamepad (tilt as stick axes) rather than a keyboard.

Constraint: any minigame must still work on a normal controller. The cartridge is an extra, never the only way to play, since only the user's copy has one.

## Answers so far (the user, 2026-12-16)
- Board: the Sense with an accelerometer and no camera. (Recorded at first as an ESP32S3, which was wrong; see the top. Confirm that the mic and accelerometer both read, with a first test sketch.)
- The game runs on a Windows laptop with Bluetooth.
- The cartridge must be wireless. So option B (Bluetooth LE gamepad) is the main route; USB is for charging, flashing and as a fallback if Bluetooth misbehaves.
- Power: a USB power bank with a button, with a printed button in the cartridge that presses the bank's button to wake it.

What this changes:
- **Wireless gamepad over Bluetooth LE** is now the plan, with analogue axes for tilt. Windows pairs BLE gamepads and keyboards fine, and Godot reads them as normal joypads. Pair it once the day before and test in the game.
- **Power bank cut-off is the main risk.** Banks switch off when the draw is small (often under about 50 to 100 mA), and this board draws little. The wake button handles waking it, but it can still switch itself off mid-session. Options: pick a bank with a "low-current" or "trickle charge" mode; or add a small dummy load or a short wake-up pulse from the board (needs testing with the actual bank); or use a bare LiPo instead. Test the real bank for an hour before designing the shell around it.
- **Printed wake button:** a lever or plunger that presses the bank's own button from outside the shell. Needs the bank's size and button position, so the shell can't be drafted until the bank is chosen.
- **Wake and sleep:** the board should start advertising over Bluetooth within a few seconds of power-up and stay awake only for the fakeout, so the battery isn't an issue.

## Still to find out
1. The exact bank (size, button position, whether it has a low-current mode) and its capacity.
2. The board's name, confirmed by the first test sketch.
3. Printer bed size and material.
4. The laptop's Bluetooth version, and whether it's the only machine on the day (a spare adapter is cheap insurance).

## Open questions
- Is the blow sensed only once, at the end of the fakeout, or should the cartridge keep working for other gags later? (This changes whether it needs to stay on and paired.)
- Does the game need a blow meter on screen, or just the one event? A meter needs a live level, which points to a gamepad axis.
- If the cartridge fails live, how obvious should the backup be: hidden button, or does Pip say "press A"?
- Does the cartridge need any visible response (an LED flash on a successful blow)?
- Shell: the user's own design, or should we draft the model?
- When is the build slot? Until the game has a fakeout scene to hook into, only the hardware can be started.
