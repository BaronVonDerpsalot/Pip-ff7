shader_type spatial;
render_mode blend_mix, depth_draw_opaque, specular_schlick_ggx;
// A cheap pond for the fancy world trial: round, two-tone, glinting in the sun, with a soft edge.

uniform vec3 deep : source_color = vec3(0.10, 0.32, 0.42);
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.62);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float edge = 1.0 - smoothstep(0.78, 1.0, r);
	float ripple = vnoise(UV * 18.0 + vec2(TIME * 0.12, TIME * 0.08)) * 0.5 + vnoise(UV * 41.0 - vec2(TIME * 0.2, 0.0)) * 0.5;
	vec3 col = mix(shallow, deep, smoothstep(0.1, 0.85, 1.0 - r + ripple * 0.15));
	float glint = step(0.93, vnoise(UV * 90.0 + TIME * 0.4));
	ALBEDO = col;
	EMISSION = vec3(glint) * 0.7;
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	ALPHA = edge * 0.92;
}
