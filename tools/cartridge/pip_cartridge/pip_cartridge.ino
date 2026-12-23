// Pip cartridge: firmware for the Seeed XIAO nRF52840 Sense inside the NES cartridge prop (THE-88, THE-257).
// Board package "Seeed nRF52 Boards", board "Seeed XIAO nRF52840 Sense". No other libraries to install.
// How to flash and tune it: docs/recipes/cartridge.md. Type "help" in the Serial Monitor for the commands.
//
// To the laptop it is a gamepad, over Bluetooth or USB (USB wins when both are there):
//   button 0 (A, the game's "talk")  down while it hears a blow
//   left stick                       tilt, in tilt and all modes
//   buttons 16 and 17                shake and tap, in tilt and all modes (the game binds neither)
//   right-hand axes                  gyro and blow strength, in all mode only (these move the game's camera)
// Every sensor also goes out as text over USB serial and a Bluetooth serial service, whatever the mode.
// Asked to by the laptop ("listen on"), it also sends what the microphone hears, for as long as somebody is asking and
// only to a paired computer (sound.h; the other end is tools/cartridge/ears/).
// Pins: D1 to ground switches tilt on, D2 to ground re-centres it, D3 to ground is a spare button (18).

#include <Adafruit_TinyUSB.h>
#include <Adafruit_LittleFS.h>
#include <InternalFileSystem.h>
#include <PDM.h>
#include <Wire.h>
#include <bluefruit.h>
#include "blow.h"
#include "sound.h"
#include "tilt.h"
using namespace Adafruit_LittleFS_Namespace;

enum Mode { MODE_BLOW, MODE_TILT, MODE_ALL };
static const char *MODE_NAMES[] = {"blow", "tilt", "all"};

// Kept in flash by "save".
struct Saved {
  uint32_t magic = 0x50495031;  // "PIP1"
  BlowSettings blow;
  int gain = 20;
  float tiltFull = 30, tiltDead = 4;
  bool swap = false, invX = false, invY = false;
};
static Saved cfg;
static const char *CFG_FILE = "/pip.cfg";

static BlowDetector detector;
static Tilt tilt;
static Recentre recentre;
static Mode mode = MODE_TILT;  // tilt is on from power-up; the game ignores it except in tilt games

// ---- mic -----------------------------------------------------------------------------------------------------
static int16_t pdmChunk[512];
static int16_t frames[2][FRAME];
static volatile int fillBuf = 0, fillAt = 0, readyBuf = -1;

static SoundSender sound;

static void onPdm() {
  int bytes = PDM.available();
  if (bytes > (int)sizeof(pdmChunk)) bytes = sizeof(pdmChunk);
  PDM.read(pdmChunk, bytes);
  sound.put(pdmChunk, bytes / 2);
  for (int i = 0; i < bytes / 2; i++) {
    frames[fillBuf][fillAt++] = pdmChunk[i];
    if (fillAt == FRAME) {
      readyBuf = fillBuf;
      fillBuf = 1 - fillBuf;
      fillAt = 0;
    }
  }
}

// ---- motion sensor (LSM6DS3TR-C on the second I2C bus) -------------------------------------------------------
static const uint8_t IMU_ADDR = 0x6A;
static bool imuOk = false;
static Vec3 acc = {0, 0, 1}, gyro = {0, 0, 0}, grav = {0, 0, 1};  // g, degrees per second, smoothed g
static float imuTemp = 0;

static void imuWrite(uint8_t reg, uint8_t val) {
  Wire1.beginTransmission(IMU_ADDR);
  Wire1.write(reg);
  Wire1.write(val);
  Wire1.endTransmission();
}

static bool imuRead(uint8_t reg, uint8_t *out, int n) {
  Wire1.beginTransmission(IMU_ADDR);
  Wire1.write(reg);
  if (Wire1.endTransmission(false) != 0) return false;
  if (Wire1.requestFrom(IMU_ADDR, (uint8_t)n) != n) return false;
  for (int i = 0; i < n; i++) out[i] = Wire1.read();
  return true;
}

