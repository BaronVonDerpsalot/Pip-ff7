shader_type spatial;
render_mode specular_disabled;
// Tidesend's plank kit in the town's toon light (m3d_toon.gdshader is the general one). All the models share one picture, and
// most faces only name a slot ("wall", "trim", "roof"): `skin` says which strip of the picture that is for this house.

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 skin[14];           // the top and height of each slot's strip, in pixels (parts.SLOTS)
uniform float tall = 2048.0;     // of the picture
uniform vec3 tint_shade : source_color = vec3(0.62, 0.58, 0.78);
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;
uniform float tide_mark = -99.0; // wood lower than this in the world is stained green-brown by the tide
uniform vec2 home = vec2(0.0);   // where the town's own corner is, so that no house changes its shade when the town is moved (tidesend.gd)
uniform vec3 wash = vec3(1.0);   // laid over all of it: an unlit jar is a dull one

// How a house has been looked after (PlankHouses.WEAR): the paint that has come off (bare boards show), dirt, rust or moss on its tin, and
// how far the colours have bleached. All 0 but on the small houses, so that no two of a model look the same.
uniform vec4 wear = vec4(0.0);
uniform vec2 bare = vec2(0.0, 46.0);     // the strip that shows where paint is gone
uniform vec2 rotten = vec2(1426.0, 96.0); // and where a roof has gone

varying flat float tone;
varying flat float part;         // which slot, or -1
varying vec3 spot;               // on the house, in metres, a different piece of the pattern for each
varying vec2 under;              // the picture's place for what lies under the paint
varying float high;

void vertex() {
	float v = 1.0 - UV.y;
	part = -1.0;
	under = UV;
	if (v > 4.0) {
		// 8 + 4 a slot + 1 for the wall-board strip or 2 for the shaded one + how far across the strip (kit.py, uv)
		int slot = clamp(int((v - 8.0) / 4.0), 0, 13);
		float rest = v - 8.0 - float(slot) * 4.0;
		float kind = floor(rest);
		UV.y = (skin[slot].x + kind * 46.0 + 1.0 + fract(rest) * (skin[slot].y - 2.0)) / tall;
		part = float(slot);
		vec2 strip = slot == 9 ? rotten : bare;
		under = vec2(UV.x, (strip.x + kind * 46.0 * float(slot != 9) + 1.0 + fract(rest) * (strip.y - 2.0)) / tall);
	}
	vec2 at = floor((MODEL_MATRIX[3].xz - home) * 8.0 + 0.5) * 0.125;
	tone = 0.95 + 0.1 * fract(sin(dot(at, vec2(12.99, 78.23))) * 43758.5);   // no two quite alike
	spot = VERTEX + vec3(at.x, 0.0, at.y) * 7.3;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float lumps(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	vec3 c = texture(picture, UV).rgb;
	if (wear != vec4(0.0) && part > -0.5) {
		vec3 old = texture(picture, under).rgb;
		bool roof = part > 8.5 && part < 9.5;
		if (roof) {
			float gone = lumps(spot * vec3(0.9, 0.9, 0.9)) * 0.65 + lumps(spot * 3.1) * 0.35;
			c = mix(c, old, smoothstep(-0.015, 0.015, wear.z - gone));
		} else if (part < 6.5) {                                  // painted wood: walls, frames, doors, shutters
			float gone = lumps(spot * vec3(2.6, 0.9, 2.6)) * 0.6 + lumps(spot * vec3(11.0, 3.2, 11.0)) * 0.4;
			float edge = fwidth(gone) + 0.012;
			c = mix(c * mix(1.0, 0.8, smoothstep(0.05, 0.0, abs(wear.x - gone))), old, smoothstep(-edge, edge, wear.x - gone));
		}
		float run = lumps(spot * vec3(5.5, 0.35, 5.5)) * 0.7 + lumps(spot * vec3(1.3, 0.8, 1.3)) * 0.3;   // dirt runs down
		c *= mix(vec3(1.0), vec3(0.60, 0.56, 0.47), smoothstep(0.42, 0.62, run) * wear.y);
		c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))) * vec3(1.12, 1.08, 1.0) + 0.02, wear.w);
	}
	c *= tone * wash;
	ALBEDO = c * mix(vec3(0.52, 0.56, 0.38), vec3(1.0), smoothstep(tide_mark - 0.12, tide_mark, high));
}

#include "res://scripts/toon_light.gdshaderinc"
