// The cartridge's microphone as something small enough to send over Bluetooth: 16 kHz mono squeezed four to one
// (IMA ADPCM, 8 KB a second). Every packet says where the decoder must start, so a lost one costs 30 ms and no more.
// Plain C++ with no Arduino calls, so tools/cartridge/test/test_sound.cpp can run it on a PC.
// The other end is tools/cartridge/ears/Sound.cs. Change the packet in both.
//
//   bytes 0-1  packet number, low byte first
//   bytes 2-3  the decoder's last sample, signed
//   byte  4    the decoder's step index (0..88)
//   byte  5    flags: 1 means some sound was lost just before this packet
//   then       two samples a byte, low half first
#pragma once
#include <stdint.h>
#include <string.h>

static const int SOUND_HEADER = 6;
static const int SOUND_MAX = 244;  // the most a Bluetooth packet carries here

static const int16_t IMA_STEPS[89] = {
    7,    8,    9,    10,   11,   12,   13,   14,   16,   17,   19,   21,    23,    25,    28,    31,    34,   37,
    41,   45,   50,   55,   60,   66,   73,   80,   88,   97,   107,  118,   130,   143,   157,   173,   190,  209,
    230,  253,  279,  307,  337,  371,  408,  449,  494,  544,  598,  658,   724,   796,   876,   963,   1060, 1166,
    1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660,  4026,  4428,  4871,  5358,  5894, 6484,
    7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767};
static const int8_t IMA_INDEX[8] = {-1, -1, -1, -1, 2, 4, 6, 8};

class SoundSender {
 public:
  static const uint32_t ROOM = 32768;  // samples waiting to be sent: two seconds, for when the radio stalls

  void start() {
    tail = head;
    seq = 0;
    last = 0;
    index = 0;
    x1 = y1 = 0;
    lost = lostEver = false;
    on = true;
  }
  void stop() { on = false; }
  bool running() const { return on; }
  bool everLost() const { return lostEver; }

  // From the microphone's interrupt.
  void put(const int16_t *s, int n) {
    if (!on) return;
    for (int i = 0; i < n; i++) {
      if (head - tail >= ROOM) {
        lost = lostEver = true;
        return;
      }
      ring[head % ROOM] = s[i];
      head = head + 1;
    }
  }

  // Fills `out` with the next packet of up to `size` bytes. Returns its length, or 0 if there isn't a full one yet.
  int packet(uint8_t *out, int size) {
    if (size > SOUND_MAX) size = SOUND_MAX;
    int bytes = size - SOUND_HEADER;
    if (bytes <= 0 || head - tail < (uint32_t)bytes * 2) return 0;
    out[0] = seq & 0xFF;
    out[1] = seq >> 8;
    seq++;
    out[2] = (uint16_t)last & 0xFF;
    out[3] = (uint16_t)last >> 8;
    out[4] = index;
    out[5] = lost ? 1 : 0;
    lost = false;
    for (int i = 0; i < bytes; i++) {
      uint8_t low = code(next());
      out[SOUND_HEADER + i] = low | (code(next()) << 4);
    }
    return size;
  }

 private:
  int16_t ring[ROOM];
  volatile uint32_t head = 0, tail = 0;
  volatile bool on = false, lost = false, lostEver = false;
  uint16_t seq = 0;
  int16_t last = 0;
  uint8_t index = 0;
  float x1 = 0, y1 = 0;

  // The next sample with the microphone's constant offset and slow rumble taken out.
  int16_t next() {
    float x = ring[tail % ROOM];
    tail = tail + 1;
    y1 = x - x1 + 0.97f * y1;
    x1 = x;
    return y1 > 32767 ? 32767 : y1 < -32768 ? -32768 : (int16_t)y1;
  }

  uint8_t code(int16_t sample) {
    int step = IMA_STEPS[index], diff = sample - last;
    uint8_t c = 0;
    if (diff < 0) {
      c = 8;
      diff = -diff;
    }
    int delta = step >> 3;
    if (diff >= step) { c |= 4; diff -= step; delta += step; }
    if (diff >= step >> 1) { c |= 2; diff -= step >> 1; delta += step >> 1; }
    if (diff >= step >> 2) { c |= 1; delta += step >> 2; }
    int v = last + (c & 8 ? -delta : delta);
    last = v > 32767 ? 32767 : v < -32768 ? -32768 : v;
    int i = index + IMA_INDEX[c & 7];
    index = i < 0 ? 0 : i > 88 ? 88 : i;
    return c;
  }
};