static void imuBegin() {
  // The sensor has its own power pin, which needs the high-drive setting.
  pinMode(PIN_LSM6DS3TR_C_POWER, OUTPUT);
  NRF_P1->PIN_CNF[8] = (GPIO_PIN_CNF_DIR_Output << GPIO_PIN_CNF_DIR_Pos) |
                       (GPIO_PIN_CNF_INPUT_Disconnect << GPIO_PIN_CNF_INPUT_Pos) |
                       (GPIO_PIN_CNF_DRIVE_H0H1 << GPIO_PIN_CNF_DRIVE_Pos);
  digitalWrite(PIN_LSM6DS3TR_C_POWER, HIGH);
  delay(50);
  Wire1.begin();
  Wire1.setClock(400000);
  uint8_t who = 0;
  imuOk = imuRead(0x0F, &who, 1) && (who == 0x6A || who == 0x69);
  if (!imuOk) return;
  imuWrite(0x12, 0x44);  // keep high and low bytes together, step through registers
  imuWrite(0x10, 0x48);  // accelerometer 104 Hz, +-4 g
  imuWrite(0x11, 0x4C);  // gyro 104 Hz, +-2000 degrees per second
}

static void imuUpdate() {
  uint8_t b[14];
  if (!imuOk || !imuRead(0x20, b, 14)) return;  // temperature, gyro, accelerometer
  int16_t v[7];
  for (int i = 0; i < 7; i++) v[i] = (int16_t)(b[2 * i] | (b[2 * i + 1] << 8));
  imuTemp = 25.0f + v[0] / 256.0f;
  gyro = {v[1] * 0.070f, v[2] * 0.070f, v[3] * 0.070f};
  acc = {v[4] * 0.000122f, v[5] * 0.000122f, v[6] * 0.000122f};
  grav.x += (acc.x - grav.x) * 0.25f;
  grav.y += (acc.y - grav.y) * 0.25f;
  grav.z += (acc.z - grav.z) * 0.25f;
}

// Shake: several hard jolts close together. Tap: one sharp knock out of stillness.
static uint32_t shakeUntil = 0, tapUntil = 0;

static void motionEvents(uint32_t now) {
  static float lastMag = 1, calm = 0;
  static uint32_t jolts[3] = {0, 0, 0}, lastJolt = 0, tapPending = 0;
  float mag = sqrtf(dot3(acc, acc));
  float jerk = fabsf(mag - lastMag);
  lastMag = mag;
  if (jerk > 0.6f && now - lastJolt > 80) {
    if (calm > 20) tapPending = now;
    lastJolt = now;
    jolts[0] = jolts[1];
    jolts[1] = jolts[2];
    jolts[2] = now;
    if (jolts[0] && now - jolts[0] < 800) {
      shakeUntil = now + 300;
      tapPending = 0;
    }
  }
  if (tapPending && now - tapPending > 250) {
    tapUntil = now + 100;
    tapPending = 0;
  }
  calm = jerk < 0.15f ? calm + 1 : 0;
}

// ---- battery, charger, LED -----------------------------------------------------------------------------------
static float battery = 0;
static bool charging = false;

static void powerBegin() {
  // Seeed's warning: VBAT_ENABLE must stay low, or the charger can damage the input pin.
  pinMode(VBAT_ENABLE, OUTPUT);
  digitalWrite(VBAT_ENABLE, LOW);
  analogReference(AR_INTERNAL_3_0);
  analogReadResolution(12);
  nrf_gpio_cfg_input(17, NRF_GPIO_PIN_PULLUP);  // charger's status line, low while charging
}

static void powerUpdate() {
  // Meaningful with a LiPo on the battery pads. Without one it reads the charger's own output.
  battery = analogRead(PIN_VBAT) * (3.0f / 4096.0f) * (1510.0f / 510.0f);
  charging = nrf_gpio_pin_read(17) == 0;
}

// ---- staying awake on a power bank ----------------------------------------------------------------------------
// Power banks switch off when something draws next to nothing, so off a computer the board wastes what it can:
// lights on, processor spinning, crystal running, efficient regulator off, radio at full shout. `greedy off` stops it.
static bool greedyWanted = true, greedy = false;

