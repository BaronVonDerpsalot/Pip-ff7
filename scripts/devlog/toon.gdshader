shader_type spatial;
// The dev log's flat cartoon paint. `squash` pushes the front (+x) of a mesh in and spreads the rest, for the head.
uniform vec3 colour : source_color = vec3(1.0);
uniform vec3 stain_colour : source_color = vec3(0.86, 0.2, 0.28);
uniform float stain = 0.0;
uniform float squash = 0.0;
uniform float lumps = 0.0;
uniform bool use_tex = false;  // `colour` then tints the texture
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 local;

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * lumps * 0.03 * (sin(VERTEX.y * 31.0 + 1.0) * sin(VERTEX.z * 27.0) + sin(VERTEX.x * 23.0));
	VERTEX.x *= VERTEX.x > 0.0 ? 1.0 - 0.8 * squash : 1.0 + 0.1 * squash;
	VERTEX.yz *= 1.0 + 0.24 * squash;
}

void fragment() {
	float mark = 1.0 - smoothstep(0.0, 0.03, distance(local, vec3(0.19, 0.1, 0.0)) - stain * 0.2);
	vec3 base = use_tex ? texture(tex, UV).rgb * colour : colour;
	ALBEDO = mix(base, stain_colour, mark * step(0.001, stain) * 0.75);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(0.02, 0.1, dot(NORMAL, LIGHT)) * (0.35 + 0.65 * ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * (0.18 + 0.82 * lit) / PI;
}
