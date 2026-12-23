shader_type spatial;
render_mode specular_disabled, cull_disabled, world_vertex_coords;
// The cloth on the districts' landmarks (scripts/landmarks/): washing and its lines, banners, ribbons. All of one landmark's in one draw.
// Each is a flat card hung from its top edge; its shape is cut out here, and the wind is worked out here too.
// INSTANCE_CUSTOM: x what it is, y a seed, z how much the wind moves it, w 1 if its foot is made fast too. COLOR.rgb is its colour, COLOR.a how strong its pattern is.

uniform float wind = 1.0;          // 0 on Low: it hangs still
uniform float ink = 1.0;           // the drawn edge; 0 on Low, with the town's other ink lines
uniform float clear_to = 12.0;     // metres from the camera: nearer than Pip it would hide him, so it thins out there
uniform float daylight = 1.0;      // how much sun there is to come through the cloth
uniform vec3 tint_two : source_color = vec3(0.95, 0.91, 0.82);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float LIT_THROUGH = 0.3;
#else
const float LIT_THROUGH = 0.12;   // Forward+ adds light before the picture's curve, and more than this washes the colours out
#endif
const int SHEET = 0;
const int STRIPES = 1;
const int SHIRT = 2;
const int LONGJOHNS = 3;
const int SOCK = 4;
const int PATCHWORK = 5;
const int ROPE = 6;
const int BANNER = 7;
const int RIBBON = 8;

varying flat vec3 own;
varying flat vec4 col;
varying flat vec2 size;
varying float fold;

void vertex() {
	own = INSTANCE_CUSTOM.xyz;
	col = COLOR;
	size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 across = MODEL_MATRIX[0].xyz / size.x;
	vec3 face = normalize(MODEL_MATRIX[2].xyz);
	vec3 up = vec3(0.0, 1.0, 0.0);
	float down = UV.y * size.y;
	float along = UV.x * size.x;
	float t = TIME * wind;
	float fast = INSTANCE_CUSTOM.w;
	float held = mix(UV.y, sin(3.14159 * UV.y) * 0.4, fast);   // the pegs hold the top
	float free = own.z * held;
	down = mix(down, held * size.y, fast);
	// a slow gust that crosses the lane, and folds that run down the cloth
	float gust = sin(t * 0.9 + MODEL_MATRIX[3].x * 0.35 + MODEL_MATRIX[3].z * 0.2) * 0.5 + 0.5;
	float a = along * 4.2 + own.y * 6.28 + t * 1.6;
	float b = down * 2.1 - t * 2.3 + own.y * 9.0;
	float push = (0.06 + 0.26 * gust) * down * own.z;
	float ripple = 0.075 * free;
	fold = sin(a) * free;
	VERTEX += face * (push + ripple * (sin(a) + 0.7 * sin(b))) + up * (push * 0.25 * (1.0 - fast));
	float slope_x = ripple * 4.2 * cos(a);
	float slope_y = (0.06 + 0.26 * gust) * own.z + ripple * 1.5 * cos(b);
	NORMAL = normalize(face - across * slope_x + up * slope_y);
}

