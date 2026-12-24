shader_type spatial;
// The bit of the Green that goes up with the piano (NightFilm), and the grass on it: lit by the moon, the sky under it and the candle.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "film_colour.gdshaderinc"

uniform vec3 sky = vec3(0.4, 0.45, 0.7);
uniform vec3 under = vec3(0.6, 0.4, 0.5);
uniform vec3 moon_at = vec3(-0.4, 0.33, -0.9);
uniform float candle = 1.0;

varying vec3 at;
varying vec3 way;
varying vec3 own;
varying float top;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Crazy paving, as on the Green: x how far into a stone, y which one.
vec2 paving(vec2 p) {
	vec2 id = floor(p);
	float a = 9.0;
	float b = 9.0;
	float which = 0.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = id + vec2(float(i), float(j));
			vec2 at_ = c + 0.2 + 0.6 * vec2(hash(c), hash(c + 17.0));
			float d = distance(p, at_);
			if (d < a) {
				b = a;
				a = d;
				which = hash(c + 5.0);
			} else {
				b = min(b, d);
			}
		}
	}
	return vec2(smoothstep(0.03, 0.12, b - a), which);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD;
	way = normalize(mat3(MODEL_MATRIX) * NORMAL);
	top = COLOR.a;
	own = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 n = normalize(way);
	float moon = max(dot(n, normalize(moon_at)), 0.0);
	vec3 light = sky * (0.6 + 0.5 * max(n.y, 0.0)) + under * (0.5 + 0.8 * max(-n.y, 0.0)) + vec3(1.0, 0.95, 0.85) * moon * 0.75;
	light += vec3(1.0, 0.72, 0.38) * candle * exp(-length(at.xz) * 0.95) * smoothstep(-0.3, 0.0, at.y) * 1.1;
	vec3 c = own;
	vec2 stone = paving(at.xz * 1.9);
	float paved = step(0.99, top) * (1.0 - smoothstep(1.5, 1.72, length(at.xz) + 0.25 * stone.y)) * step(at.y, 0.02);
	c = mix(c, mix(vec3(0.09, 0.07, 0.06), mix(vec3(0.5, 0.4, 0.36), vec3(0.66, 0.56, 0.46), stone.y), stone.x), paved);
	ALBEDO = as_seen(c * light * 1.25, OUTPUT_IS_SRGB);
}
