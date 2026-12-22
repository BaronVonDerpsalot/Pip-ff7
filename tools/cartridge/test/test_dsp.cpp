// Checks the mic and tilt maths on a PC with made-up sounds. It cannot say how the real mic behaves.
//   g++ -std=c++17 -O2 -o /tmp/test_dsp tools/cartridge/test/test_dsp.cpp && /tmp/test_dsp
#include <stdio.h>
#include <initializer_list>
#include <stdlib.h>
#include "../pip_cartridge/blow.h"
#include "../pip_cartridge/tilt.h"

static int fails = 0;
static void check(const char *name, bool ok) {
  printf("%s %s\n", ok ? "PASS" : "FAIL", name);
  if (!ok) fails++;
}
static float noise() { return (float)rand() / RAND_MAX * 2 - 1; }

enum Kind { QUIET, BLOW, TONE, HISS };

// Feeds `ms` of one kind of sound; returns how long the button was down, in ms.
static int run(BlowDetector &d, Kind k, int ms, float amp, float hz = 440, float *pitch = nullptr) {
  static double t = 0;
  static float a = 0, b = 0;
  int16_t s[FRAME];
  int down = 0;
  for (int n = 0; n < ms / 20; n++) {
    for (int i = 0; i < FRAME; i++) {
      float v = noise() * 40;
      if (k == BLOW) {  // rumble: white noise low-passed hard at about 150 Hz
        a += 0.057f * (noise() - a);
        b += 0.057f * (a - b);
        v += b * amp * 12;
      } else if (k == TONE) {
        v += sinf((float)(t * 2 * 3.14159265 * hz)) * amp;
      } else if (k == HISS) {
        v += noise() * amp;
      }
      t += 1.0 / SAMPLE_RATE;
      s[i] = (int16_t)(v > 32000 ? 32000 : (v < -32000 ? -32000 : v));
    }
    MicFrame f = d.process(s);
    if (f.held) down += 20;
    if (pitch && f.pitch > 0) *pitch = f.pitch;
  }
  return down;
}

int main() {
  {
    BlowDetector d;
    check("silence does not press", run(d, QUIET, 3000, 0) == 0);
    int down = run(d, BLOW, 3000, 8000);
    printf("     blow of 3000 ms held the button %d ms\n", down);
    check("a steady blow holds the button", down >= 2600);
    run(d, QUIET, 1000, 0);
    check("button released after the blow", run(d, QUIET, 500, 0) == 0);
  }
  {
    BlowDetector d;
    run(d, QUIET, 1000, 0);
    check("a loud tone (speech pitch range and above) does not press", run(d, TONE, 3000, 12000, 700) == 0);
    check("a loud hiss does not press", run(d, HISS, 3000, 12000) == 0);
  }
  {
    BlowDetector d;
    run(d, QUIET, 1000, 0);
    int down = 0;
    for (int i = 0; i < 4; i++) {  // puffs with short gaps, as a person blows
      down += run(d, BLOW, 600, 8000);
      down += run(d, QUIET, 200, 0);
    }
    printf("     four puffs held the button %d ms of 3200\n", down);
    check("short gaps between puffs are bridged", down >= 2600);
  }
  {
    BlowDetector d;
    run(d, QUIET, 1000, 0);
    int down = run(d, BLOW, 20000, 8000);
    printf("     20 s of noise held the button %d ms\n", down);
    check("a stuck noise is cut off", down <= d.set.maxHoldMs);
  }
  {
    BlowDetector d;
    run(d, QUIET, 500, 0);
    float p = 0;
    run(d, TONE, 600, 6000, 220, &p);
    printf("     220 Hz read as %.0f Hz\n", p);
    check("pitch of a hum", p > 210 && p < 232);
    run(d, TONE, 600, 6000, 1000, &p);
    printf("     1000 Hz read as %.0f Hz\n", p);
    check("pitch of a whistle", p > 940 && p < 1070);
    for (float hz : {120.0f, 220.0f, 320.0f}) {
      BlowDetector h;
      run(h, QUIET, 1000, 0);
      char name[64];
      snprintf(name, sizeof name, "a loud %.0f Hz hum does not press", hz);
      check(name, run(h, TONE, 2000, 12000, hz) <= 0);
    }
  }
  {
    // Held upright, then turned 20 degrees like a steering wheel.
    Tilt t;
    t.centre({1, 0, 0});
    float ax, ay;
    t.angles({1, 0, 0}, ax, ay);
    check("centred reads level", fabsf(ax) < 0.5f && fabsf(ay) < 0.5f);
    float r = 20 / 57.29578f;
    t.angles({cosf(r), sinf(r), 0}, ax, ay);
    printf("     20 degree turn read as %.1f, %.1f\n", ax, ay);
    check("a 20 degree turn reads on one axis", fabsf(sqrtf(ax * ax + ay * ay) - 20) < 0.5f && (fabsf(ax) < 0.5f || fabsf(ay) < 0.5f));
    check("stick dead zone", Tilt::stick(3, 4, 30) == 0);
    check("stick full", Tilt::stick(45, 4, 30) == 127 && Tilt::stick(-45, 4, 30) == -127);
  }
  {
    // Blow + double tap sets level. Readings every 10 ms; knocks are one reading of 2 g.
    auto runGesture = [](bool blowing, std::initializer_list<int> knocks) {
      Recentre r;
      int fired = 0;
      for (int t = 10; t < 6000; t += 10) {
        float mag = 1;
        for (int k : knocks)
          if (t == k) mag = 2;
        if (r.update(blowing, mag, t)) fired += t >= 750 + (int)Recentre::WAIT_MS ? 1 : 100;  // not before the wait is up
      }
      return fired;
    };
    check("blow and double tap centres once", runGesture(true, {500, 750}) == 1);
    check("a double tap without a blow does nothing", runGesture(false, {500, 750}) == 0);
    check("a blow and one tap does nothing", runGesture(true, {500}) == 0);
    check("two slow taps do nothing", runGesture(true, {500, 1400}) == 0);
  }
  printf(fails ? "%d FAILED\n" : "all passed\n", fails);
  return fails ? 1 : 0;
}
