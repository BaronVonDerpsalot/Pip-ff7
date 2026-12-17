shader_type spatial;
// The overworld's ground (THE-28, THE-145): each region's two greens, hill tint and road earth, mixed by the four
// look weights the mesh carries (UV is Wickwater and Tidesend, UV2 is Tendwell and Lowmere), with sand and mud
// at the water's edge. COLOR.r is the distance to the road in sixteenths of a metre (so the road edge is cut in
// the fragment, not stepped by the mesh).

uniform sampler2D patches : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 a0 : source_color; uniform vec3 a1 : source_color; uniform vec3 a2 : source_color; uniform vec3 a3 : source_color;
uniform vec3 b0 : source_color; uniform vec3 b1 : source_color; uniform vec3 b2 : source_color; uniform vec3 b3 : source_color;
uniform vec3 h0 : source_color; uniform vec3 h1 : source_color; uniform vec3 h2 : source_color; uniform vec3 h3 : source_color;
uniform vec3 r0 : source_color; uniform vec3 r1 : source_color; uniform vec3 r2 : source_color; uniform vec3 r3 : source_color;
uniform vec3 sand : source_color = vec3(0.72, 0.65, 0.46);
uniform vec3 mud : source_color = vec3(0.30, 0.27, 0.20);

varying vec3 world;
varying vec4 wts;
varying float road;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wts = vec4(UV, UV2);
	road = COLOR.r;
}

void fragment() {
	float n = texture(patches, world.xz * 0.09).r;
	float n2 = texture(patches, world.xz * 0.5 + 0.37).r;
	vec3 a = a0 * wts.x + a1 * wts.y + a2 * wts.z + a3 * wts.w;
	vec3 b = b0 * wts.x + b1 * wts.y + b2 * wts.z + b3 * wts.w;
	vec3 h = h0 * wts.x + h1 * wts.y + h2 * wts.z + h3 * wts.w;
	vec3 e = r0 * wts.x + r1 * wts.y + r2 * wts.z + r3 * wts.w;
	vec3 c = mix(a, b, n);
	c = mix(c, h * (0.8 + n * 0.5), smoothstep(3.0, 10.0, world.y));
	c = mix(c, sand, (1.0 - smoothstep(0.25, 0.75, world.y)) * 0.9);
	c = mix(c, mud, (1.0 - smoothstep(-0.6, 0.05, world.y)) * 0.85);
	float dist = road * 16.0 + (n2 - 0.5) * 2.2;
	float rd = 1.0 - smoothstep(1.6, 3.4, dist);
	ALBEDO = mix(c, e, rd * 0.92);
	ROUGHNESS = 1.0;
}
