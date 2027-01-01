shader_type spatial;
// Loose lights on their way somewhere (light_swarm.gd). Each goes INSTANCE_CUSTOM.xyz from where its instance stands, setting off at
// INSTANCE_CUSTOM.w seconds. COLOR: r a number of its own, g how long it takes (times 10 s), b how high it goes over the way (times 20 m).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float t = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.86, 0.5);
uniform float big = 0.3;
varying float shine;

vec3 where(float k, vec3 from, vec3 to, float seed, float up) {
	float e = smoothstep(0.0, 1.0, k);
	vec3 p = mix(from, to, e);
	float free = sin(3.14159 * k);   // loose in the middle, held at both ends
	p.y += free * up;
	float a = seed * 43.0 + k * (5.0 + 4.0 * fract(seed * 7.0));
	p.xz += vec2(cos(a), sin(a)) * free * (0.8 + 2.2 * fract(seed * 13.0));
	return p;
}

void vertex() {
	float k = (t - INSTANCE_CUSTOM.w) / (COLOR.g * 10.0);
	vec3 from = MODEL_MATRIX[3].xyz;
	shine = step(0.0, k) * smoothstep(0.0, 0.06, k) * (1.0 - smoothstep(0.93, 1.0, k));
	k = clamp(k, 0.0, 1.0);
	vec3 way = INSTANCE_CUSTOM.xyz;   // from the start to the end of it
	vec3 a = (VIEW_MATRIX * vec4(where(k, from, from + way, COLOR.r, COLOR.b * 20.0), 1.0)).xyz;
	vec3 b = (VIEW_MATRIX * vec4(where(max(k - 0.035, 0.0), from, from + way, COLOR.r, COLOR.b * 20.0), 1.0)).xyz;
	vec2 run = a.xy - b.xy;
	float far = length(run);
	vec2 along = far > 0.001 ? run / far : vec2(0.0, 1.0);
	float s = big * (0.6 + 0.8 * fract(COLOR.r * 29.0)) * (0.85 + 0.15 * sin(t * 7.0 + COLOR.r * 50.0));
	vec2 q = VERTEX.xy * s;
	float tail = VERTEX.y < 0.0 ? min(far, 1.6) : 0.0;   // drawn out behind it
	vec3 v = a + vec3(along * (q.y - tail) + vec2(-along.y, along.x) * q.x, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.35, 0.0, d);
	float glow = pow(max(1.0 - d, 0.0), 2.2);
	ALBEDO = mix(tint, vec3(1.0), core * 0.8) * (glow * 0.7 + core) * shine;
}
