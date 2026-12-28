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

varying flat float tone;
varying float high;

void vertex() {
	float v = 1.0 - UV.y;
	if (v > 4.0) {
		// 8 + 4 a slot + 1 for the wall-board strip or 2 for the shaded one + how far across the strip (kit.py, uv)
		int slot = clamp(int((v - 8.0) / 4.0), 0, 13);
		float rest = v - 8.0 - float(slot) * 4.0;
		float kind = floor(rest);
		UV.y = (skin[slot].x + kind * 46.0 + 1.0 + fract(rest) * (skin[slot].y - 2.0)) / tall;
	}
	vec2 at = floor((MODEL_MATRIX[3].xz - home) * 8.0 + 0.5) * 0.125;
	tone = 0.95 + 0.1 * fract(sin(dot(at, vec2(12.99, 78.23))) * 43758.5);   // no two quite alike
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 c = texture(picture, UV).rgb * tone * wash;
	ALBEDO = c * mix(vec3(0.52, 0.56, 0.38), vec3(1.0), smoothstep(tide_mark - 0.12, tide_mark, high));
}

#include "res://scripts/toon_light.gdshaderinc"
