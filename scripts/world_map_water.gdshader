shader_type spatial;
// World-map test sea: flat water at sea level with the terrain's curved horizon, a slow shimmer, and a pale
// band of foam where it's shallow (read from the height map, whose blue channel marks water).
render_mode unshaded, cull_back, world_vertex_coords;

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float map_size = 512.0;
uniform float curve = 0.0012;
uniform vec3 curve_centre = vec3(0.0);
uniform vec3 deep : source_color = vec3(0.16, 0.38, 0.62);
uniform vec3 shallow : source_color = vec3(0.30, 0.62, 0.74);
uniform vec3 foam : source_color = vec3(0.92, 0.96, 0.98);

varying vec3 world_pos;

void vertex() {
	world_pos = VERTEX;
	vec2 d = VERTEX.xz - curve_centre.xz;
	VERTEX.y -= dot(d, d) * curve;
}

void fragment() {
	vec2 uv = world_pos.xz / map_size + 0.5;
	vec4 h = texture(height_tex, uv);
	float land = 1.0 - h.b;
	// Inside the map, water next to land is shallow; off the map it's open sea.
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float near_land = inside * smoothstep(0.0, 0.9, land);
	vec3 col = mix(deep, shallow, near_land);
	float wave = sin(world_pos.x * 0.7 + TIME * 0.8) * sin(world_pos.z * 0.6 - TIME * 0.6);
	col += vec3(0.04) * wave;
	col = mix(col, foam, smoothstep(0.55, 0.9, near_land + wave * 0.15) * 0.7);
	ALBEDO = col;
}
