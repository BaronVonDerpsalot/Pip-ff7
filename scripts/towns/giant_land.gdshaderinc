// The body of giant_land.gdshader and giant_muck.gdshader, so that the cliff and what falls off it are the same stone.
uniform sampler2D paint : filter_linear_mipmap, repeat_enable;
uniform vec3 grass_deep : source_color = vec3(0.32, 0.39, 0.25);
uniform vec3 grass_pale : source_color = vec3(0.50, 0.55, 0.34);
uniform vec3 grass_dry : source_color = vec3(0.63, 0.61, 0.39);
uniform vec3 moss : source_color = vec3(0.42, 0.47, 0.27);
uniform vec3 soil : source_color = vec3(0.36, 0.27, 0.19);
uniform float band_mid = 0.08;
uniform float band_lit = 0.50;
uniform float lamp_gain = 1.0;

varying vec3 world;
varying float up;

void vertex() {
	// the paint is laid on where a thing stood to begin with, and goes with it
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL.y;
#ifdef MUCK
	fall(VERTEX, NORMAL, CUSTOM0, CUSTOM1, UV.y, TIME);
#endif
}

void fragment() {
	float blot = texture(paint, world.xz * 0.019).r;
	float flat_brush = texture(paint, world.xz * 0.12).g;
#ifdef EDGE
	if (UV.x < 9.0 && UV.x < blot * 7.0 + flat_brush * 5.0) {
		discard;
	}
#endif
	float mix_up = blot * 0.65 + flat_brush * 0.35;
	vec3 grass = mix(grass_deep, grass_pale, smoothstep(0.30, 0.52, mix_up));
	grass = mix(grass, grass_dry, smoothstep(0.62, 0.78, mix_up) * 0.75);

	float brush = texture(paint, vec2((world.x + world.z) * 0.11, world.y * 0.16)).g;
	float stain = texture(paint, world.xz * 0.04 + world.y * 0.03).r;
	vec3 stone = pow(COLOR.rgb, vec3(2.2));
	float band = abs(fract(world.y * 0.32 + stain * 0.9) - 0.5);
	stone *= 1.0 - 0.20 * smoothstep(0.36, 0.44, band);
	stone *= mix(0.84, 1.12, smoothstep(0.35, 0.65, brush));
	stone = mix(stone, moss * mix(0.7, 1.1, brush), smoothstep(0.40, 0.62, up + (brush - 0.5) * 0.5 + MOSSY * (stain - 0.38)) * 0.85);
	float bare = smoothstep(0.42, 0.56, UV.y * 0.8 + (blot - 0.5) * 0.5 + (flat_brush - 0.5) * 0.35);
	grass = mix(grass, soil * mix(0.72, 1.25, smoothstep(0.3, 0.7, flat_brush)), bare * step(UV.y, 1.5));
	if (UV.y > 1.5 && UV.y < 2.5) {
		float grain = texture(paint, vec2(world.x + world.z, world.y * 2.0) * 0.5).g;
		stone = pow(COLOR.rgb, vec3(2.2)) * mix(0.7, 1.25, grain);
		stone = mix(stone, moss * mix(0.8, 1.2, grain), smoothstep(0.62, 0.72, up * 0.6 + blot * 0.5) * 0.9);
	}
	ALBEDO = mix(grass * mix(0.72, 1.0, smoothstep(0.35, 0.8, up)), stone, step(0.5, COLOR.a));
#ifdef MUCK
	if (UV.y > 2.5) {
		ALBEDO = mix(vec3(0.094, 0.141, 0.068), vec3(0.323, 0.392, 0.122), UV.y - 3.0);     // the blades of giant.gd's tufts
	} else if (UV.y > 0.9) {
		ALBEDO = pow(COLOR.rgb, vec3(2.2)) * mix(0.7, 1.2, brush);                          // earth, on its back
	}
#endif
	ROUGHNESS = 1.0;
}

#include "res://scripts/toon_light.gdshaderinc"
