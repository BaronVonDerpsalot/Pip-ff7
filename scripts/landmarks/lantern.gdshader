shader_type spatial;
render_mode specular_disabled;
// The Lantern Tree's lanterns (scripts/landmarks/lantern_tree.gd), all in one draw. COLOR.a is 1 on the paper and 0 on the caps.
// INSTANCE_CUSTOM: y a seed, z how much the wind moves it.

uniform float wind = 1.0;
uniform float ink = 1.0;
uniform float clear_to = 12.0;     // metres from the camera: nearer than Pip it would hide him, so it thins out there
uniform float daylight = 1.0;
uniform float glow = 0.0;          // how far they have come on, 0 to 1
uniform float band_mid = 0.08;
uniform float band_lit = 0.55;
uniform float lamp_gain = 1.0;

varying flat float seed;
varying float along;

void vertex() {
	seed = INSTANCE_CUSTOM.y;
	along = clamp((-VERTEX.y - 0.58) / 0.72, 0.0, 1.0);
	float t = TIME * wind;
	vec2 swing = vec2(sin(t * 1.1 + seed * 6.28), cos(t * 0.8 + seed * 9.0)) * 0.09 * INSTANCE_CUSTOM.z;
	VERTEX.xz += swing * -VERTEX.y;
}

void fragment() {
	if (!IN_SHADOW_PASS) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(clear_to - 1.8, clear_to, length(VERTEX)) <= grain) {
			discard;
		}
	}
	float paper = step(0.5, COLOR.a);
	vec3 c = COLOR.rgb;
	float rib = smoothstep(0.38, 0.5, abs(fract(along * 6.0) - 0.5));
	c *= 1.0 - 0.22 * rib * paper;
	float edge = 1.0 - smoothstep(0.22, 0.34, abs(dot(normalize(NORMAL), normalize(VIEW))));
	c = mix(c, vec3(0.022, 0.01, 0.008), edge * ink * mix(0.85, 0.35, glow));
	ALBEDO = c;
	// the flame sits in the middle of the paper, whichever flame it is
	float lit = step(seed * 0.96, glow) * glow;
	float heart = 1.0 - abs(along - 0.5) * 1.1;
	EMISSION = c * paper * (0.22 * daylight + lit * heart * 1.5) + vec3(1.0, 0.55, 0.18) * paper * lit * heart * 0.25;
}

#include "res://scripts/toon_light.gdshaderinc"
