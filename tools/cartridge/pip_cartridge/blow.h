// Mic analysis for the cartridge: blow, clap and pitch from 20 ms frames of 16 kHz mono audio.
// Plain C++ with no Arduino calls, so tools/cartridge/test/test_dsp.cpp can run it on a PC.
#pragma once
#include <math.h>
#include <stdint.h>

static const int SAMPLE_RATE = 16000;
static const int FRAME = 320;           // 20 ms

struct BlowSettings {
  float thresh = 1500.0f;               // least loudness (RMS of 16-bit samples) that can be a blow
  float ratio = 0.50f;                  // least share of that loudness below about 200 Hz
  float floorK = 2.0f;                  // and this many times louder than the room
  int attackMs = 120;                   // blowing this long presses the button
  int releaseMs = 350;                  // quiet this long lets it go
  int maxHoldMs = 12000;                // a fan or a fault cannot hold the button for ever
};

struct MicFrame {
  float rms = 0, low = 0, ratio = 0, floor = 0, pitch = 0, level = 0;  // level: 0..1 blow strength
  bool blowing = false;                 // this frame sounds like a blow
  bool held = false;                    // the button should be down
  bool clap = false;                    // true for one frame
};

class BlowDetector {
 public:
  BlowSettings set;

  MicFrame process(const int16_t *s) {
    MicFrame f;
    // High-pass at about 20 Hz (the mic has an offset), then split off what is below about 200 Hz.
    float sum = 0, sumLow = 0, peak = 0;
    for (int i = 0; i < FRAME; i++) {
      float y = s[i] - x1 + 0.992f * y1;
      x1 = s[i];
      y1 = y;
      lp1 += 0.075f * (y - lp1);
      lp2 += 0.075f * (lp1 - lp2);
      work[i] = y;
      sum += y * y;
      sumLow += lp2 * lp2;
      if (fabsf(y) > peak) peak = fabsf(y);
    }
    f.rms = sqrtf(sum / FRAME);
    f.low = sqrtf(sumLow / FRAME);
    f.ratio = f.rms > 1.0f ? f.low / f.rms : 0.0f;

    float need = set.thresh;
    if (room * set.floorK > need) need = room * set.floorK;
    // Once the button is down, a slightly weaker blow keeps it down, so it does not stutter.
    if (held) need *= 0.7f;
    float needRatio = held ? set.ratio * 0.85f : set.ratio;
    // Pitch (hum, whistle), every third frame. A hum repeats and a blow does not, so a note never counts as a blow.
    if (++pitchTick >= 3) {
      pitchTick = 0;
      lastPitch = f.rms > set.thresh * 0.3f ? pitchOf() : 0.0f;
    }
    f.pitch = lastPitch;
    f.blowing = f.rms >= need && f.ratio >= needRatio && f.pitch == 0.0f;

    if (f.blowing) {
      onMs += 20;
      offMs = 0;
    } else {
      offMs += 20;
      if (!held) onMs = 0;
    }
    if (!held && !stuck && onMs >= set.attackMs) {
      held = true;
      heldMs = 0;
    }
    if (held) {
      heldMs += 20;
      if (offMs >= set.releaseMs) {
        held = false;
        onMs = 0;
      } else if (heldMs >= set.maxHoldMs) {
        held = false;
        stuck = true;
        onMs = 0;
      }
    }
    if (stuck && offMs >= set.releaseMs) stuck = false;

    // The room's own noise: follows quiet frames only.
    if (!f.blowing && !held && f.rms < set.thresh) room += (f.rms - room) * 0.02f;

    // A clap: a sharp jump, mostly high, after a quiet moment.
    if (clapWait > 0) clapWait--;
    if (!held && clapWait == 0 && peak > 6000 && f.ratio < 0.4f && f.rms > 4.0f * prevRms) {
      f.clap = true;
      clapWait = 10;
    }
    prevRms = f.rms < 50 ? 50 : f.rms;

    f.held = held;
    f.floor = room;
    f.level = f.blowing ? clamp01((f.rms - set.thresh) / (set.thresh * 5.0f) + 0.2f) : 0.0f;
    return f;
  }

 private:
  static float clamp01(float v) { return v < 0 ? 0 : (v > 1 ? 1 : v); }

  float pitchOf() {
    const int MIN_LAG = 8, MAX_LAG = 200;  // 2000 Hz down to 80 Hz
    float best = 0;
    static float corr[MAX_LAG + 1];
    for (int lag = MIN_LAG; lag <= MAX_LAG; lag++) {
      float c = 0, e1 = 0, e2 = 0;
      for (int i = 0; i + lag < FRAME; i++) {
        c += work[i] * work[i + lag];
        e1 += work[i] * work[i];
        e2 += work[i + lag] * work[i + lag];
      }
      corr[lag] = (e1 > 0 && e2 > 0) ? c / sqrtf(e1 * e2) : 0;
      if (corr[lag] > best) best = corr[lag];
    }
    if (best < 0.8f) return 0;
    // The first strong peak, so a note is not reported an octave low.
    bool dipped = false;
    for (int lag = MIN_LAG; lag < MAX_LAG; lag++) {
      if (corr[lag] < 0.3f) dipped = true;
      if (dipped && corr[lag] > best * 0.9f && corr[lag] >= corr[lag + 1])
        return (float)SAMPLE_RATE / lag;
    }
    return 0;
  }

  float work[FRAME];
  float x1 = 0, y1 = 0, lp1 = 0, lp2 = 0, room = 100, prevRms = 50, lastPitch = 0;
  int onMs = 0, offMs = 0, heldMs = 0, clapWait = 0, pitchTick = 0;
  bool held = false, stuck = false;
};
