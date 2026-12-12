shader_type spatial;
// World-map test trees: little toon cones on the land-cover map's woods, with the terrain's curved horizon.
render_mode unshaded, cull_back, world_vertex_coords;

uniform float curve = 0.0012;
uniform vec3 curve_centre = vec3(0.0);
uniform vec3 colour : source_color = vec3(0.20, 0.45, 0.24);
uniform vec3 light_dir = vec3(0.378, -0.620, -0.688);

// Look levers (scripts/world_map_look.gd), off by default.
uniform float wind : hint_range(0.0, 1.0) = 0.0;
uniform float soft_light : hint_range(0.0, 1.0) = 0.0;

varying vec3 world_normal;

void vertex() {
	world_normal = NORMAL;
	if (wind > 0.0) {
		// Sway from the tip: more the higher the vertex sits on the cone, out of step from tree to tree.
		vec3 origin = MODEL_MATRIX[3].xyz;
		float tip = clamp((VERTEX.y - origin.y) / 1.1 + 0.5, 0.0, 1.0);
		float ph = origin.x * 0.35 + origin.z * 0.27 + TIME * 1.6;
		VERTEX.x += sin(ph) * 0.09 * tip * tip * wind;
		VERTEX.z += sin(ph * 0.7 + 1.0) * 0.05 * tip * tip * wind;
	}
	vec2 d = VERTEX.xz - curve_centre.xz;
	VERTEX.y -= dot(d, d) * curve;
}

void fragment() {
	float ndl = dot(normalize(world_normal), -normalize(light_dir));
	vec3 c = colour * (ndl > 0.2 ? 1.0 : 0.72);
	if (soft_light > 0.0) {
		c = colour * mix(vec3(0.66, 0.74, 0.92), vec3(1.08, 1.0, 0.86), smoothstep(0.0, 0.7, ndl));
	}
	ALBEDO = c;
}
