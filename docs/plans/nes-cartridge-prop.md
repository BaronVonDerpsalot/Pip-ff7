# The NES cartridge prop (pre-game fakeout blow, THE-88)

Status: a wanted direction, not a build. Nothing here is final: the board model and how the game is run on the day are not known, and the rest of the game isn't written. Status of the work lives on THE-88; the decision is in `DECISIONS.md` (2026-12-16).

## What it is
A 3D-printed NES cartridge shell with an ESP32 Sense board and a battery inside. At the end of the fakeout Pip says "blow on the cartridge". The player holds the real cartridge and blows into it; the board hears it and tells the game, and the reboot cinematic starts. This replaces the planned phone web page plus online relay as the primary route. The hidden controller button stays as the backup, always on.

## How the cartridge talks to the game
The game probably runs on a machine connected to a TV, and the gift moment must not fail. So the ranking is by "fewest things that can go wrong on the day", not by cleverness.

| Option | How it works | For | Against |
|---|---|---|---|
| **A. HID over USB-C** (recommended first) | The board's native USB makes it look like a keyboard or gamepad. Blow = one button press. | No Godot code or plugin: it is just another input. Powers the board from the machine. Nothing to pair, no network. | A cable. Works only if the machine has a free port. |
| **B. HID over Bluetooth LE** (recommended for the day, if it tests well) | Same press, sent as a Bluetooth keyboard or gamepad. Battery powered, no cable. | Still just an input to the game. No Wi-Fi needed. Pair it once beforehand. | Pairing can be fussy on the day (a TV box or console-style machine may not allow it). Test on the actual machine. |
| **C. Wi-Fi, small UDP or HTTP message** | The board joins the local network and sends "blown" to the game's IP. Godot's built-in `PacketPeerUDP` listens. | Can also send a live blow level for an on-screen meter. | Needs a shared network. Venue or home routers can isolate devices. The game's IP must be known. Most ways to fail. A fallback is the board making its own Wi-Fi that the game machine joins, which costs that machine its internet. |
| **D. USB serial** | Board prints "blown" over the cable. | Simple firmware. | Godot has no built-in serial support, so it needs a plugin or helper program. Option A is simpler. |

Recommendation: write firmware that sends the same single key or gamepad button over **USB and Bluetooth LE both**, so the cartridge works on a cable on the day if Bluetooth misbehaves. The game gets one new input action (for example `blow`), added in the Godot editor per `CLAUDE.md`, and the hidden controller button maps to the same action. Then the game cannot tell the three apart, and the cartridge is one more input device rather than a networked system. Wi-Fi (C) is only worth adding later for a live "blow strength" meter; the game does not need it.

Safety net on the day: the hidden button, plus a plain keyboard key, both on the same action. Pair and test the cartridge on the real machine the day before.

## Blow detection on a PDM mic
The Sense board has a digital PDM microphone, read through the chip's I2S peripheral in PDM mode (about 16 kHz, mono). A blow is not sound in the usual sense. Air hitting the mic port makes loud, sustained, low-frequency rumble that speech, claps and music don't have. So:

1. Read audio in short frames (about 20 ms). For each frame compute overall loudness and how much of it is low frequency (a simple low-pass filter, or a small FFT, below roughly 300 Hz).
2. Keep a running estimate of the room's background level, so a noisy room doesn't trigger it.
3. A frame counts as "blowing" when loudness is well above background and most of it is low frequency.
4. Fire when blowing is sustained for about 0.3 to 0.5 seconds. Claps and speech are too short or too uneven. Also send a blow level (0 to 1), so a future on-screen meter can fill up.
5. Lock out for a few seconds after firing, so one blow is one event.

Thresholds can only be set from real data. Early on, the firmware should log levels so we can tune them with real blows, speech, claps and a noisy room. A mic port that is a small hole at the cartridge's top edge (the slot where the console end goes) makes the blow land on the mic. A thin foam or fabric over the hole cuts spitty noise.

Note: on the common XIAO ESP32S3 Sense, the mic is on the removable expansion board with the camera. Keep that board on. The camera is unused.

