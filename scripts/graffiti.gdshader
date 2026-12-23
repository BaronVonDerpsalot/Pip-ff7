// Writing on a wall (Graffiti). Drawn on a thin box round the wall's face: each pixel finds the wall behind it from the
// depth picture, so the writing follows every bump of the plaster and stops at anything in front. It multiplies what is
// already drawn, so the wall's own light, shade and time of day show through it. A little worn, and gone with distance, so
// from afar the town looks as clean as ever.
shader_type spatial;
render_mode blend_mul, unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D stencil : filter_linear_mipmap, repeat_disable;
uniform vec3 ink : source_color = vec3(0.2, 0.13, 0.12);
uniform float strength : hint_range(0.0, 1.0) = 0.7;
uniform float wear : hint_range(0.0, 1.0) = 0.3;
uniform vec3 size_m = vec3(1.4, 0.8, 0.5);
uniform float fade_from = 22.0;
uniform float fade_to = 36.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	view /= view.w;
	vec3 on_wall = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * view).xyz;
	vec2 at = on_wall.xy / size_m.xy;
	vec2 uv = vec2(at.x + 0.5, 0.5 - at.y);
	// The mip is picked from the distance: at the wall's edges the neighbouring pixels lie metres apart.
	float texel_m = size_m.x / float(textureSize(stencil, 0).x);
	float pixel_m = -view.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float a = textureLod(stencil, uv, log2(max(pixel_m / texel_m, 1.0))).a;
	bool off = any(greaterThan(abs(on_wall), size_m * 0.5));
	float patchy = noise(on_wall.xy * 5.0 + 40.0) * 0.6 + noise(on_wall.xy * 23.0 + 40.0) * 0.4;
	a *= strength * (1.0 - wear * patchy) * (1.0 - smoothstep(fade_from, fade_to, -view.z));
	ALBEDO = off ? vec3(1.0) : mix(vec3(1.0), ink, a);
}
