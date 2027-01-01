// The Swamp Wood's trees (THE-444): a flat bark or leaf colour, thinned to a screen door where one stands between the camera and
// Pip, so that a wood this thick never hides him. `clear` is Pip's middle, in view space, set every frame (swamp_wood.gd).
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec3 paint : source_color = vec3(0.23, 0.2, 0.18);
uniform vec3 clear = vec3(0.0, 0.0, -12.0);
uniform float radius = 2.4;    // metres round him, at his distance
varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	// where this bit of tree falls on the plane through Pip, facing the camera
	if (!IN_SHADOW_PASS && -VERTEX.z < -clear.z - 0.4) {
		vec2 there = VERTEX.xy * (clear.z / VERTEX.z);
		float k = 1.0 - smoothstep(radius * 0.6, radius, distance(there, clear.xy));
		float door = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (k * 0.92 > door) {
			discard;
		}
	}
	ALBEDO = paint * (0.85 + 0.15 * clamp(high * 0.2, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
