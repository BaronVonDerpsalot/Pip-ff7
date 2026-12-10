shader_type spatial;
// The market crowd's cast shadows (market_crowd_test.gd): a twin of each villager mesh, skinned by the same
// skeleton so it walks with them, flattened onto the ground (y = 0) along the sun's direction. It is drawn
// only into the crowd's shadow layer, as a plain mask; crowd_shadow_comp.gdshader softens and tints it.
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;

// The way the sunlight travels, in world space (y must be below 0). x and z set where the shadow falls:
// +x is right on screen, +z toward the camera (down the screen). Shorter y is a lower sun and longer shadows.
uniform vec3 light_dir = vec3(0.45, -1.0, 0.55);

void vertex() {
	vec3 l = normalize(light_dir);
	// Slide the vertex along the light until it meets the ground.
	VERTEX -= l * (VERTEX.y / min(l.y, -0.05));
	VERTEX.y = 0.003;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
