shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// One flash of sun, far too bright for the picture: a white heart, long thin arms, and its red, green and blue come apart towards the edges as
// through a cheap lens. The split is in the flash, never on the screen. Each lives on its own facet: it swells and goes as the view of it turns, and
// when it is out its square has no size, so it costs nothing. INSTANCE_CUSTOM: seed, size in metres, birth (0 = always there), how long it lasts.
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
uniform float now = 0.0;
uniform float gain = 5.0;            // how far past white
uniform float turning = 5.0;         // how much a step to the side changes them. Kept low on purpose: no fast flashing
uniform float share = 0.50;          // higher, fewer lit at once
uniform float strength = 1.0;
uniform float keep = 1.0;            // the share of them still there: fewer the faster the picture moves (NebulaPool)
varying flat float lit;
varying flat vec2 lens;
varying flat float turn;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 look = at - CAMERA_POSITION_WORLD;
	float off = length(look);
	look /= off;
	float a = seed * 6.2831853;
	float swing = sin(dot(look.xz, vec2(cos(a), sin(a))) * turning + look.y * turning * 1.3 + now * (0.55 + 0.65 * fract(seed * 17.0)) + seed * 90.0);
	lit = smoothstep(share, 1.0, swing);
	float life = INSTANCE_CUSTOM.z > 0.0 ? 1.0 - smoothstep(0.4, 1.0, (now - INSTANCE_CUSTOM.z) / max(INSTANCE_CUSTOM.w, 0.01)) : 1.0;
	lit *= smoothstep(0.0, 0.12, keep * 1.12 - fract(seed * 53.0));
	lit *= life * strength * (1.0 - night);
	float size = INSTANCE_CUSTOM.y * (0.12 + 0.88 * lit) * (1.0 + off * 0.035) * step(0.01, lit);
	vec4 mid = VIEW_MATRIX * vec4(at, 1.0);
	mid.xyz *= 1.0 - min(0.12 / max(-mid.z, 0.2), 0.3);       // a touch nearer, clear of what it sits on
	vec4 seen = PROJECTION_MATRIX * mid;
	lens = seen.xy / max(seen.w, 0.01);                        // the split grows towards the edge of the picture, and never quite goes
	lens += normalize(lens + 0.001) * 0.35;
	turn = (fract(seed * 5.0) - 0.5) * 0.5;
	POSITION = PROJECTION_MATRIX * (mid + vec4(VERTEX.xy * size, 0.0, 0.0));
}

float star(vec2 p, float reach) {
	float r = length(p);
	vec2 q = abs(p);
	float arms = exp(-q.y * 70.0 / reach) * exp(-q.x * 6.5 / reach) + exp(-q.x * 70.0 / reach) * exp(-q.y * 9.0 / reach);
	vec2 s = abs(vec2(p.x + p.y, p.x - p.y)) * 0.7071;
	arms += 0.35 * (exp(-s.y * 90.0 / reach) * exp(-s.x * 15.0 / reach) + exp(-s.x * 90.0 / reach) * exp(-s.y * 15.0 / reach));
	float ring = exp(-pow((r - 0.27 * reach) * 30.0, 2.0)) * 0.035;
	return arms + exp(-r * r * 420.0) * 2.0 + exp(-r * 13.0) * 0.16 + ring;
}

void fragment() {
	vec2 p = UV - 0.5;
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	vec2 apart = lens * 0.030;
	vec3 c = vec3(star(p - apart, 1.22), star(p, 1.0), star(p + apart, 0.82));
	c *= smoothstep(0.5, 0.3, length(p));
	ALBEDO = shown(max(c - 0.012, 0.0) * gain * smoothstep(0.0, 0.45, lit), OUTPUT_IS_SRGB);
}
