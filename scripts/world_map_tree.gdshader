shader_type spatial;
// World-map test trees: little toon cones on the land-cover map's woods, with the terrain's curved horizon.
render_mode unshaded, cull_back, world_vertex_coords;

uniform float curve = 0.0012;
uniform vec3 curve_centre = vec3(0.0);
uniform vec3 colour : source_color = vec3(0.20, 0.45, 0.24);
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);

varying vec3 world_normal;

void vertex() {
	world_normal = NORMAL;
	vec2 d = VERTEX.xz - curve_centre.xz;
	VERTEX.y -= dot(d, d) * curve;
}

void fragment() {
	float ndl = dot(normalize(world_normal), -normalize(light_dir));
	ALBEDO = colour * (ndl > 0.2 ? 1.0 : 0.72);
}
