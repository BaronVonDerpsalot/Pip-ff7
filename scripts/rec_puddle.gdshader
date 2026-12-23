shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
// The standing water in the mud of Monarch's Rec: one flat brown sheet that shows wherever the mud dips below it, with a
// dull sky in it and a ring from each of Pip's steps (the same list as rec_mud.gdshader).

uniform vec3 deep : source_color = vec3(0.17, 0.115, 0.075);
uniform vec3 shallow : source_color = vec3(0.25, 0.18, 0.12);
uniform vec3 sheen : source_color = vec3(0.42, 0.41, 0.38);
uniform vec4 steps[20];
uniform int step_count = 0;

varying vec3 lp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 p = lp.xz;
	float slow = vnoise(p * 0.8 + vec2(TIME * 0.06, -TIME * 0.04));
	vec3 c = mix(deep, shallow, smoothstep(0.3, 0.8, slow));
	// clouds lying in the water, broken into soft patches
	float cloud = smoothstep(0.5, 0.66, vnoise(p * vec2(0.55, 1.1) + vec2(TIME * 0.05, 4.0)));
	float low = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	c = mix(c, sheen, cloud * (0.2 + 0.35 * low));
	for (int k = 0; k < step_count; k++) {
		float age = steps[k].z;
		if (age < 1.6) {
			float ring = (length(p - steps[k].xy) - 0.1 - age * 0.75) / 0.07;
			c = mix(c, sheen, exp(-ring * ring) * (1.0 - age / 1.6) * 0.8);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.35;
	SPECULAR = 0.25;
}
