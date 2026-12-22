shader_type spatial;
// The murk coming over a village wall (scripts/murk_wall.gd): one ring-shaped sheet. UV.y runs from the outside foot (0), up
// the back, over the crest and down to the lip that creeps in along the ground (1); UV.x goes once round. Everything is
// worked out here from three numbers the script moves: rise (how high the crest stands), lip (how far in the front has come,
// in metres from the middle) and shove (a push outward on the beat).
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float rise : hint_range(0.0, 1.0) = 0.0;
uniform float lip = 26.0;
uniform float wall = 30.0;
uniform float height = 13.0;
uniform float shove = 0.0;
uniform float t = 0.0;
uniform vec3 deep : source_color = vec3(0.035, 0.06, 0.045);
uniform vec3 body : source_color = vec3(0.10, 0.16, 0.08);
uniform vec3 sick : source_color = vec3(0.42, 0.55, 0.16);
varying vec3 at;
varying float up;
varying float edge;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float lumps(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.12;
}

vec3 sheet(vec2 uv) {
	float a = uv.x * TAU;
	vec2 dir = vec2(sin(a), cos(a));
	// the front reaches further in some places than others, in slow fingers
	float finger = lumps(dir * 3.2 + vec2(t * 0.05, 4.0));
	float inner = lip + (finger - 0.5) * 9.0 + shove * (0.6 + finger);
	float crest = height * rise * (0.72 + 0.56 * lumps(dir * 4.0 + vec2(9.0, t * 0.12)));
	float r;
	float y;
	if (uv.y < 0.25) {
		float k = uv.y / 0.25;
		r = wall + 5.0 - 4.0 * k;
		y = crest * sin(k * 1.5708);
	} else if (uv.y < 0.62) {
		// over the top and down the near face, bellying out like something thick
		float k = (uv.y - 0.25) / 0.37;
		float foot = max(inner + 2.0, wall - 7.0);
		r = mix(wall + 1.0, foot, k * k * 0.75 + k * 0.25);
		y = mix(crest, 0.75 * rise, smoothstep(0.0, 1.0, k));
	} else {
		float k = (uv.y - 0.62) / 0.38;
		float foot = max(inner + 2.0, wall - 7.0);
		r = mix(foot, inner, k);
		y = 0.75 * rise * sqrt(max(1.0 - k, 0.0));
	}
	vec2 p = dir * r;
	float big = lumps(p * 0.35 + vec2(0.0, -t * 0.35) + y * 0.12);
	y += (big - 0.45) * rise * mix(1.1, 0.35, smoothstep(0.55, 0.75, uv.y)) * smoothstep(1.0, 0.9, uv.y);
	return vec3(p.x, max(y, -0.4), p.y);
}

void vertex() {
	vec3 p = sheet(UV);
	vec3 px = sheet(UV + vec2(0.004, 0.0));
	vec3 py = sheet(UV + vec2(0.0, 0.012));
	VERTEX = p;
	NORMAL = normalize(cross(px - p, py - p) + vec3(0.0, 0.0001, 0.0));
	at = p;
	up = p.y;
	edge = UV.y;
}

void fragment() {
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 world_n = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float light = 0.5 + 0.5 * dot(normalize(world_n), normalize(vec3(-0.35, 0.8, 0.45)));
	// bands that slide down the face, so it always looks as if it is pouring
	float pour = lumps(vec2(atan(at.x, at.z) * 9.0, up * 0.32 + length(at.xz) * 0.22 + t * 0.55));
	vec3 c = mix(deep, body, step(0.42, light * 0.55 + pour * 0.5));
	c = mix(c, body * 1.7, step(0.66, light * 0.5 + pour * 0.55) * 0.8);
	// the rim it glows along: the lip on the ground, and the edge against the sky
	float rim = pow(1.0 - abs(dot(n, normalize(VIEW))), 3.0);
	float front = smoothstep(0.93, 0.985, edge) + smoothstep(0.62, 0.7, pour) * 0.25;
	c = mix(c, sick, clamp(front * 0.85 + rim * 0.35, 0.0, 1.0));
	if (rise < 0.01) {
		discard;
	}
	ALBEDO = c;
}
