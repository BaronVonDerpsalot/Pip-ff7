shader_type spatial;
render_mode cull_disabled, specular_disabled;
// What hides the giant while he sleeps (THE-451, tools/giant/muck.py): the cliff, carried on across his face in pieces that fall when he stirs.
// CUSTOM0: a piece's middle, and when it lets go, in seconds after he stirs. CUSTOM1: where it lands, and how much of its size is left by then.
// tools/giant/muck.py works out the same fall, for when the dust goes up where it lands.
#define MUCK
#define MOSSY 1.4

uniform float woke = -1.0;      // seconds since he stirred
uniform float breath = 0.0;

const float G = 9.8;

mat3 tumbled(vec3 axis, float a) {
	float s = sin(a), c = cos(a);
	vec3 q = axis * (1.0 - c);
	return mat3(vec3(q.x * axis.x + c, q.x * axis.y + s * axis.z, q.x * axis.z - s * axis.y),
			vec3(q.y * axis.x - s * axis.z, q.y * axis.y + c, q.y * axis.z + s * axis.x),
			vec3(q.z * axis.x + s * axis.y, q.z * axis.y - s * axis.x, q.z * axis.z + c));
}

void fall(inout vec3 at, inout vec3 nor, vec4 from, vec4 to, float kind, float time) {
	float odd = fract(sin(dot(from.xyz, vec3(12.99, 78.23, 37.72))) * 43758.5);
	if (kind > 3.5) {
		at.x += 0.06 * sin(time * 1.7 + at.x * 0.6);      // the tips of the grass
	}
	// it goes out and in with his breath, hardly enough to notice, most in the middle
	at.z += 0.14 * breath * (1.0 - smoothstep(5.0, 11.0, abs(from.x)));
	if (woke < 0.0) {
		return;
	}
	float t = woke - from.w;
	if (t < 0.0) {
		// not yet: it shivers, harder the nearer it is to letting go
		float much = smoothstep(0.0, 1.0, woke) * 0.05 + 0.11 * smoothstep(-0.9, 0.0, t);
		at += much * vec3(sin(woke * 41.0 + odd * 50.0), sin(woke * 47.0 + odd * 90.0), sin(woke * 37.0 + odd * 70.0));
		return;
	}
	float up = 0.3 + 1.5 * odd;
	float drop = max(from.y - to.y, 0.2);
	float takes = (up + sqrt(up * up + 2.0 * G * drop)) / G;
	float k = min(t / takes, 1.0);
	vec3 mid = mix(from.xyz, to.xyz, k);
	mid.y = from.y + up * k * takes - 0.5 * G * k * k * takes * takes;
	// one low bounce, and what isn't staying a stone goes to crumbs
	float after = max(t - takes, 0.0);
	mid.y += to.w * 1.6 * max(0.0, sin(min(after / 0.45, 1.0) * PI));
	float size = mix(1.0, max(to.w, 0.45), k);
	size = to.w > 0.0 ? size : size * (1.0 - smoothstep(0.0, 0.25, after));
	vec3 axis = normalize(vec3(1.0 + odd, odd - 0.5, fract(odd * 7.0) - 0.5));
	mat3 spin = tumbled(axis, (1.2 + 2.4 * fract(odd * 13.0)) * (k * takes + 0.25 * min(after / 0.45, 1.0)));
	at = mid + spin * (at - from.xyz) * size;
	nor = spin * nor;
}

#include "res://scripts/towns/giant_land.gdshaderinc"