static void setGreedy(bool on) {
  if (on == greedy) return;
  greedy = on;
  Bluefruit.setTxPower(on ? 8 : 4);
  if (on) sd_clock_hfclk_request();
  else sd_clock_hfclk_release();
  sd_power_dcdc_mode_set(on ? NRF_POWER_DCDC_DISABLE : NRF_POWER_DCDC_ENABLE);
}

// A millisecond of pointless sums, instead of sleeping.
static void burn() {
  static volatile float sink = 1.0f;
  uint32_t from = micros();
  while (micros() - from < 1000) sink = sqrtf(sink * sink + 1.0f);
}

static int ledForced = -1;  // -1: show status. Otherwise bits red, green, blue.

static void led(bool r, bool g, bool b) {
  digitalWrite(LED_RED, r ? LOW : HIGH);
  digitalWrite(LED_GREEN, g ? LOW : HIGH);
  digitalWrite(LED_BLUE, b ? LOW : HIGH);
}

// ---- USB and Bluetooth ---------------------------------------------------------------------------------------
static const uint8_t HID_DESC[] = {TUD_HID_REPORT_DESC_GAMEPAD()};
static Adafruit_USBD_HID usbPad;
static BLEDis bledis;
static BLEHidGamepad blePad;
static BLEUart bleuart;
// "PipSound" in the middle of the number. The laptop looks for exactly these.
static BLEService soundService("7a1c0001-5069-7053-6f75-6e6401000000");
static BLECharacteristic soundOut("7a1c0002-5069-7053-6f75-6e6401000000");
static bool soundReady = false;

static bool usbUp() { return TinyUSBDevice.mounted(); }

static bool sendPad(const hid_gamepad_report_t &r) {
  if (usbUp()) return usbPad.ready() && usbPad.sendReport(0, &r, sizeof(r));
  if (Bluefruit.connected()) return blePad.report(&r);
  return false;
}

static void bleBegin() {
  Bluefruit.autoConnLed(false);
  Bluefruit.configPrphBandwidth(BANDWIDTH_MAX);
  Bluefruit.begin();
  Bluefruit.setName("Pip Cartridge");
  Bluefruit.setTxPower(4);
  Bluefruit.Periph.setConnInterval(9, 16);
  bledis.setManufacturer("Pip");
  bledis.setModel("Cartridge");
  bledis.begin();
  blePad.begin();
  bleuart.begin();
  soundReady = soundService.begin() == ERROR_NONE;
  soundOut.setProperties(CHR_PROPS_NOTIFY);
  soundOut.setPermission(SECMODE_ENC_NO_MITM, SECMODE_NO_ACCESS);  // a paired computer and nobody else
  soundOut.setMaxLen(SOUND_MAX);
  soundReady = soundOut.begin() == ERROR_NONE && soundReady;
  Bluefruit.Advertising.addFlags(BLE_GAP_ADV_FLAGS_LE_ONLY_GENERAL_DISC_MODE);
  Bluefruit.Advertising.addTxPower();
  Bluefruit.Advertising.addAppearance(BLE_APPEARANCE_HID_GAMEPAD);
  Bluefruit.Advertising.addService(blePad);
  Bluefruit.ScanResponse.addName();
  Bluefruit.Advertising.restartOnDisconnect(true);
  Bluefruit.Advertising.setInterval(32, 244);
  Bluefruit.Advertising.setFastTimeout(30);
  Bluefruit.Advertising.start(0);
}

// ---- text out ------------------------------------------------------------------------------------------------
enum Stream_ { STREAM_OFF, STREAM_PLOT, STREAM_ALL };
static int streaming = STREAM_PLOT;

static void say(const char *line) {
  if (Serial) Serial.println(line);
  if (Bluefruit.connected() && bleuart.notifyEnabled()) {
    bleuart.print(line);
    bleuart.print("\n");
  }
}

static void sayf(const char *fmt, ...) {
  char buf[320];
  va_list args;
  va_start(args, fmt);
  vsnprintf(buf, sizeof(buf), fmt, args);
  va_end(args);
  say(buf);
}

