shader_type spatial;
// The overworld's ground (THE-28): the fancy world's meadow greens, shifting by area along the way east
// (marsh edge, farmland, swirl meadow), darkening up the hills, with a packed-earth road. The vertex colour
// carries the road weight (r) and how far east the point is (g, 0 to 1).

uniform sampler2D patches : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 marsh_a : source_color = vec3(0.24, 0.45, 0.20);
uniform vec3 marsh_b : source_color = vec3(0.32, 0.52, 0.26);
uniform vec3 farm_a : source_color = vec3(0.40, 0.58, 0.18);
uniform vec3 farm_b : source_color = vec3(0.56, 0.64, 0.22);
uniform vec3 swirl_a : source_color = vec3(0.28, 0.55, 0.30);
uniform vec3 swirl_b : source_color = vec3(0.38, 0.62, 0.36);
uniform vec3 hill_tint : source_color = vec3(0.20, 0.36, 0.15);
uniform vec3 earth : source_color = vec3(0.52, 0.40, 0.26);
uniform vec3 sand : source_color = vec3(0.80, 0.72, 0.50);

varying vec3 world;
varying vec2 info;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	info = COLOR.rg;
}

void fragment() {
	float n = texture(patches, world.xz * 0.09).r;
	float n2 = texture(patches, world.xz * 0.5 + 0.37).r;
	float east = info.g;
	vec3 a = mix(mix(marsh_a, farm_a, smoothstep(0.25, 0.4, east)), swirl_a, smoothstep(0.62, 0.78, east));
	vec3 b = mix(mix(marsh_b, farm_b, smoothstep(0.25, 0.4, east)), swirl_b, smoothstep(0.62, 0.78, east));
	vec3 c = mix(a, b, n);
	c = mix(c, hill_tint * (0.8 + n * 0.5), smoothstep(2.0, 9.0, world.y));
	c = mix(c, sand * (0.9 + n * 0.2), 1.0 - smoothstep(-0.55, 0.0, world.y));
	float road = smoothstep(0.35, 0.75, info.r + (n2 - 0.5) * 0.5);
	ALBEDO = mix(c, earth, road * 0.9);
	ROUGHNESS = 1.0;
}
