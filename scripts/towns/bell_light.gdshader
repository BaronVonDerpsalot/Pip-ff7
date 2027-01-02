shader_type spatial;
// The light that leaves the bell tower when the bell rings (BellLight, docs/recipes/quay.md): a band of gold that runs out over whatever is there,
// roofs, water, people, read off the picture's own depth. Drawn on a card over the whole screen, so it costs one look a pixel while it lasts.
render_mode unshaded, blend_add, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 from = vec3(0.0);
uniform float r = 0.0;          // metres out its front has got
uniform float strength = 0.0;
uniform vec3 gold : source_color = vec3(1.0, 0.76, 0.33);
uniform vec3 rose : source_color = vec3(1.0, 0.47, 0.30);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float rough(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.55);
}

void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float off = length(at.xz - from.xz) + max(0.0, from.y - at.y) * 0.25;
	float behind = r - off;     // how long ago the front went by, in metres
	float front = smoothstep(-0.6, 0.4, behind) * exp(-max(behind, 0.0) * 0.55);
	float wake = smoothstep(-0.5, 1.5, behind) * exp(-max(behind, 0.0) * 0.085);
	float second = smoothstep(5.0, 5.6, behind) * exp(-max(behind - 5.6, 0.0) * 1.1);
	float specks = step(0.975, rough(at.xz * 5.0 + floor(at.y * 5.0) * 7.0)) * wake;
	vec3 c = gold * (front * 1.05 + second * 0.4 + specks * 0.8) + mix(rose, gold, 0.35) * wake * 0.34;
	float here = step(0.000001, d) * smoothstep(900.0, 400.0, length(v.xyz / v.w));
	ALBEDO = c * strength * here;
}
