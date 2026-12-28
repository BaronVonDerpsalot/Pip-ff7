shader_type spatial;
// Pip's shape, seen through whatever is well in front of him (PipXray). It draws over everything and then throws away
// every bit of him that nothing is hiding.
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_back, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.1, 1.0);
uniform float clear_by = 0.9;   // metres something must be in front of him, so his own arm and the grass at his feet don't count

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 seen = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float height = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - NODE_POSITION_WORLD.y;
	if (-VERTEX.z - (-seen.z / seen.w) < clear_by || height < 0.2) {
		discard;
	}
	// every other pixel, solid: a see-through shape that comes out even, where blending would draw his face through his head
	if (mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) < 1.0) {
		discard;
	}
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
