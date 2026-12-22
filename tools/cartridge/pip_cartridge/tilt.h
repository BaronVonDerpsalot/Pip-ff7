// Tilt from gravity, relative to however the cartridge was held when it was last centred.
// Works whichever way up the board is mounted. Plain C++, tested by tools/cartridge/test/test_dsp.cpp.
#pragma once
#include <math.h>
#include <stdint.h>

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

// Blow and double tap: "this is level now". Two knocks a moment apart while a blow is held (or just after one, as a
// tap can cut the blow off). It asks for the centring WAIT_MS after the second knock, so there is time to put the
// cartridge down first.
class Recentre {
 public:
  static const uint32_t WAIT_MS = 3000;
  bool waiting() const { return due != 0; }

  // Call with every motion reading; mag is the length of the acceleration in g. True once per gesture.
  bool update(bool blowing, float mag, uint32_t now) {
    float jerk = fabsf(mag - last);
    last = mag;
    if (blowing) blewAt = now ? now : 1;
    if (jerk > 0.6f) {
      bool fresh = now - knockAt > 100;  // one knock rings for a few readings
      knockAt = now;
      if (fresh && blewAt && now - blewAt < 500) {
        if (firstAt && now - firstAt < 600) {
          due = now + WAIT_MS;
          firstAt = 0;
        } else {
          firstAt = now;
        }
      }
    }
    if (due && now >= due) {
      due = 0;
      return true;
    }
    return false;
  }

 private:
  float last = 1;
  uint32_t blewAt = 0, knockAt = 0, firstAt = 0, due = 0;
};
