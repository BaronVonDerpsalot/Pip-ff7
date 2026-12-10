shader_type canvas_item;
// Cloud shadows (scripts/screen_fx.gd): soft patches of shade drifting across the ground, drawn over the whole
// screen, Pip and the mole included, so they walk in and out of shade. Laid on the depth map's ground, so the
// patches shrink into the distance; the sky (nothing in the depth map) stays clear.
#include "res://scripts/fx_common.gdshaderinc"

uniform float strength : hint_range(0.0, 1.0) = 0.42;  // how dark the shade is
uniform float cover : hint_range(0.0, 1.0) = 0.45;     // share of the ground under a cloud
uniform float size = 1.6;                              // cloud scale (bigger = larger patches)
uniform vec2 wind = vec2(0.05, -0.02);                 // drift per second, in ground units
uniform vec3 shade : source_color = vec3(0.18, 0.24, 0.42);  // the shade's colour: cool, like skylight

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float near = fx_near(world);
	vec2 g = fx_ground(world, near);
	float c = fx_fbm(g / size * vec2(4.0, 2.6) - wind * TIME);
	float edge = mix(0.68, 0.32, cover);  // fbm sits mostly between 0.25 and 0.75
	float soft = 0.06;
	float under = smoothstep(edge - soft, edge + soft, c);
	float ground = 1.0 - fx_sky(world);  // the sky gets no shadow
	COLOR = vec4(shade, under * strength * ground);
}
