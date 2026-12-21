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
	float r1 = vnoise(p * 0.35 + vec2(TIME * 0.05, TIME * 0.03));
	float r2 = vnoise(p * 1.1 - vec2(TIME * 0.12, TIME * 0.07));
	float ripple = r1 * 0.6 + r2 * 0.4;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 col = mix(deep, shallow, smoothstep(0.25, 0.8, ripple));
	col = mix(col, sheen, fres * 0.22);
	float glint = step(0.94, vnoise(p * 4.0 + TIME * 0.5)) * step(0.5, r2);
	// break the sun's reflection into a glitter path: on a flat plane a low sun shows as one white-hot flame
	vec2 q = p * vec2(0.9, 2.2) + vec2(TIME * 0.25, -TIME * 0.18);
	float h = vnoise(q);
	vec2 slope = vec2(vnoise(q + vec2(0.35, 0.0)) - h, vnoise(q + vec2(0.0, 0.35)) - h);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.9, 1.0, -slope.y * 0.9)), 0.0)).xyz);
	for (int k = 0; k < skip_count; k++) {
		float age = skips[k].z;
		float ring = (length(p - skips[k].xy) - age * 1.7 * skips[k].w) / (0.09 * skips[k].w + 0.05);
		col += exp(-ring * ring) * max(0.0, 1.0 - age / 3.5) * 0.8;
	}
	ALBEDO = col;
	EMISSION = vec3(glint) * 0.6;
	ROUGHNESS = 0.25;
	SPECULAR = 0.35;
}
