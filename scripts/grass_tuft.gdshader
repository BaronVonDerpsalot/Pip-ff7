shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Low-poly grass tufts (MultiMesh, see district_3d.gd `_scatter_tufts`): flat colour from the same two greens as the
// ground, lighter at the tips by vertex colour, a touch of variation by world position, so they melt into the grass
// under them. Plain lit, no outline: cheap.

varying vec3 wp;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 a = vec3(0.30, 0.52, 0.18);
	vec3 b = vec3(0.56, 0.72, 0.28);
	float v = h21(floor(MODEL_MATRIX[3].xz * 1.0));
	vec3 c = mix(a, b, COLOR.r * 0.9) * (0.9 + 0.2 * v);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
