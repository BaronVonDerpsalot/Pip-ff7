shader_type spatial;
render_mode blend_mix, depth_draw_opaque, specular_schlick_ggx, cull_back;
// Water on the overworld (ponds, tide flats, the sea): one flat sheet at water level, two tones that drift,
// glints in the sun. The ground's own mud and sand show through where it is shallow.

uniform vec3 deep : source_color = vec3(0.12, 0.34, 0.42);
uniform vec3 shallow : source_color = vec3(0.30, 0.60, 0.60);
uniform float opacity = 0.82;

varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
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
	float r = vnoise(world.xz * 0.35 + vec2(TIME * 0.12, TIME * 0.08)) * 0.5 + vnoise(world.xz * 0.9 - vec2(TIME * 0.2, 0.0)) * 0.5;
	ALBEDO = mix(shallow, deep, smoothstep(0.25, 0.8, r));
	float glint = step(0.94, vnoise(world.xz * 3.0 + TIME * 0.5));
	EMISSION = vec3(glint) * 0.5;
	ROUGHNESS = 0.1;
	SPECULAR = 0.8;
	ALPHA = opacity;
}
