shader_type spatial;
render_mode specular_disabled;
// Knee-high meadow lumps (district_3d.gd `_add_blobs`): flat-shaded low poly, dark at the foot and mid green on top by
// vertex colour, with slow world-space variation so neighbouring lumps are not twins. Plain lit, no outline: cheap.

varying vec3 wp;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb * (0.88 + 0.28 * vnoise(wp.xz * 0.9));
	c = mix(c, c * vec3(1.12, 1.05, 0.8), smoothstep(0.55, 0.85, vnoise(wp.xz * 0.12)) * 0.6);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
