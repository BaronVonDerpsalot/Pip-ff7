shader_type spatial;
// The murk coming over a village wall (scripts/murk_wall.gd): one ring-shaped sheet. UV.y runs from the outside foot (0), up
// the back, over the crest and down to the lip that creeps in along the ground (1); UV.x goes once round. Everything is
// worked out here from three numbers the script moves: rise (how high the crest stands), lip (how far in the front has come,
// in metres from the middle) and shove (a push outward on the beat).
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float rise : hint_range(0.0, 1.0) = 0.0;
uniform float lip = 26.0;
uniform float wall = 30.0;
uniform float height = 13.0;
uniform float shove = 0.0;
uniform float t = 0.0;
uniform float eyes : hint_range(0.0, 1.0) = 0.0;   // how many of them are open
uniform vec3 deep : source_color = vec3(0.012, 0.016, 0.022);
uniform vec3 body : source_color = vec3(0.055, 0.075, 0.06);
uniform vec3 stare : source_color = vec3(0.86, 0.66, 1.0);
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
	// arms stand up out of the crest here and there, and hang over whatever is under them
	float arm = pow(1.0 - abs(2.0 * noise(vec2(cos(a), sin(a)) * 5.5 + vec2(20.0, t * 0.09)) - 1.0), 7.0);
	float crest = height * rise * (0.66 + 0.5 * lumps(dir * 4.0 + vec2(9.0, t * 0.12)) + 0.55 * arm * rise);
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
		r = mix(wall + 1.0, foot, k * k * 0.75 + k * 0.25) - arm * rise * 4.5 * sin(k * 3.1416);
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

// Pairs of eyes in the face of it, `p` in metres (round, up): narrow, slanting in, never all awake at once.
float watching(vec2 p) {
	vec2 cell = vec2(5.4, 2.7);
	vec2 id = floor(p / cell);
	float who = hash(id + 31.0);
	float which = hash(id + 7.0);
	if (who > 0.62 || id.y < 0.5) {
		return 0.0;
	}
	float big = mix(0.55, 1.35, which * which);
	vec2 q = p - (id + 0.5) * cell - (vec2(hash(id + 3.0), hash(id + 11.0)) - 0.5) * vec2(1.6, 0.7);
	q /= big;
	q.x += sin(t * 0.4 + who * 40.0) * 0.12;
	float open = smoothstep(which * 0.75, which * 0.75 + 0.25, eyes);
	open *= smoothstep(0.0, 0.05, abs(fract(t * 0.13 + who * 9.0) - 0.5));   // a blink
	vec2 e = vec2(abs(q.x) - 0.62, q.y);
	e.y -= e.x * 0.42;   // the inner corners low: it is not pleased
	float lid = (0.25 - e.x * e.x * 1.5) * open;
	float soft = max(fwidth(e.y) * 1.2, 0.015);
	float shape = smoothstep(-soft, soft, lid - abs(e.y));
	float slit = smoothstep(0.035, 0.035 + soft, abs(e.x + 0.03));
	float glow = exp(-dot(e, e) * 5.0) * 0.22 * open;
	return clamp(shape * slit * smoothstep(0.0, 0.03, lid) + glow, 0.0, 1.0);
}


void fragment() {
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 world_n = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float light = 0.5 + 0.5 * dot(normalize(world_n), normalize(vec3(-0.35, 0.8, 0.45)));
	// long runs that slide down the face, so it always looks as if it is pouring
	float round_ = atan(at.x, at.z);
	float run = up * 0.10 + length(at.xz) * 0.16 + t * 0.32;
	float pour = noise(vec2(round_ * 34.0, run)) * 0.6 + noise(vec2(round_ * 83.0 + 5.0, run * 2.2)) * 0.4;
	vec3 c = mix(deep, body, smoothstep(0.50, 0.56, light * 0.45 + pour * 0.5));
	c = mix(c, body * 2.1, smoothstep(0.70, 0.75, light * 0.4 + pour * 0.55));
	// the rim it glows along: the lip on the ground, and the edge against the sky
	float rim = pow(1.0 - abs(dot(n, normalize(VIEW))), 3.0);
	float front = smoothstep(0.93, 0.985, edge) + smoothstep(0.7, 0.8, pour) * 0.12;
	c = mix(c, sick, clamp(front * 0.85 + rim * 0.35, 0.0, 1.0));
	// and it looks back
	if (eyes > 0.0 && edge > 0.24 && edge < 0.62) {
		c = mix(c, stare, watching(vec2(round_ * 26.0, up)));
	}
	if (rise < 0.01) {
		discard;
	}
	ALBEDO = c;
}
