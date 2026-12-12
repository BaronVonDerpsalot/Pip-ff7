shader_type spatial;
// Foliage that sways in the wind: the top of a tree or a flower moves, the bottom stays put. Used by the fancy
// world trial for the Kenney props, keeping their colour-map look.

uniform sampler2D tex : source_color, filter_nearest_mipmap;
uniform float sway = 0.05;
uniform float height_ref = 1.2;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp(VERTEX.y / height_ref, 0.0, 1.0);
	k *= k;
	float phase = world.x * 0.45 + world.z * 0.33;
	VERTEX.x += sin(TIME * 1.5 + phase) * sway * k;
	VERTEX.z += cos(TIME * 1.15 + phase * 1.3) * sway * 0.6 * k;
}

void fragment() {
	ALBEDO = texture(tex, UV).rgb;
	ROUGHNESS = 1.0;
}
