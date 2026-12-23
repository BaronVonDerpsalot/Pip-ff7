// Checks sound.h on a PC, and makes the packets the laptop's end is tested with.
//   g++ -std=c++17 -O2 -o /tmp/test_sound tools/cartridge/test/test_sound.cpp && /tmp/test_sound
//   /tmp/test_sound in.s16 out.packets     (16 kHz mono 16-bit in; each packet out is a length byte, then its bytes)
#include <math.h>
#include <stdio.h>
#include <vector>
#include "../pip_cartridge/sound.h"

static SoundSender sender;

int main(int argc, char **argv) {
  std::vector<int16_t> in;
  if (argc > 1) {
    FILE *f = fopen(argv[1], "rb");
    int16_t v;
    while (f && fread(&v, 2, 1, f) == 1) in.push_back(v);
    if (f) fclose(f);
  } else {
    for (int i = 0; i < 16000; i++) in.push_back(500 + (int16_t)(6000 * sinf(i * 2 * M_PI * 440 / 16000)));
  }
  FILE *out = argc > 2 ? fopen(argv[2], "wb") : nullptr;
  sender.start();
  uint8_t p[SOUND_MAX];
  int packets = 0;
  std::vector<int16_t> back;
  for (size_t at = 0; at < in.size(); at += 256) {
    sender.put(&in[at], (int)(in.size() - at < 256 ? in.size() - at : 256));
    while (int n = sender.packet(p, SOUND_MAX)) {
      if (p[0] + 256 * p[1] != packets) return printf("FAIL packet number\n"), 1;
      packets++;
      if (out) {
        fputc(n, out);
        fwrite(p, 1, n, out);
      }
      int16_t last = (int16_t)(p[2] | p[3] << 8);
      int index = p[4];
      for (int i = SOUND_HEADER; i < n; i++)
        for (int c : {p[i] & 15, p[i] >> 4}) {
          int step = IMA_STEPS[index], d = step >> 3;
          if (c & 4) d += step;
          if (c & 2) d += step >> 1;
          if (c & 1) d += step >> 2;
          int v = last + (c & 8 ? -d : d);
          last = v > 32767 ? 32767 : v < -32768 ? -32768 : v;
          index += IMA_INDEX[c & 7];
          index = index < 0 ? 0 : index > 88 ? 88 : index;
          back.push_back(last);
        }
    }
  }
  if (out) fclose(out);
  if (argc > 1) return printf("%d packets\n", packets), 0;
  double loud = 0, wrong = 0, mean = 0;
  for (size_t i = 2000; i < back.size(); i++) {  // the offset is gone, so compare with the same high-pass
    static double x1 = 0, y1 = 0;
    if (i == 2000) for (size_t j = 0; j < i; j++) { y1 = in[j] - x1 + 0.97 * y1; x1 = in[j]; }
    y1 = in[i] - x1 + 0.97 * y1;
    x1 = in[i];
    loud += y1 * y1;
    wrong += (y1 - back[i]) * (y1 - back[i]);
    mean += back[i];
  }
  double db = 10 * log10(loud / wrong);
  printf("tone %.1f dB over the error, offset left %.1f, %d packets\n", db, mean / back.size(), packets);
  // The radio stalls for three seconds: it must own up to what it lost, and still be right afterwards.
  sender.start();
  for (int i = 0; i < 3; i++) for (size_t at = 0; at < 16000; at += 256) sender.put(&in[at], 256 > 16000 - at ? 16000 - at : 256);
  bool said = false;
  while (sender.packet(p, SOUND_MAX)) said |= p[5] & 1;
  bool ok = db > 20 && fabs(mean / back.size()) < 20 && said && sender.everLost();
  printf(ok ? "PASS\n" : "FAIL\n");
  return ok ? 0 : 1;
}
