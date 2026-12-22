shader_type spatial;
// The ink line round everything: the same mesh, a bit fatter, inside out.
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.009;
uniform float squash = 0.0;
uniform float lumps = 0.0;

void vertex() {
	VERTEX += NORMAL * lumps * 0.03 * (sin(VERTEX.y * 31.0 + 1.0) * sin(VERTEX.z * 27.0) + sin(VERTEX.x * 23.0));
	VERTEX.x *= VERTEX.x > 0.0 ? 1.0 - 0.8 * squash : 1.0 + 0.1 * squash;
	VERTEX.yz *= 1.0 + 0.24 * squash;
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = vec3(0.09, 0.06, 0.13);
}
