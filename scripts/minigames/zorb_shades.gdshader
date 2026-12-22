shader_type spatial;
// Mirrored lenses: sunset on top, petrol at the bottom, one hard glint.
render_mode unshaded, cull_disabled;

void fragment() {
	vec3 top = vec3(1.0, 0.45, 0.05);
	vec3 mid = vec3(0.85, 0.08, 0.45);
	vec3 low = vec3(0.05, 0.25, 0.65);
	vec3 col = UV.y < 0.5 ? mix(top, mid, UV.y * 2.0) : mix(mid, low, UV.y * 2.0 - 1.0);
	float glint = step(abs(UV.x - 0.3 - (0.5 - UV.y) * 0.08), 0.018) + step(abs(UV.x - 0.345 - (0.5 - UV.y) * 0.08), 0.008);
	col = mix(col, vec3(1.0), min(glint, 1.0));
	ALBEDO = col;
}