// ---- sound out -----------------------------------------------------------------------------------------------
static const uint32_t LISTEN_MAX = 20000;  // it never listens longer than this without being asked again
static uint32_t listenFrom = 0;

static void listen(bool on) {
  if (on) {
    listenFrom = millis();
    if (!sound.running()) sound.start();
  } else {
    sound.stop();
  }
}

static void sendSound(uint32_t now) {
  static uint8_t packet[SOUND_MAX];
  static int waiting = 0;  // a packet the radio had no room for
  if (!sound.running()) {
    waiting = 0;
    return;
  }
  uint16_t conn = Bluefruit.connHandle();
  BLEConnection *link = Bluefruit.Connection(conn);
  if (!Bluefruit.connected() || !link || !soundOut.notifyEnabled(conn) || now - listenFrom > LISTEN_MAX) {
    listen(false);
    return;
  }
  for (int i = 0; i < 4; i++) {
    if (!waiting) waiting = sound.packet(packet, link->getMtu() - 3);
    if (!waiting || !soundOut.notify(conn, packet, waiting)) return;
    waiting = 0;
  }
}

// ---- settings ------------------------------------------------------------------------------------------------
static void loadCfg() {
  File f(InternalFS);
  if (f.open(CFG_FILE, FILE_O_READ)) {
    Saved s;
    if (f.read(&s, sizeof(s)) == sizeof(s) && s.magic == cfg.magic) cfg = s;
    f.close();
  }
}

static void saveCfg() {
  InternalFS.remove(CFG_FILE);
  File f(InternalFS);
  if (f.open(CFG_FILE, FILE_O_WRITE)) {
    f.write((const uint8_t *)&cfg, sizeof(cfg));
    f.close();
    say("saved");
  } else {
    say("could not save");
  }
}

static void applyCfg() {
  detector.set = cfg.blow;
  PDM.setGain(cfg.gain);
}

// ---- calibration: a few seconds of quiet, then a few of blowing ----------------------------------------------
static int calStage = 0;  // 0 off, 1 get ready, 2 quiet, 3 get ready, 4 blow
static uint32_t calT = 0;
static float calQuiet = 0, calSum = 0, calRatio = 0;
static int calN = 0;

static void calStart(uint32_t now) {
  calStage = 1;
  calT = now;
  say("cal: stay quiet... starting in 1 second");
}

static void calFrame(const MicFrame &f, uint32_t now) {
  uint32_t t = now - calT;
  if (calStage == 1 && t > 1000) {
    calStage = 2;
    calT = now;
    calQuiet = 0;
    say("cal: listening to the room for 3 seconds");
  } else if (calStage == 2) {
    if (f.rms > calQuiet) calQuiet = f.rms;
    if (t > 3000) {
      calStage = 3;
      calT = now;
      say("cal: now BLOW, steadily, until told to stop");
    }
  } else if (calStage == 3 && t > 1500) {
    calStage = 4;
    calT = now;
    calSum = calRatio = 0;
    calN = 0;
  } else if (calStage == 4) {
    calSum += f.rms;
    calRatio += f.ratio;
    calN++;
    if (t > 3000) {
      calStage = 0;
      float loud = calSum / calN, ratio = calRatio / calN;
      sayf("cal: stop. Room peak %.0f, blow average %.0f, low share %.2f", calQuiet, loud, ratio);
      if (loud < calQuiet * 2.0f) {
        say("cal: FAILED, the blow was not much louder than the room. Nothing changed. Blow closer to the mic.");
        return;
      }
      cfg.blow.thresh = constrain(sqrtf(calQuiet * loud), calQuiet * 1.5f, loud * 0.6f);
      cfg.blow.ratio = constrain(ratio * 0.7f, 0.25f, 0.7f);
      applyCfg();
      sayf("cal: thresh %.0f ratio %.2f. Try it, then type save", cfg.blow.thresh, cfg.blow.ratio);
    }
  }
}

