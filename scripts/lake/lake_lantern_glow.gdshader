shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The light of the lanterns on the lake (THE-319): a halo facing the camera, and a streak on the water that reaches towards it.
// Paint, not light. UV runs -1 to 1; UV2.x says which of the two cards this is.
#include "res://scripts/lake/lake_lantern.gdshaderinc"

uniform float glow = 1.0;

// Forward+ adds light up before the picture's own curve, so the same glow comes out wider and paler there (as in night_look.gdshader).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float HALO = 0.5;
const vec3 DEEPER = vec3(1.0);
#else
const float HALO = 0.24;
const vec3 DEEPER = vec3(1.0, 0.8, 0.5);
#endif

varying flat vec4 own;
varying flat float lies;
varying vec2 world;
varying flat float foot;

void vertex() {
	own = INSTANCE_CUSTOM;
	lies = UV2.x;
	vec3 mid = MODEL_MATRIX[3].xyz + riding(own, TIME);
	float there = step(0.001, own.z);
	// far off it spreads, as a light does over water in the dark: a true-size one would be a speck
	float spread = clamp(length(CAMERA_POSITION_WORLD - mid) / 22.0, 1.0, 2.6);
	foot = 0.3 / spread;
	vec3 at;
	if (lies < 0.5) {
		at = (VIEW_MATRIX * vec4(mid + vec3(0.0, 0.08, 0.0), 1.0)).xyz;
		at += normalize(-at) * 0.5 + vec3(UV * 1.4 * spread * there, 0.0);
		world = vec2(0.0);
	} else {
		vec2 to = CAMERA_POSITION_WORLD.xz - mid.xz;
		to = normalize(to + vec2(0.0001, 0.0));
		vec2 p = mid.xz + (to * (UV.y * 2.8 + 1.9) + vec2(-to.y, to.x) * UV.x * 0.85) * spread * there;
		world = p;
		// only one that is on the water shines on it
		at = (VIEW_MATRIX * vec4(p.x, mid.y - 0.12, p.y, 1.0)).xyz;
	}
	VERTEX = at;
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float r = length(UV);
	float a = max(1.0 - r, 0.0);
	float seen;
	if (lies < 0.5) {
		seen = a * a * HALO * smoothstep(-foot, 0.3, UV.y);   // gone before the water would cut it off
	} else {
		float broken = 0.55 + 0.45 * sin(world.x * 5.0 + sin(world.y * 3.0 + TIME * 0.9) * 1.4) * sin(world.y * 6.0 - TIME * 1.3);
		seen = a * broken * 0.8 * own.y;
	}
	ALBEDO = paper(own) * DEEPER * flicker(own, TIME) * glow * seen;
}
