shader_type spatial;
// The market crowd's contact shadow (market_crowd_test.gd): a soft dark patch on the ground right under a
// villager's feet, so they stand on the cobbles instead of floating over them. Drawn only into the crowd's
// shadow layer; crowd_shadow_comp.gdshader tints it.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Darkness at the centre (0 to 1), and where the fade starts (0 centre, 1 rim).
uniform float darkness : hint_range(0.0, 1.0) = 0.85;
uniform float core : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = darkness * (1.0 - smoothstep(core, 1.0, d));
}