// ---- commands ------------------------------------------------------------------------------------------------
static void command(char *line) {
  char *word = strtok(line, " \r\n");
  if (!word) return;
  char *a = strtok(NULL, " \r\n");
  float v = a ? atof(a) : 0;
  auto is = [](const char *x, const char *y) { return x && strcasecmp(x, y) == 0; };
  if (is(word, "help")) {
    say("cal | save | defaults | status");
    say("stream off|plot|all");
    say("mode blow|tilt|all");
    say("thresh N | ratio 0..1 | gain 0..80 | attack ms | release ms | maxhold ms");
    say("centre | swap | invx | invy | full deg | dead deg");
    say("led auto | led R G B (each 0 or 1)");
    say("greedy on|off (waste power so a power bank stays on)");
    say("listen on|off (send the microphone to the laptop's helper, 20 seconds at most)");
  } else if (is(word, "cal")) {
    calStart(millis());
  } else if (is(word, "save")) {
    saveCfg();
  } else if (is(word, "defaults")) {
    cfg = Saved();
    applyCfg();
    say("defaults back (type save to keep them)");
  } else if (is(word, "stream")) {
    streaming = is(a, "off") ? STREAM_OFF : is(a, "all") ? STREAM_ALL : STREAM_PLOT;
  } else if (is(word, "mode")) {
    mode = is(a, "tilt") ? MODE_TILT : is(a, "all") ? MODE_ALL : MODE_BLOW;
    if (mode != MODE_BLOW) tilt.centre(grav);
    sayf("mode %s", MODE_NAMES[mode]);
  } else if (is(word, "centre") || is(word, "center")) {
    tilt.centre(grav);
    say("centred");
  } else if (is(word, "swap")) {
    cfg.swap = !cfg.swap;
    sayf("swap %d", cfg.swap);
  } else if (is(word, "invx")) {
    cfg.invX = !cfg.invX;
    sayf("invx %d", cfg.invX);
  } else if (is(word, "invy")) {
    cfg.invY = !cfg.invY;
    sayf("invy %d", cfg.invY);
  } else if (is(word, "led")) {
    char *g = strtok(NULL, " \r\n"), *b = strtok(NULL, " \r\n");
    ledForced = is(a, "auto") || !a ? -1 : ((atoi(a) ? 4 : 0) | (g && atoi(g) ? 2 : 0) | (b && atoi(b) ? 1 : 0));
  } else if (is(word, "greedy")) {
    greedyWanted = !is(a, "off");
    sayf("greedy %d", greedyWanted);
  } else if (is(word, "listen")) {
    listen(is(a, "on"));
  } else if (is(word, "status")) {
    sayf("sound ready %d sending %d lost %d", soundReady, sound.running(), sound.everLost());
    sayf("usb %d ble %d mode %s imu %d battery %.2f V charging %d", usbUp(), Bluefruit.connected() ? 1 : 0,
         MODE_NAMES[mode], imuOk, battery, charging);
    sayf("thresh %.0f ratio %.2f gain %d attack %d release %d maxhold %d full %.0f dead %.0f swap %d invx %d invy %d",
         cfg.blow.thresh, cfg.blow.ratio, cfg.gain, cfg.blow.attackMs, cfg.blow.releaseMs, cfg.blow.maxHoldMs,
         cfg.tiltFull, cfg.tiltDead, cfg.swap, cfg.invX, cfg.invY);
  } else if (a) {
    if (is(word, "thresh")) cfg.blow.thresh = constrain(v, 100, 30000);
    else if (is(word, "ratio")) cfg.blow.ratio = constrain(v, 0, 1);
    else if (is(word, "gain")) cfg.gain = constrain((int)v, 0, 80);
    else if (is(word, "attack")) cfg.blow.attackMs = constrain((int)v, 20, 2000);
    else if (is(word, "release")) cfg.blow.releaseMs = constrain((int)v, 20, 3000);
    else if (is(word, "maxhold")) cfg.blow.maxHoldMs = constrain((int)v, 1000, 60000);
    else if (is(word, "full")) cfg.tiltFull = constrain(v, 10, 80);
    else if (is(word, "dead")) cfg.tiltDead = constrain(v, 0, 9);
    else {
      say("unknown command (try help)");
      return;
    }
    applyCfg();
    sayf("%s %s", word, a);
  } else {
    say("unknown command (try help)");
  }
}

