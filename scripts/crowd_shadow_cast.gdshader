shader_type spatial;
// The market crowd's cast shadows (market_crowd_test.gd): a twin of each villager mesh, skinned by the same
// skeleton so it walks with them, flattened onto the ground (y = 0) along the sun's direction. It is drawn
// only into the crowd's shadow layer, as a plain mask; crowd_shadow_comp.gdshader softens and tints it.
render_mode unshaded, cull_disabled, shadows_disabled;

// The way the sunlight travels, in world space (y must be below 0). x and z set where the shadow falls:
// +x is right on screen, +z toward the camera (down the screen). Shorter y is a lower sun and longer shadows.
uniform vec3 light_dir = vec3(0.45, -1.0, 0.55);
// Fattens the shape (metres, along its normals) before it is flattened, so thin props (a reed crown, a chain)
// still leave a shadow after the shadow layer's blur. 0 for bodies.
uniform float grow = 0.0;

void vertex() {
	vec3 l = normalize(light_dir);
	// Slide the vertex (in world space) along the light until it meets the ground.
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w += normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz) * grow;
	w -= l * (w.y / min(l.y, -0.05));
	w.y = 0.003;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	ALBEDO = vec3(0.0);
}
