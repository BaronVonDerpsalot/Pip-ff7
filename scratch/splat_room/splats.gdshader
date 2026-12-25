shader_type spatial;
// Draws a room's splats, furthest first (splats.gd gives the order). Each is a square in the room, not on the screen: it lies in
// the plane through the blob's middle where lines of sight from the camera are closest to that middle, counted in the blob's own
// sizes. For a flat patch of floor that is the floor itself. The usual way, an ellipse on the screen, smears such a patch up in
// front of whatever stands on it when the camera is low, which looks like fog. They write no depth but do read it.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform highp sampler2D order_tex : filter_nearest, repeat_disable;
uniform highp sampler2D pos_tex : filter_nearest, repeat_disable;
uniform highp sampler2D axes_a_tex : filter_nearest, repeat_disable;   // turn (a quaternion's x y z), log2 of the first size
uniform highp sampler2D axes_b_tex : filter_nearest, repeat_disable;   // log2 of the other two sizes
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
		vec4 a = texelFetch(axes_a_tex, cell, 0);
		vec2 b = texelFetch(axes_b_tex, cell, 0).rg;
		colour = texelFetch(colour_tex, cell, 0);
		vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
		vec3 q = a.xyz;
		float w = sqrt(max(1.0 - dot(q, q), 0.0));
		mat3 turn = mat3(VIEW_MATRIX) * mat3(
			vec3(1.0 - 2.0 * (q.y * q.y + q.z * q.z), 2.0 * (q.x * q.y + w * q.z), 2.0 * (q.x * q.z - w * q.y)),
			vec3(2.0 * (q.x * q.y - w * q.z), 1.0 - 2.0 * (q.x * q.x + q.z * q.z), 2.0 * (q.y * q.z + w * q.x)),
			vec3(2.0 * (q.x * q.z + w * q.y), 2.0 * (q.y * q.z - w * q.x), 1.0 - 2.0 * (q.x * q.x + q.y * q.y)));
		// half a pixel fatter all round, so thin ones don't flicker
		float pixel = 0.9 * length(v) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		vec3 size = sqrt(exp2(2.0 * vec3(a.w, b)) + pixel * pixel);
		// Where the camera is, in the blob's own turn and sizes; the square is at right angles to that.
		vec3 eye = (transpose(turn) * v) / size;
		float off = length(eye);
		vec3 n = eye / max(off, 1e-6);
		vec3 e1 = normalize(abs(n.x) < 0.6 ? cross(n, vec3(1.0, 0.0, 0.0)) : cross(n, vec3(0.0, 1.0, 0.0)));
		vec3 e2 = cross(n, e1);
		colour.a *= smoothstep(1.0, 2.0, off);   // the camera is inside it
		// Out to where it's too faint to matter, and no further.
		float reach = min(sqrt(2.0 * max(log(max(colour.a / faintest, 1.0)), 0.0)), 2.6);
		at = VERTEX.xy * reach;
		if (reach > 0.0) {
			POSITION = PROJECTION_MATRIX * vec4(v + turn * (size * (e1 * at.x + e2 * at.y)), 1.0);
		}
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