// Collects one line from a stream and runs it.
struct LineIn {
  char buf[64];
  int n = 0;
  void feed(Stream &s) {
    while (s.available()) {
      char c = s.read();
      if (c == '\n' || c == '\r') {
        buf[n] = 0;
        if (n) command(buf);
        n = 0;
      } else if (n < (int)sizeof(buf) - 1) {
        buf[n++] = c;
      }
    }
  }
};
static LineIn usbLine, bleLine;

// ---- main ----------------------------------------------------------------------------------------------------
void setup() {
  usbPad.setReportDescriptor(HID_DESC, sizeof(HID_DESC));
  usbPad.setPollInterval(2);
  usbPad.begin();
  Serial.begin(115200);
  if (TinyUSBDevice.mounted()) {  // already connected before the gamepad was added: connect again
    TinyUSBDevice.detach();
    delay(10);
    TinyUSBDevice.attach();
  }

  pinMode(LED_RED, OUTPUT);
  pinMode(LED_GREEN, OUTPUT);
  pinMode(LED_BLUE, OUTPUT);
  led(false, false, false);
  pinMode(D1, INPUT_PULLUP);
  pinMode(D2, INPUT_PULLUP);
  pinMode(D3, INPUT_PULLUP);

  InternalFS.begin();
  loadCfg();
  powerBegin();
  imuBegin();
  bleBegin();

  PDM.onReceive(onPdm);
  applyCfg();
  if (!PDM.begin(1, SAMPLE_RATE)) {
    while (true) {  // no microphone: flash red for ever
      led(true, false, false);
      delay(150);
      led(false, false, false);
      delay(150);
    }
  }
  PDM.setGain(cfg.gain);
}

