shader_type spatial;
// Props on the overworld (THE-145): the Kenney nature kit's flat colours, one shader per material. Foliage takes the
// colour of the instance (each region has its own greens, so a tree in Tidesend is not a tree in Tendwell), and
// everything else keeps its own colour. Trees, plants and flowers sway at the top; `sway` is 0 for stone.

uniform vec3 base : source_color = vec3(1.0);
uniform float foliage = 0.0;
uniform float sway = 0.0;
uniform float height_ref = 1.2;

varying vec3 tint;

void vertex() {
	tint = COLOR.rgb;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = clamp(VERTEX.y / height_ref, 0.0, 1.0);
	k *= k;
	float phase = world.x * 0.45 + world.z * 0.33;
	VERTEX.x += sin(TIME * 1.5 + phase) * sway * k;
	VERTEX.z += cos(TIME * 1.15 + phase * 1.3) * sway * 0.6 * k;
}

void fragment() {
	ALBEDO = mix(base, tint, foliage);
	ROUGHNESS = 1.0;
}
