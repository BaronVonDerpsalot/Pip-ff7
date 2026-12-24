shader_type spatial;
// Blossom blowing through the night piano's film. It fills a box about the piano and comes round again at its edges.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "film_colour.gdshaderinc"

uniform float now = 0.0;
uniform float share = 0.0;
uniform vec3 blown = vec3(0.0);    // how far the wind has carried them
uniform float whirl = 0.0;         // radians they have gone round
uniform vec3 box = vec3(22.0, 13.0, 22.0);
uniform float ground = -1000.0;

varying float shade;
varying float kind;

mat3 spin(vec3 a) {
	vec3 s = sin(a);
	vec3 c = cos(a);
	return mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x));
}

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 p = mod(s.xyz * box + blown * (0.75 + 0.5 * s.w), box) - box * vec3(0.5, 0.3, 0.5);
	float a = whirl * (0.7 + 0.6 * s.w);
	p.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p.xz;
	p += 0.35 * vec3(sin(now * 1.1 + s.x * 40.0), sin(now * 0.8 + s.y * 40.0), cos(now * 0.9 + s.z * 40.0));
	vec3 edge = abs(p - vec3(0.0, box.y * 0.2, 0.0)) / (box * 0.5);
	float size = (1.0 - smoothstep(0.8, 1.0, max(edge.y, length(edge.xz)))) * smoothstep(0.0, 0.05, share - s.w) * smoothstep(ground, ground + 0.2, p.y);
	size *= smoothstep(0.7, 1.3, length(p - vec3(-0.6, 0.9, -0.2)));   // none in his face
	size *= smoothstep(0.9, 2.4, length((MODELVIEW_MATRIX * vec4(p, 1.0)).xyz));   // nor against the lens
	vec3 v = VERTEX;
	v.y = 0.35 * v.x * v.x * 8.0;
	mat3 m = spin(vec3(now * (1.0 + s.x) + s.y * 20.0, now * 0.7 + s.z * 20.0, 0.0));
	shade = 0.72 + 0.28 * abs((m * vec3(0.0, 1.0, 0.0)).y);
	kind = s.z;
	VERTEX = p + m * v * size * (0.7 + 0.6 * s.y);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	if (length(vec2(q.x * (1.45 - 0.35 * q.y), q.y)) > 0.95) {
		discard;
	}
	vec3 c = mix(vec3(0.98, 0.58, 0.7), vec3(1.0, 0.82, 0.86), step(0.45, kind));
	c = mix(c, vec3(1.0, 0.75, 0.38), step(0.86, kind));
	ALBEDO = as_seen(c * shade * (0.85 + 0.15 * q.y), OUTPUT_IS_SRGB);
}