void loop() {
  static MicFrame mic;
  static uint32_t centredUntil = 0;
  static uint32_t lastImu = 0, lastSlow = 0, lastPlot = 0, lastSend = 0, clapUntil = 0;
  static hid_gamepad_report_t sent = {};
  static bool sentOk = false, switchWas = false, centreWas = false, centreOnBoot = true;
  uint32_t now = millis();

  if (Serial) usbLine.feed(Serial);
  bleLine.feed(bleuart);

  if (readyBuf >= 0) {
    static int16_t work[FRAME];
    noInterrupts();
    memcpy(work, frames[readyBuf], sizeof(work));
    readyBuf = -1;
    interrupts();
    mic = detector.process(work);
    if (mic.clap) clapUntil = now + 100;
    if (calStage) calFrame(mic, now);
  }

  sendSound(now);

  if (now - lastImu >= 10) {
    lastImu = now;
    imuUpdate();
    motionEvents(now);
    if (centreOnBoot && now > 1000) {
      tilt.centre(grav);
      centreOnBoot = false;
    }
    if (recentre.update(mic.held, sqrtf(dot3(acc, acc)), now) && mode != MODE_BLOW) {  // blow + double tap
      tilt.centre(grav);
      centredUntil = now + 800;
      say("centred (blow + double tap)");
    }
  }

  bool tiltSwitch = digitalRead(D1) == LOW;
  if (tiltSwitch != switchWas) {
    switchWas = tiltSwitch;
    mode = tiltSwitch ? MODE_TILT : MODE_BLOW;
    if (tiltSwitch) tilt.centre(grav);
  }
  bool centreKey = digitalRead(D2) == LOW;
  if (centreKey && !centreWas) tilt.centre(grav);
  centreWas = centreKey;

  float tx, ty;
  tilt.angles(grav, tx, ty);
  if (cfg.swap) {
    float t = tx;
    tx = ty;
    ty = t;
  }
  if (cfg.invX) tx = -tx;
  if (cfg.invY) ty = -ty;

  // The gamepad.
  hid_gamepad_report_t r = {};
  if (mic.held && !calStage && !sound.running()) r.buttons |= 1UL << 0;
  if (digitalRead(D3) == LOW) r.buttons |= 1UL << 18;
  if (mode != MODE_BLOW) {
    r.x = Tilt::stick(tx, cfg.tiltDead, cfg.tiltFull);
    r.y = Tilt::stick(ty, cfg.tiltDead, cfg.tiltFull);
    if (now < shakeUntil) r.buttons |= 1UL << 16;
    if (now < tapUntil) r.buttons |= 1UL << 17;
  }
  if (mode == MODE_ALL) {
    r.z = constrain((int)(gyro.x / 4), -127, 127);
    r.rz = constrain((int)(gyro.y / 4), -127, 127);
    r.rx = constrain((int)(gyro.z / 4), -127, 127);
    r.ry = (int)(mic.level * 127);
  }
  // Send changes at once (at most 100 a second), and repeat now and then so nothing sticks.
  bool changed = memcmp(&r, &sent, sizeof(r)) != 0;
  if ((changed && now - lastSend >= 10) || now - lastSend >= 500 || (!sentOk && now - lastSend >= 20)) {
    lastSend = now;
    sentOk = sendPad(r);
    if (sentOk) sent = r;
  }

  // Do not remove: without this line the real board restarts every few seconds (THE-257, 2026-12-22). Cause unknown.
  static uint32_t lastDiag = 0;
  if (now - lastDiag >= 1000) {
    lastDiag = now;
    sayf("diag reset 0x%lx up %lu", (unsigned long)readResetReason(), (unsigned long)now);
  }

  if (now - lastSlow >= 500) {
    lastSlow = now;
    powerUpdate();
    setGreedy(greedyWanted && !usbUp());  // a computer never needs it
  }

  // Light: red while not connected (blinking), dim blink when connected, green while it hears a blow.
  // When greedy the lights rest at white, all three on, and say things by changing from that.
  if (ledForced >= 0) led(ledForced & 4, ledForced & 2, ledForced & 1);
  else if (now < centredUntil) led(false, true, false);  // green: level has been set
  else if (recentre.waiting()) {  // white blinking: put it down, level is about to be taken
    bool on = now % 300 < 100;
    led(on, on, on);
  }
  else if (sound.running()) led(false, true, true);  // turquoise: listening to words
  else if (mic.held) led(false, true, false);
  else if (calStage == 4 || calStage == 3) led(true, false, true);
  else if (greedy) led(true, true, Bluefruit.connected() || now % 1000 >= 100);  // yellow flicker: not paired
  else if (usbUp() || Bluefruit.connected()) led(false, false, now % 3000 < 30);
  else led(now % 1000 < 100, false, false);

  if (streaming != STREAM_OFF && !calStage && !sound.running() && now - lastPlot >= (usbUp() ? 50u : 100u)) {
    lastPlot = now;
    if (streaming == STREAM_PLOT) {
      sayf("loud:%.0f,low:%.0f,need:%.0f,button:%.0f", mic.rms, mic.low, max(cfg.blow.thresh, mic.floor * cfg.blow.floorK),
           mic.held ? cfg.blow.thresh * 2 : 0);
    } else {
      sayf("ax:%.2f,ay:%.2f,az:%.2f,gx:%.0f,gy:%.0f,gz:%.0f,tiltx:%.1f,tilty:%.1f,shake:%d,tap:%d,loud:%.0f,ratio:%.2f,"
           "pitch:%.0f,clap:%d,blow:%.2f,button:%d,temp:%.1f,chip:%.1f,batt:%.2f,chg:%d,d1:%d,d2:%d,d3:%d",
           acc.x, acc.y, acc.z, gyro.x, gyro.y, gyro.z, tx, ty, now < shakeUntil, now < tapUntil, mic.rms, mic.ratio,
           mic.pitch, now < clapUntil, mic.level, mic.held, imuTemp, readCPUTemperature(), battery, charging,
           !digitalRead(D1), !digitalRead(D2), !digitalRead(D3));
    }
  }
  if (greedy) burn();
  else delay(1);
}
