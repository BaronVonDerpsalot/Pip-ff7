// Tilt from gravity, relative to however the cartridge was held when it was last centred.
// Works whichever way up the board is mounted. Plain C++, tested by tools/cartridge/test/test_dsp.cpp.
#pragma once
#include <math.h>

struct Vec3 {
  float x, y, z;
};

static inline float dot3(Vec3 a, Vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline Vec3 cross3(Vec3 a, Vec3 b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static inline Vec3 unit3(Vec3 a) {
  float n = sqrtf(dot3(a, a));
  if (n < 1e-6f) return {0, 0, 1};
  return {a.x / n, a.y / n, a.z / n};
}

class Tilt {
 public:
  // Call with the gravity reading to treat as "level".
  void centre(Vec3 g) {
    Vec3 g0 = unit3(g);
    Vec3 ref = fabsf(g0.x) < 0.8f ? Vec3{1, 0, 0} : Vec3{0, 1, 0};
    float d = dot3(ref, g0);
    u = unit3({ref.x - d * g0.x, ref.y - d * g0.y, ref.z - d * g0.z});
    v = cross3(g0, u);
    zero = true;
  }
  bool centred() const { return zero; }

  // Angles away from the centred position, in degrees, about two axes.
  void angles(Vec3 g, float &ax, float &ay) const {
    Vec3 n = unit3(g);
    ax = asinf(clamp1(dot3(n, u))) * 57.29578f;
    ay = asinf(clamp1(dot3(n, v))) * 57.29578f;
  }

  // An angle as a stick position, -127..127, with a dead zone in the middle.
  static int stick(float deg, float dead, float full) {
    float mag = fabsf(deg);
    if (mag <= dead) return 0;
    float t = (mag - dead) / (full - dead);
    if (t > 1) t = 1;
    return (int)lroundf((deg < 0 ? -t : t) * 127.0f);
  }

 private:
  static float clamp1(float a) { return a < -1 ? -1 : (a > 1 ? 1 : a); }
  Vec3 u{1, 0, 0}, v{0, 1, 0};
  bool zero = false;
};
