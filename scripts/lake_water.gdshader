shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
// The big lake (THE-234): one flat plane, two-tone water with slow ripples, sun glints and a sky-ish
// sheen at a low angle. Opaque, so the distance haze reaches it (see FOG_PRIORITY in look3d_atmosphere.gd). No depth texture, so it stays cheap on the weak card; the shore is the ground meeting it.

uniform vec3 deep : source_color = vec3(0.10, 0.34, 0.45);
uniform vec3 shallow : source_color = vec3(0.32, 0.64, 0.64);
uniform vec3 sheen : source_color = vec3(0.70, 0.78, 0.80);
// Stone skimming's rings (as in stone_skim_lake.gdshader): x, z in world metres, age in seconds, scale. None drawn at 0.
uniform vec4 skips[16];
uniform int skip_count = 0;
uniform float fine = 1.0;   // how much smaller the waves are than the lake's: the ponds wear this too (village_water.gd)

#include "res://scripts/village_water.gdshaderinc"

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec2 w = p * fine;
	float r1 = vnoise(w * 0.35 + vec2(TIME * 0.05, TIME * 0.03));
	float r2 = vnoise(w * 1.1 - vec2(TIME * 0.12, TIME * 0.07));
	float ripple = r1 * 0.6 + r2 * 0.4;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 col = mix(deep, shallow, smoothstep(0.25, 0.8, ripple));
	col = mix(col, sheen, fres * 0.22);
	float glint = step(0.94, vnoise(w * 4.0 + TIME * 0.5)) * step(0.5, r2);
	// break the sun's reflection into a glitter path: on a flat plane a low sun shows as one white-hot flame
	vec2 q = w * vec2(0.9, 2.2) + vec2(TIME * 0.25, -TIME * 0.18);
	float h = vnoise(q);
	vec2 slope = vec2(vnoise(q + vec2(0.35, 0.0)) - h, vnoise(q + vec2(0.0, 0.35)) - h);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.9, 1.0, -slope.y * 0.9)), 0.0)).xyz);
	for (int k = 0; k < skip_count; k++) {
		float age = skips[k].z;
		// two rings, broad enough to read far out, and a patch of foam where the stone just touched
		float dd = length(p - skips[k].xy);
		float width = 0.16 * skips[k].w + 0.08;
		float ring = (dd - age * 1.7 * skips[k].w) / width;
		float inner = (dd - age * 0.9 * skips[k].w) / (width * 0.7);
		float foam = (1.0 - smoothstep(0.2, 0.55, dd / skips[k].w)) * max(0.0, 1.0 - age / 0.5);
		float crest = (exp(-ring * ring) + 0.6 * exp(-inner * inner)) * max(0.0, 1.0 - age / 3.5);
		col = mix(col, vec3(1.0), clamp(crest + foam, 0.0, 1.0));
	}
	float wave = ring_waves(p);
	col = mix(col, vec3(0.93, 0.98, 1.0), max(wave, 0.0) * 0.8) * (1.0 + 0.45 * min(wave, 0.0));
	ALBEDO = col;
	EMISSION = vec3(glint) * 0.6;
	if (lamp_count > 0) {
		EMISSION += lamp_shine(world, CAMERA_POSITION_WORLD, slope, vnoise(w * vec2(1.6, 2.4) + vec2(TIME * 0.35, -TIME * 0.3)) + wave * 0.3);
	}
	ROUGHNESS = 0.25;
	SPECULAR = 0.35;
}
