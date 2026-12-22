shader_type spatial;
render_mode unshaded, cull_back;
// Stone skimming's lake (3D pilot, THE-231). Flat toon-ish water: a near-to-far colour ramp, slow wobble bands,
// glints, and one ring per skip, drawn in world metres so perspective squashes them for free.

uniform vec3 near_colour : source_color = vec3(0.16, 0.36, 0.42);
uniform vec3 far_colour : source_color = vec3(0.72, 0.84, 0.86);
uniform float far_dist = 60.0;
// Skip rings: x, z (world metres), age in seconds, scale (1 for a skip, bigger for a plop; 0 = unused).
uniform vec4 skips[16];
uniform float ring_speed = 1.7;
uniform float skip_life = 3.5;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = clamp(length(wpos.xz) / far_dist, 0.0, 1.0);
	vec3 col = mix(near_colour, far_colour, pow(d, 0.6));
	col += 0.03 * sin(wpos.x * 1.7 + TIME * 0.8) * sin(wpos.z * 1.3 - TIME * 0.6) * (1.0 - d);
	float g = pow(max(0.0, sin(wpos.x * 3.1 + TIME * 1.3) * sin(wpos.z * 2.3 + wpos.x * 1.7 - TIME * 0.9) * sin(wpos.z * 4.7 - wpos.x * 0.9 + TIME * 0.5)), 5.0);
	col += g * 0.35 * (1.0 - d * 0.6);
	float crest_sum = 0.0;
	for (int k = 0; k < 16; k++) {
		vec4 r = skips[k];
		if (r.w <= 0.0 || r.z < 0.0 || r.z > skip_life) {
			continue;
		}
		float life = r.z / skip_life;
		float radius = r.z * ring_speed * r.w;
		float dd = length(wpos.xz - r.xy);
		float width = 0.16 * r.w + 0.08;
		float ring = (dd - radius) / width;
		float inner = (dd - radius * 0.53) / (width * 0.7);
		crest_sum += (exp(-ring * ring) + 0.6 * exp(-inner * inner)) * (1.0 - life);
		crest_sum += (1.0 - smoothstep(0.2, 0.55, dd / r.w)) * max(0.0, 1.0 - r.z / 0.5);
	}
	col = mix(col, vec3(1.0), clamp(crest_sum, 0.0, 1.0));
	ALBEDO = col;
}
