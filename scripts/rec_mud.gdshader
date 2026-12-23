shader_type spatial;
render_mode specular_schlick_ggx, cull_back;
// The churned mud of Monarch's Rec (scripts/monarchs_rec.gd): brown lumps, dark and shiny where they are wet, with the
// holes Pip's feet have just left. Opaque and lit, so it follows the time of day like the rest of the square.

uniform vec3 dry : source_color = vec3(0.31, 0.22, 0.145);
uniform vec3 wet : source_color = vec3(0.2, 0.125, 0.075);
uniform float water_y = 0.1;       // metres above the square, where the puddles stand
// Pip's last steps: x, z in the rec's own metres, age in seconds, the way he was going (radians, from x towards z)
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

float churn(vec2 p) {
	return vnoise(p * 2.6) * 0.6 + vnoise(p * 6.7 + 9.0) * 0.4;
}

const float PRINT_M = 0.62;        // the long way of one print

float oval(vec2 p, vec2 at, vec2 r) {
	return (length((p - at) / r) - 1.0) * min(r.x, r.y);
}

// Below 0 inside a print, in shares of its length: a pad and three toes, like marsh_footprint.gdshader. Toes point to -y.
float print_at(vec2 p) {
	float pad = min(oval(p, vec2(0.0, 0.10), vec2(0.18, 0.17)), oval(p, vec2(0.0, 0.24), vec2(0.12, 0.12)));
	float toes = min(oval(vec2(abs(p.x), p.y), vec2(0.165, -0.14), vec2(0.06, 0.076)), oval(p, vec2(0.0, -0.20), vec2(0.066, 0.084)));
	return min(pad, toes);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 p = lp.xz;
	float n = churn(p);
	float up = lp.y - water_y + (n - 0.5) * 0.07;
	float damp = 1.0 - smoothstep(0.01, 0.13, up);
	vec3 c = mix(dry, wet, clamp(damp + (n - 0.5) * 0.5, 0.0, 1.0));
	c = mix(c, c * 0.72, smoothstep(0.62, 0.75, vnoise(p * 1.3 + 30.0)) * 0.6);
	vec2 slope = vec2(churn(p + vec2(0.06, 0.0)) - n, churn(p + vec2(0.0, 0.06)) - n) * 1.1;
	for (int k = 0; k < step_count; k++) {
		vec2 off = p - steps[k].xy;
		if (length(off) < PRINT_M * 0.6) {
			vec2 ahead = vec2(cos(steps[k].w), sin(steps[k].w));
			float d = print_at(vec2(off.x * -ahead.y + off.y * ahead.x, -dot(off, ahead)) / PRINT_M);
			float fresh = 1.0 - smoothstep(14.0, 24.0, steps[k].z);
			c = mix(c, wet * 0.55, (1.0 - smoothstep(-0.03, 0.005, d)) * fresh);
			float lip = smoothstep(0.0, 0.03, d) * (1.0 - smoothstep(0.03, 0.09, d)) * fresh;
			c = mix(c, dry * 1.12, lip * 0.6);
			damp = max(damp, (1.0 - smoothstep(-0.02, 0.02, d)) * fresh);
			slope += normalize(off + 0.0001) * lip * 0.5;
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 0.0, -slope.y) + (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.45, damp);
	SPECULAR = mix(0.1, 0.35, damp);
}
