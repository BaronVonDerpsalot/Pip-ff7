shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// A lamplighter's jar (THE-444): clear in the middle and pale at the edges, where you look along the glass.

void fragment() {
	float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = vec3(0.85, 0.92, 0.95);
	ALPHA = 0.07 + 0.5 * pow(edge, 2.5);
}
