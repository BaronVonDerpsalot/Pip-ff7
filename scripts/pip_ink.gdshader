shader_type spatial;
// Live 3D Pip's finish (trial), drawn as a full-frame quad over everything in his viewport:
// - the watercolour blotch and paper grain, multiplied over him in screen space (as the sprites' are);
// - optionally the second way of drawing his lines: edges found in the depth buffer (silhouette and
//   where parts overlap) and in normals rebuilt from it (folds), with a wobble whose seed steps every
//   few frames so the line boils.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

// Paper grain: the sprites' own 320px texture, at the same strength, normalised by its median.
uniform sampler2D grain_tex : filter_linear, repeat_enable, hint_default_white;
uniform float grain_strength = 0.15;
uniform float grain_norm = 1.0;
// How many times the 320px grain tiles across the frame: 1 for Pip, frame / 320 for bigger characters, so the grain stays the same size.
uniform float grain_tiles = 1.0;
// Boiling paper: the grain jumps to a new spot each time the lines boil (seed below), so the paper shimmers
// in step with the line redraw, like hand-drawn frames each drawn on a fresh sheet.
uniform bool boil_paper = false;
// Watercolour blotch (Blender: noise scale 2.2 into a ramp from 0.86 to 1.04).
uniform float blotch_scale = 2.2;
uniform vec3 blotch_low = vec3(0.86, 0.82, 0.84);
uniform vec3 blotch_high = vec3(1.04, 1.02, 1.0);

uniform bool edge_lines = true;
uniform vec4 ink : source_color = vec4(0.16, 0.10, 0.09, 0.85);
// How far (frame pixels) the line reaches each side of an edge, and how far its wobble shifts it.
uniform float line_px = 1.0;
uniform float wobble_px = 0.8;
// Edge thresholds: a depth jump (model units) and a bend between normals (1 - cos angle).
uniform float depth_edge = 0.12;
uniform float normal_edge = 0.35;
// Stepped time (pip_live3d.gd): the line's wobble changes with it.
uniform float seed = 0.0;
// Anything nearer than this (model units from the camera) is Pip; the rest is empty background.
uniform float far_cut = 40.0;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		s += a * vnoise(p);
		p *= 2.0;
		a *= 0.55;
	}
	return s;
}

vec3 view_pos(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

vec3 normal_at(vec2 uv, vec2 px, mat4 inv_proj) {
	vec3 dx = view_pos(uv + vec2(px.x, 0.0), inv_proj) - view_pos(uv - vec2(px.x, 0.0), inv_proj);
	vec3 dy = view_pos(uv + vec2(0.0, px.y), inv_proj) - view_pos(uv - vec2(0.0, px.y), inv_proj);
	return normalize(cross(dx, dy));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float dist = -view_pos(uv, INV_PROJECTION_MATRIX).z;
	float covered = dist < far_cut ? 1.0 : 0.0;

	vec3 col = texture(screen_tex, uv).rgb;
	float blotch = smoothstep(0.3, 0.7, fbm(uv * blotch_scale * 2.0 + vec2(3.1, 7.7)));
	col *= mix(blotch_low, blotch_high, blotch);
	vec2 grain_uv = uv * grain_tiles;
	if (boil_paper) {
		grain_uv += vec2(hash2(vec2(seed, 0.37)), hash2(vec2(1.91, seed)));
	}
	float g = texture(grain_tex, grain_uv).r;
	col *= (1.0 - grain_strength * (1.0 - g)) / grain_norm;

	float line = 0.0;
	if (edge_lines) {
		vec2 w = vec2(vnoise(uv * 90.0 + seed * 13.0), vnoise(uv * 90.0 + 41.0 + seed * 7.0)) - 0.5;
		vec2 c = uv + w * 2.0 * wobble_px * px;
		vec3 p0 = view_pos(c, INV_PROJECTION_MATRIX);
		bool in0 = -p0.z < far_cut;
		vec3 n0 = normal_at(c, px, INV_PROJECTION_MATRIX);
		vec2 dirs[4] = vec2[](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1));
		for (int i = 0; i < 4; i++) {
			vec2 s = c + dirs[i] * line_px * px;
			vec3 p1 = view_pos(s, INV_PROJECTION_MATRIX);
			bool in1 = -p1.z < far_cut;
			if (in0 != in1) {
				line = 1.0;  // silhouette
			} else if (in0) {
				if (abs(p1.z - p0.z) > depth_edge) {
					line = 1.0;  // one part in front of another
				} else if (1.0 - dot(n0, normal_at(s, px, INV_PROJECTION_MATRIX)) > normal_edge) {
					line = max(line, 0.8);  // a fold
				}
			}
		}
	}
	float a = line * ink.a;
	ALBEDO = mix(col, ink.rgb, a);
	ALPHA = max(covered, a);
}
