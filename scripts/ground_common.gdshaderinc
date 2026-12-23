// What the land and the roads of the 3D districts are painted with, shared so that where one ends the other carries on
// (m3d_toon.gdshader's ground kinds, road_ground.gdshader). All in world metres.

// THE-227: thick turf faked on flat ground (adapted from "Flat Parallax Turf", CC0,
// https://godotshaders.com/shader/flat-parallax-turf/). Only the districts' grass turns it on.
#include "res://scripts/grass_stir.gdshaderinc"
uniform bool turf = false;
uniform sampler2D turf_shape : filter_linear_mipmap, repeat_enable;
uniform sampler2D turf_detail : filter_linear_mipmap, repeat_enable;
uniform int turf_layers = 12;
uniform float turf_depth = 0.6;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 h22(vec2 p) {
	return vec2(h21(p), h21(p + vec2(37.3, 17.9)));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// Slow, wide patches that tint grass and dirt so a big field never reads as one flat colour: warmer and drier in
// some places, cooler and lusher in others, a little darker where the ground is "damp".
vec3 patchy(vec2 p, vec3 c, float amount) {
	float a = vnoise(p * 0.021 + 11.0) * 0.65 + vnoise(p * 0.057 + 3.0) * 0.35;
	float b = vnoise(p * 0.033 + 41.0);
	c = mix(c, c * vec3(1.12, 1.0, 0.74), smoothstep(0.35, 0.8, a) * amount);       // sun-dried
	c = mix(c, c * vec3(0.78, 0.92, 0.84), smoothstep(0.4, 0.8, b) * amount);       // damp and lush
	return c;
}

// Walks the view ray down through imaginary blade layers; the first one it hits gives the shade.
vec3 turf_at(vec3 p, vec3 cam, vec3 c, vec2 dx, vec2 dy) {
	vec3 to_cam = normalize(cam - p);
	vec2 uv = p.xz / 7.0;
	vec2 step_uv = to_cam.xz / max(to_cam.y, 0.25) * turf_depth / 7.0 / float(turf_layers);
	vec3 low = c * vec3(0.62, 0.72, 0.56);
	vec3 high = c * vec3(1.2, 1.18, 1.05);
	for (int i = 0; i < turf_layers; i++) {
		float r = float(i) / float(turf_layers);
		float n = mix(textureGrad(turf_shape, uv, dx, dy).r, textureGrad(turf_detail, uv * 4.0, dx * 4.0, dy * 4.0).r, 0.6);
		if (n > 0.7 * (1.0 - r)) {
			return mix(high, low, r);
		}
		uv -= step_uv;
	}
	return low;
}

// The grass of the open land. The land's mesh and the edges of the roads must both paint it with this.
// `dx` and `dy` are how fast at.xz changes across the screen; `deep` false leaves the blade layers out.
vec3 grass_ground(vec3 at, vec3 cam, vec3 a, vec3 b, vec2 dx, vec2 dy, bool deep) {
	vec2 p = at.xz;
	float n = vnoise(p * 0.35) * 0.6 + vnoise(p * 1.9) * 0.4;
	vec3 c = mix(a, b, smoothstep(0.35, 0.75, n));
	c *= 0.94 + 0.12 * vnoise(p * 4.3);
	c = patchy(p, c, 0.8);
	if (turf && deep) {
		c = turf_at(at, cam, c, dx / 7.0, dy / 7.0);
		c *= mix(vec3(1.0), vec3(0.62, 0.72, 0.58), stir_press(p));   // where Pip has trodden or blown it flat (THE-323)
	}
	// blades: short dark strokes and a few light seed-heads, so grass has grain close up
	vec2 gq = p * 5.0;
	float gb = h21(floor(gq));
	float blade = step(0.86, gb) * (1.0 - smoothstep(0.1, 0.3, length(fract(gq) - 0.5)));
	c = mix(c, c * 0.78, blade * 0.6);
	float seed = step(0.985, h21(floor(p * 3.1 + 7.0))) * (1.0 - smoothstep(0.08, 0.2, length(fract(p * 3.1 + 7.0) - 0.5)));
	return mix(c, vec3(0.86, 0.84, 0.55), seed * 0.7);
}

// Small stones lying in the earth, close to its own colour. `amount` 0 to 1 is how many.
vec3 pebbles(vec2 p, vec3 c, float amount) {
	vec2 q = p * 2.1;
	vec2 id = floor(q);
	vec2 centre = 0.25 + 0.5 * h22(id + 5.0);
	float rad = 0.07 + 0.13 * h21(id + 23.0);
	vec2 d = (fract(q) - centre) * vec2(1.0, 1.25);
	float inside = 1.0 - smoothstep(rad - 0.03, rad, length(d));
	float rim = (1.0 - smoothstep(rad - 0.03, rad + 0.05, length(d - vec2(0.03, 0.045)))) - inside;
	float has = step(1.0 - 0.10 - 0.3 * amount, h21(id + 17.0));
	vec3 stone = mix(c, mix(vec3(0.74, 0.70, 0.62), vec3(0.45, 0.42, 0.38), h21(id + 31.0)), 0.55);
	c = mix(c, c * 0.72, clamp(rim, 0.0, 1.0) * has * 0.7);
	return mix(c, stone, inside * has);
}

// The cobble p lies in, p in stones: hand-set, no two alike.
struct Stone {
	vec2 mid;     // its middle
	float edge;   // how far p is from its edge
	float id;     // 0 to 1, its own number
};

Stone stone_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 best = vec2(0.0);
	vec2 best_cell = vec2(0.0);
	float near = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + 0.5 + (h22(cell + g) - 0.5) * 0.5 - f;
			float d = dot(r, r);
			if (d < near) {
				near = d;
				best = r;
				best_cell = g;
			}
		}
	}
	float edge = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = best_cell + vec2(float(i), float(j));
			vec2 r = g + 0.5 + (h22(cell + g) - 0.5) * 0.5 - f;
			vec2 across = r - best;
			if (dot(across, across) > 0.0001) {
				float d = dot(0.5 * (best + r), normalize(across));
				float h = max(0.12 - abs(edge - d), 0.0) / 0.12;   // rounded corners
				edge = min(edge, d) - h * h * 0.03;
			}
		}
	}
	Stone s;
	s.mid = p + best;
	s.edge = edge;
	s.id = h21(cell + best_cell + 3.7);
	return s;
}

// The top of a cobble: its own shade, domed, catching light on the side toward the sun and dark on the other.
vec3 stone_colour(vec2 p, Stone s, vec2 mid, float size, vec3 a, vec3 b, float fade) {
	vec3 c = mix(a, b, h21(vec2(s.id * 91.0, 2.0)) * 0.9);
	c *= 0.92 + 0.15 * h21(vec2(s.id * 57.0, 8.0));
	c = mix(c, c * vec3(1.07, 0.99, 0.88), step(0.8, h21(vec2(s.id * 23.0, 5.0))));   // a warm one now and then
	c *= 0.93 + 0.14 * vnoise(p * 0.19 + 70.0);
	vec2 lean = (p - mid) / size;
	float rim = 1.0 - smoothstep(0.02, 0.15, s.edge);
	c *= 1.0 + fade * rim * clamp(dot(lean, vec2(-0.45, -0.45)), -0.17, 0.15);
	c *= 1.0 + fade * 0.05 * (vnoise(p * 8.0) - 0.5) * 2.0;
	return c;
}