float box(vec2 p, vec2 middle, vec2 half_size) {
	vec2 d = abs(p - middle) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Metres to the thing's edge, negative inside. p is metres: x from its middle, y down from the line.
float cut(int what, vec2 p, vec2 s) {
	if (what == SHIRT) {
		float body = box(p, vec2(0.0, s.y * 0.5), vec2(s.x * 0.29, s.y * 0.5));
		vec2 q = vec2(abs(p.x) - s.x * 0.36, p.y - s.y * 0.2);
		q = mat2(vec2(0.86, -0.5), vec2(0.5, 0.86)) * q;
		float sleeve = box(q, vec2(0.0), vec2(s.x * 0.17, s.y * 0.13));
		float neck = length(p) - s.x * 0.11;
		return max(min(body, sleeve), -neck);
	}
	if (what == LONGJOHNS) {
		float seat = box(p, vec2(0.0, s.y * 0.2), vec2(s.x * 0.44, s.y * 0.2));
		vec2 q = vec2(abs(p.x) - s.x * (0.23 + 0.05 * p.y / s.y), p.y);
		float leg = box(q, vec2(0.0, s.y * 0.5), vec2(s.x * 0.18, s.y * 0.5));
		return min(seat, leg);
	}
	if (what == SOCK) {
		float leg = box(p, vec2(-s.x * 0.16, s.y * 0.42), vec2(s.x * 0.24, s.y * 0.42));
		float foot = box(p, vec2(s.x * 0.06, s.y * 0.82), vec2(s.x * 0.3, s.y * 0.07)) - s.y * 0.1;
		return min(leg, foot);
	}
	float whole = box(p, vec2(0.0, s.y * 0.5), s * 0.5);
	if (what == BANNER) {   // a swallow's tail
		return max(whole, (s.y - p.y) * -0.707 + (s.x * 0.5 - abs(p.x)) * 0.707);
	}
	return whole;
}

void fragment() {
	int what = int(own.x + 0.5);
	float off = length(VERTEX);
	// thinned out in a fine dither, so there is no see-through sorting to pay for
	if (!IN_SHADOW_PASS) {
		float keep = smoothstep(clear_to - 1.8, clear_to, off);
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (keep <= grain) {
			discard;
		}
	}
	vec3 c = col.rgb;
	if (what != ROPE) {
		vec2 p = vec2((UV.x - 0.5) * size.x, UV.y * size.y);
		float d = cut(what, p, size);
		if (d > 0.0) {
			discard;
		}
		vec3 other = mix(c, tint_two, col.a);
		if (what == STRIPES) {
			c = mix(c, other, step(0.5, fract(p.x * 3.2 + own.y)));
		} else if (what == SOCK) {
			c = mix(c, other, step(0.5, fract(p.y * 5.0)));
		} else if (what == PATCHWORK) {
			vec2 cell = floor(p / 0.34 + 20.0);
			float r = fract(sin(dot(cell, vec2(12.9898, 78.233)) + own.y * 40.0) * 43758.5453);
			c = mix(mix(c, other, step(0.4, r)), c * vec3(1.05, 0.72, 0.55), step(0.75, r));
			vec2 seam = abs(fract(p / 0.34 + 20.0) - 0.5);
			c *= 1.0 - 0.25 * step(0.46, max(seam.x, seam.y));
		} else if (what == SHEET) {
			float hem = step(size.y - 0.2, p.y) * step(p.y, size.y - 0.11);
			c = mix(c, c * 0.8, hem);
		} else if (what == BANNER) {   // a gold border and the Hall's acorn
			vec2 q = p - vec2(0.0, size.y * 0.36);
			float r = size.x * 0.26;
			float nut = max(length(q * vec2(1.0, 0.78)) - r, -q.y);
			float cap = max(length((q + vec2(0.0, 0.02)) * vec2(0.85, 1.35)) - r, q.y + 0.03);
			float stalk = box(q, vec2(0.0, -r * 0.9), vec2(0.03, r * 0.25));
			c = mix(c, other, step(min(min(nut, cap), stalk), 0.0));
			c = mix(c, other, step(-d, 0.16) * step(0.08, -d));
			c = mix(c, vec3(0.88, 0.83, 0.7), step(abs(p.y - size.y * 0.72), 0.12));
		} else if (what == SHIRT) {
			c *= 1.0 - 0.3 * step(abs(p.x), 0.012) * step(size.x * 0.11, p.y);
		}
		c *= 1.0 + 0.09 * fold;
		float line = 0.02 + off * 0.0009;
		c = mix(c, vec3(0.022, 0.01, 0.008), ink * (1.0 - smoothstep(line * 0.7, line, -d)));
	}
	ALBEDO = c;
	EMISSION = c * LIT_THROUGH * daylight;   // cloth lets some of the sun through, so its far side isn't a dark hole
}

#include "res://scripts/toon_light.gdshaderinc"
