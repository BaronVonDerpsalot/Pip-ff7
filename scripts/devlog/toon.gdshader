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
// His back: the waist curves over `bend_long` metres above `bend_from` (heights from his feet; `bend_base` is the mesh's own).
// With no length it's a hinge: everything turns as one about `bend_from`.
uniform float bend = 0.0;
uniform float bend_from = 0.0;
uniform float bend_long = 0.0;
uniform float bend_base = 0.0;

vec2 turn(vec2 v, float a) {
	return vec2(v.x * cos(a) + v.y * sin(a), v.y * cos(a) - v.x * sin(a));
}

void vertex() {
	local = VERTEX;
	VERTEX += NORMAL * lumps * 0.03 * (sin(VERTEX.y * 31.0 + 1.0) * sin(VERTEX.z * 27.0) + sin(VERTEX.x * 23.0));
	VERTEX.x *= VERTEX.x > 0.0 ? 1.0 - 0.8 * squash : 1.0 + 0.1 * squash;
	VERTEX.yz *= 1.0 + 0.24 * squash;
	if (abs(bend) > 0.001) {
		float up = VERTEX.y + bend_base - bend_from;
		float along = clamp(up, 0.0, bend_long);
		float a = bend_long > 0.0 ? bend * along / bend_long : bend;
		float r = bend_long / bend;
		vec2 p = vec2(r * (1.0 - cos(a)), bend_from + r * sin(a)) + turn(vec2(VERTEX.x, up - along), a);
		VERTEX.xy = vec2(p.x, p.y - bend_base);
		NORMAL.xy = turn(NORMAL.xy, a);
	}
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
