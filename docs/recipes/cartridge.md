# The cartridge: flash it, pair it, tune it

For the XIAO nRF52840 Sense in the NES cartridge prop. Plan and ideas: `docs/plans/nes-cartridge-prop.md`. Code: `tools/cartridge/`. Status: the board (THE-257).

**Tried on a real board on 2026-12-22** (blow, Bluetooth and tilt worked). LED colours, reconnect after a power cycle and the power bank hour are still to check.

## Put it on the board (no Arduino needed)
1. Plug the XIAO into the laptop with a USB-C data cable (some cables only charge).
2. Press the tiny reset button twice, quickly. A drive called something like `XIAO-SENSE` appears.
3. Drag `pip_cartridge.uf2` onto it. The drive vanishes and the board restarts. Windows may complain that the copy was interrupted; that is normal.

The UF2 is not in git. A cloud thread puts it in the project files (`cartridge/`); to make it again, see "Building".

## Pair and check
1. Windows Settings > Bluetooth & devices > Add device > Bluetooth > **Pip Cartridge**.
2. Press Win+R, run `joy.cpl`, open the pad's Properties and blow: button 1 should light and stay lit while you blow.
3. In the game it is just a pad: button 1 is A, which is `talk`. Nothing changes in the game.

After re-flashing, remove the device in Windows and pair it again. On a USB cable it works as a USB pad with no pairing.

## Tune the blow
1. Plug in by USB and open `tools/cartridge/tuner.html` in Chrome or Edge (a saved copy works). Press Connect.
2. Press **Calibrate**: keep quiet, then blow when the log says so. Blow the way the player will, from the same distance.
3. Try talking, clapping and the TV at full volume. The button should stay up.
4. Press **Save to cartridge**. By hand: `thresh` higher means a harder blow is needed; `ratio` lower accepts hissier blows.

## Tilt
On from power-up: however the cartridge is held one second after switching on is level. **Blow and double tap** (two knocks on the shell while blowing) sets level at any time: the light blinks white for three seconds while you put the cartridge down, then goes solid green as that position is taken. **D2 to ground** or the tuner's **Re-centre** do the same. The blow is still button A while you do it, so in the main game it may also talk or accept. Tilt is the left stick; shake and tap are buttons 17 and 18 (as Windows numbers them). `mode blow` turns tilt off until the next power-up; the optional D1 switch still works (ground is tilt, open again is blow only). If the axes are the wrong way round for how the board sits, use `swap`, `invx`, `invy`, then `save`.

## When the board is missing
A game with a `CartridgeTilt` node (zorbing, and the fakeout's blow scene) shows a "No cartridge" sign bottom right while none is connected. If it drops out mid-game the game pauses on a card: it resumes when the board comes back, or on any button. This relies on the computer dropping the pad when the board dies, not yet checked on Windows over Bluetooth.

Pip's phone app can stand in for the board: same tilt, same blow, no sign once it has joined (`pip-phone.md`).

## Power banks
A bank switches off when the draw is tiny. Off a computer the board is **greedy**: lights resting white, processor spinning, 32 MHz crystal on, DC/DC regulator off, radio at +8 dBm. `greedy off` (tuner log or serial; lost at power-off) stops it, which a LiPo would want. The extra draw is not measured and may still be under the bank's cut-off; if so the firm fix is a load resistor (100 ohm, half a watt or more, 5V to ground, about 50 mA).

## Where tilt counts
Only in games that ask for it: today, zorbing, and the fake opening's blow-on-the-cartridge screen, where the on-screen cartridge tips and rolls with the real one. Everywhere else the game gives the cartridge a mapping with button A and no sticks (`scripts/cartridge_tilt.gd`), so tilt can stay on. A new tilt game adds `add_child(CartridgeTilt.new())` in `enter`. The game knows the cartridge by its name ("Pip Cartridge", "XIAO") or Seeed's vendor id; if it ever walks Pip, the `pad 0: ...` line in the game's log says what the computer called it. Not yet checked against the real board.

## What gets out, and how
| Route | Carries |
|---|---|
| Gamepad (Bluetooth or USB) | blow as A; tilt, shake, tap when tilt is on. `mode all` adds gyro on the right-hand axes and blow strength, which moves the game's camera, so it is for experiments only |
| USB serial and Bluetooth serial (Nordic UART) | everything, as text: accel, gyro, tilt, shake, tap, loudness, low share, pitch, clap, blow strength, both temperatures, battery, charging, spare pins. `stream all`, `help` |
| Back to the board | settings, mode, the LED (`led 1 0 0`) |
| Its own Bluetooth service (`sound.h`) | what the microphone hears, 16 kHz, only while the laptop asks (`listen on`, 20 seconds at most) and only to a paired computer. Not yet tried on the real board |

The game itself can only read the gamepad. The sound goes to a small program beside it, for Pip's rap: `rap.md`. While it is listening a blow is not button A.

## Light
On a power bank (greedy): steady white is connected, yellow flicker is not paired, green is a blow. On a computer:
Red blinking: waiting for Bluetooth or USB. Short blue blink every 3 s: connected. White blinking then solid green: taking level. Green: hearing a blow. Turquoise: listening to words. Purple: calibrating. Red flashing fast: the mic did not start.

## First-run checks
- The colours above match (the board's lights are wired "low is on"; if they look inverted, say so).
- `status` shows `imu 1`, and `stream all` shows `az`, `ax` or `ay` near 1 at rest.
- The gamepad appears in `joy.cpl` over Bluetooth, and again after a power cycle.
- Calibration succeeds and a blow fills the fakeout bar (about 2.5 s of blowing; short gaps are fine).
- **Power bank:** leave it running on the bank for an hour, blowing every ten minutes. If the blue blink stops, the bank switched itself off.
- Battery voltage only means something with a LiPo on the pads.

## Things to know
- 2026-12-22: without the once-a-second `diag reset ...` line in `loop()`, the real board restarted every few seconds, which looks like a bad cable. Cause unknown; keep the line until it is found (THE-257). `arduino-cli upload -p <port>` flashes without the double press.
- A is also "accept" in menus and advances dialogue, so a false blow does that too. Switch the cartridge on near the blow.
- The fakeout's prompt will read "HOLD A AND BLOW" with the cartridge connected.

## Building
In Arduino IDE 2: add `https://files.seeedstudio.com/arduino/package_seeeduino_boards_index.json` under Preferences, install **Seeed nRF52 Boards**, pick **Seeed XIAO nRF52840 Sense**, open `tools/cartridge/pip_cartridge/`, Upload. No other libraries.

In the cloud (the environment must allow `files.seeedstudio.com` and `downloads.arduino.cc`; tell `arduino-cli` the proxy with `config set network.proxy "$HTTPS_PROXY"`, and `pip install adafruit-nrfutil` in a venv): `core install Seeeduino:nrf52`, `compile -b Seeeduino:nrf52:xiaonRF52840Sense --output-dir build`, then the core's `tools/uf2conv/uf2conv.py -f 0xADA52840 -c -o pip_cartridge.uf2 build/pip_cartridge.ino.hex`.

PC check of the maths: `g++ -std=c++17 -O2 -o /tmp/test_dsp tools/cartridge/test/test_dsp.cpp && /tmp/test_dsp`, and the same with `test_sound`
