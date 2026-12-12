shader_type spatial;
// The fancy world trial's ground: meadow green that darkens up the hills, with patches from a noise texture and a
// packed-earth track from the clearing's middle to the house door.

uniform sampler2D patches : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 meadow_a : source_color = vec3(0.30, 0.52, 0.17);
uniform vec3 meadow_b : source_color = vec3(0.42, 0.62, 0.20);
uniform vec3 hill_a : source_color = vec3(0.20, 0.38, 0.15);
uniform vec3 hill_b : source_color = vec3(0.32, 0.46, 0.17);
uniform vec3 earth : source_color = vec3(0.52, 0.40, 0.26);
uniform vec2 door = vec2(5.0, -3.9);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(patches, world.xz * 0.09).r;
	float n2 = texture(patches, world.xz * 0.5 + 0.37).r;
	vec3 meadow = mix(meadow_a, meadow_b, n);
	vec3 hill = mix(hill_a, hill_b, n);
	vec3 c = mix(meadow, hill, smoothstep(0.5, 5.0, world.y));
	vec2 ab = door;
	float t = clamp(dot(world.xz, ab) / dot(ab, ab), 0.0, 1.0);
	float dist = distance(world.xz, ab * t) + (n2 - 0.5) * 0.7;
	float track = 1.0 - smoothstep(0.7, 1.3, dist);
	ALBEDO = mix(c, earth, track * 0.85);
	ROUGHNESS = 1.0;
}