## Power and charging
- On boards with a LiPo connector and charger (the XIAO ESP32S3 Sense has both), a small single-cell LiPo (about 500 to 1000 mAh) inside, charged through the USB-C port, is the neatest. Check the board's charging current and add a power switch.
- The battery pack the user owns may be a USB power bank. Many power banks switch off when the draw is small, and a board listening on a mic for hours can look like that. If a power bank is used, test that it stays on, or use a "low-current mode" bank.
- Run the board in light sleep until a wake-up, or turn it on only for the fakeout. A switch on the shell is the cheapest answer. One charge should last the whole evening with room to spare.

## Printable shell, rough approach
- Real NES cartridge: about 133 mm tall, 120 mm wide and 20 mm thick, with the stepped top, the grip ridges on the back and the label recess on the front. Measure a real one before modelling, since this is from memory.
- Two halves (front and back), joined by four screws in the corners like the original, with a pocket for the board, a tray for the battery and a recess for the USB-C port at the bottom edge.
- Cut openings: a mic hole near the top edge, a small switch slot, and optionally an LED window.
- Print flat with the label side down for a clean face. Use a printed or stuck-on label with a Pip-themed fake game title.
- Make it a prop, not a working cartridge: the connector end is just a mould-like detail.
- This is the user's CAD and print job. The agent side is to draft dimensions and a cut list, and later to make an OpenSCAD or similar model if asked.

## Beyond the fakeout: the cartridge as a controller (ideas, not commitments)
Because option A/B makes the cartridge a plain input device, it can serve later parts of the game with firmware changes only. Inputs by what the board has (assuming a XIAO ESP32S3 Sense; confirm the model):
- **Blow**: built in (the mic). Also gives a strength level.
- **Hum or whistle**: built in (the mic). Pitch can be read from the same audio; harder to detect reliably than a blow, so it needs tuning.
- **Clap or tap on the shell**: built in (the mic), cheap to detect.
- **Shake or tilt**: the user says his board has an accelerometer, so this is available (confirm the model and that it is readable; some Sense boards have none, and a small add-on chip is a few pounds). Gives tilt in two axes, shakes and taps.
- **Touch, button, light**: the chip's touch pins, one extra button, or the camera as a crude light sensor. All optional.

Minigame ideas that fit the settled regions (not planned, not scheduled):
- **Wickwater, the Organ and the lanterns**: hum or whistle to "play" a note the Organ answers; blow to light or gutter lanterns in a pattern.
- **Tidesend, the tide bell**: tilt the cartridge to rock the tide, or tap it to ring the bell in time.
- **Anywhere, Monkey Ball style (the user's idea)**: tilt the cartridge to roll a ball or Pip in a bubble through a short course, such as a wobbling jetty in Tidesend or the flooding basin in Lowmere. Needs tilt sent as a live level, not a single press: a gamepad stick over USB or Bluetooth carries that with no extra code, so this favours the gamepad form of option A/B.
- **Tendwell, growth**: blow steadily to make a seed sprout, with the blow level as how fast it grows.
- **Lowmere**: the fight's phases already use music, flooding and vines; the same hum, tilt and blow inputs could drive them.

Note: the blow only needs one button press, but tilt, shake and a blow meter need analogue values, so the firmware should present itself as a gamepad (tilt as stick axes) rather than a keyboard.

Constraint: any minigame must still work on a normal controller. The cartridge is an extra, never the only way to play, since only the user's copy has one.

## What we need to know
1. The exact board model (most likely a Seeed XIAO ESP32S3 Sense; the name on the board or order page will say). This decides pins, USB, the mic and the charger.
2. What the game runs on on the day (a PC or laptop to a TV, a handheld, something else), whether it has Bluetooth, and a free USB port.
3. Whether the day has reliable Wi-Fi, and whether it would be the player's or the user's own.
4. Whether a cable is OK for the gift, or whether the cartridge must be wireless.
5. What the battery is (a bare LiPo, a power bank, its size and connector).
6. Printer bed size and material.

## Open questions
- Is the blow sensed only once, at the end of the fakeout, or should the cartridge keep working for other gags later? (This changes whether it needs to stay on and paired.)
- Does the game need a blow meter on screen, or just the one event? A meter needs a live level, which points to Wi-Fi or a gamepad axis.
- If the cartridge fails live, how obvious should the backup be: hidden button, or does Pip say "press A"?
- Does the cartridge need any visible response (an LED flash on a successful blow)?
- Shell: the user's own design, or should we draft the model?
- When is the build slot? Until the game has a fakeout scene to hook into, only the hardware can be started.
