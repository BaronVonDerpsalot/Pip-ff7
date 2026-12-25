shader_type spatial;
// The ink line round everything: the same mesh, a bit fatter, inside out.
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.009;
uniform float squash = 0.0;
uniform float lumps = 0.0;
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
	VERTEX += NORMAL * lumps * 0.03 * (sin(VERTEX.y * 31.0 + 1.0) * sin(VERTEX.z * 27.0) + sin(VERTEX.x * 23.0));
	VERTEX.x *= VERTEX.x > 0.0 ? 1.0 - 0.8 * squash : 1.0 + 0.1 * squash;
	VERTEX.yz *= 1.0 + 0.24 * squash;
	VERTEX += NORMAL * width;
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
	ALBEDO = vec3(0.09, 0.06, 0.13);
}
