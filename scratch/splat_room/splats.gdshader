shader_type spatial;
// Draws a room's splats, furthest first (splats.gd gives the order). Each is a flat square facing the camera, stretched to the
// ellipse its 3D blob makes on the screen and faded from the middle. They write no depth but do read it, so whatever is solid
// (Pip) is covered by the splats in front of him and covers the ones behind.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform highp sampler2D order_tex : filter_nearest, repeat_disable;
uniform highp sampler2D pos_tex : filter_nearest, repeat_disable;
uniform highp sampler2D cov_a_tex : filter_nearest, repeat_disable;   // xx xy xz yy, in square centimetres
uniform highp sampler2D cov_b_tex : filter_nearest, repeat_disable;   // yz zz
uniform sampler2D colour_tex : filter_nearest, repeat_disable;
uniform int count = 0;
// The faintest a splat's edge is drawn. Most of the cost is big faint splats lying over each other, a hundred deep.
uniform float faintest = 0.008;
// Pip's shadow: where he stands (the ground under him), and how strong it is (it fades as he jumps).
uniform vec3 shadow_at = vec3(0.0, -100.0, 0.0);
uniform float shadow_size = 0.2;
uniform float shadow_dark = 0.0;

varying vec4 colour;
varying vec2 at;
varying flat float shaded;

const int PER_ROW = 1024;
const int BATCH = 128;   // splats in one instance's mesh (splats.gd)

void vertex() {
	int i = INSTANCE_ID * BATCH + int(VERTEX.z + 0.5);
	POSITION = vec4(2.0, 2.0, 2.0, 1.0);   // off the screen until it's shown to be on it
	colour = vec4(0.0);
	at = vec2(0.0);
	shaded = 0.0;
	if (i < count) {
		int s = int(texelFetch(order_tex, ivec2(i % PER_ROW, i / PER_ROW), 0).r + 0.5);
		ivec2 cell = ivec2(s % PER_ROW, s / PER_ROW);
		vec3 p = texelFetch(pos_tex, cell, 0).xyz;
		vec4 a = texelFetch(cov_a_tex, cell, 0) * 1e-4;
		vec2 b = texelFetch(cov_b_tex, cell, 0).rg * 1e-4;
		colour = texelFetch(colour_tex, cell, 0);
		vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
		mat3 turn = mat3(VIEW_MATRIX);
		mat3 cov = turn * mat3(vec3(a.x, a.y, a.z), vec3(a.y, a.w, b.x), vec3(a.z, b.x, b.y)) * transpose(turn);
		vec2 f = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE * 0.5;
		float z = v.z;
		vec3 jx = vec3(-f.x / z, 0.0, f.x * v.x / (z * z));
		vec3 jy = vec3(0.0, -f.y / z, f.y * v.y / (z * z));
		vec3 cx = cov * jx;
		float xx = dot(jx, cx) + 0.2;
		float xy = dot(jy, cx);
		float yy = dot(jy, cov * jy) + 0.2;
		float mid = (xx + yy) * 0.5;
		float off = length(vec2((xx - yy) * 0.5, xy));
		float big = mid + off;
		float small = max(mid - off, 0.1);
		vec2 way = abs(xy) < 1e-4 ? (xx >= yy ? vec2(1.0, 0.0) : vec2(0.0, 1.0)) : normalize(vec2(xy, big - xx));
		// Out to where it's too faint to matter, and no further.
		float reach = min(sqrt(2.0 * max(log(max(colour.a / faintest, 1.0)), 0.0)), 2.6);
		at = VERTEX.xy * reach;
		vec2 px = at.x * min(sqrt(big), 700.0) * way + at.y * min(sqrt(small), 700.0) * vec2(-way.y, way.x);
		vec4 clip = PROJECTION_MATRIX * vec4(v, 1.0);
		clip.xy += px / (VIEWPORT_SIZE * 0.5) * clip.w;
		POSITION = clip;
		// The colours stay screen colours: Compatibility takes them as such, and in Forward+ gamma_blend.gd makes the picture match.
		shaded = shadow_dark * (1.0 - smoothstep(0.05, 0.14, abs(p.y - shadow_at.y)));
	}
}

void fragment() {
	float alpha = colour.a * exp(-0.5 * dot(at, at));
	if (alpha < faintest * 0.8) {
		discard;
	}
	ALPHA = alpha;
	ALBEDO = colour.rgb;
	if (shaded > 0.01) {
		// Where this pixel's line of sight meets the ground he stands on.
		vec2 ndc = SCREEN_UV * 2.0 - 1.0;
		vec3 ray = mat3(INV_VIEW_MATRIX) * vec3(ndc.x / PROJECTION_MATRIX[0][0], -ndc.y / abs(PROJECTION_MATRIX[1][1]), -1.0);
		vec3 eye = INV_VIEW_MATRIX[3].xyz;
		vec2 hit = eye.xz + ray.xz * (shadow_at.y - eye.y) / min(ray.y, -0.001);
		float d = length(hit - shadow_at.xz) / shadow_size;
		ALBEDO *= 1.0 - shaded * (1.0 - smoothstep(0.35, 1.0, d));
	}
}
