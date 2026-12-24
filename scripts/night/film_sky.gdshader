shader_type spatial;
// The sky of the night piano's film (NightFilm): a dome round the camera with the evening's colours, stars that come out and
// go in, a veil of light and a moon that is as big as the picture wants.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform float come = 1.0;
uniform vec3 top : source_color = vec3(0.03, 0.05, 0.16);
uniform vec3 mid : source_color = vec3(0.1, 0.14, 0.32);
uniform vec3 low : source_color = vec3(0.2, 0.2, 0.4);
uniform vec3 moon_at = vec3(-0.4, 0.33, -0.9);
uniform float moon_wide = 0.05;    // radius, radians
uniform vec3 moon_colour : source_color = vec3(1.0, 0.95, 0.82);
uniform float halo = 1.0;
uniform float stars = 1.0;
uniform float veil = 0.0;          // the milky way and the curtains of light
uniform vec3 veil_colour : source_color = vec3(0.4, 0.9, 0.8);
uniform float now = 0.0;

varying vec3 toward;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.17;
}

// Stars on a grid of cells: how much light, and which kind.
vec3 star_layer(vec3 d, float cells, float share, float size) {
	vec3 p = d * cells;
	vec3 id = floor(p);
	float h = hash(id + cells);
	if (h > share) {
		return vec3(0.0);
	}
	vec3 at = id + 0.3 + 0.4 * vec3(hash(id + 11.0), hash(id + 23.0), hash(id + 37.0));
	float far = length(cross(at, d));
	float k = hash(id + 51.0);
	float bright = pow(max(0.0, 1.0 - far / size), 2.5);
	float cross_ = max(0.0, 1.0 - far / (size * 3.0)) * 0.08;
	float twinkle = 0.65 + 0.35 * sin(now * (1.0 + 3.0 * k) + k * 40.0);
	vec3 c = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.86, 0.68), step(0.6, k));
	return c * (bright + cross_) * twinkle * (0.5 + k);
}

void vertex() {
	toward = VERTEX;
}

void fragment() {
	vec3 d = normalize(toward);
	float up = d.y;
	vec3 sky = mix(mid, top, smoothstep(0.08, 0.75, up));
	sky = mix(low, sky, smoothstep(-0.12, 0.26, up + 0.05 * (noise(d * 3.0) - 0.5)));
	sky = mix(low * 0.7, sky, smoothstep(-0.6, -0.05, up));
	vec3 m = normalize(moon_at);
	float off = acos(clamp(dot(d, m), -1.0, 1.0));
	float in_moon = 1.0 - smoothstep(moon_wide * 0.985, moon_wide * 1.01, off);
	// The band of the milky way, and light hanging in folds.
	float band = exp(-pow(dot(d, normalize(vec3(0.5, 0.62, 0.6))) * 3.2, 2.0));
	float dusty = fbm(d * 6.0 + 2.0);
	vec3 light = mix(vec3(0.5, 0.55, 0.95), vec3(1.0, 0.75, 0.85), dusty) * band * smoothstep(0.35, 0.8, dusty) * 0.32;
	float along = atan(d.x, -d.z);
	float fold = noise(vec3(along * 2.2 + now * 0.05, now * 0.06, 1.0));
	float edge = 0.12 + 0.3 * fold;
	float hang = smoothstep(edge, edge + 0.03, up) * exp(-(up - edge) * 4.5) * (0.35 + 0.65 * noise(vec3(along * 26.0, now * 0.35, up * 1.5)));
	light += mix(veil_colour, veil_colour.zxy, smoothstep(0.0, 0.5, up - edge)) * hang * 0.75;
	sky += light * veil;
	if (stars > 0.0) {
		vec3 s = star_layer(d, 70.0, 0.05 * stars, 0.13) + star_layer(d, 130.0, 0.07 * stars, 0.17) * 0.6;
		s += star_layer(d, 200.0, 0.10 * stars * (0.5 + band), 0.24) * 0.35;
		sky += s * 1.5 * smoothstep(-0.05, 0.12, up) * (1.0 - in_moon) * min(1.0, stars * 3.0);
	}
	float glow = exp(-max(off - moon_wide, 0.0) * 5.0) * 0.34 + exp(-max(off - moon_wide, 0.0) * 22.0) * 0.3;
	sky += moon_colour * glow * halo * (1.0 - in_moon);
	if (in_moon > 0.0) {
		vec3 side = normalize(cross(m, vec3(0.0, 1.0, 0.01)));
		vec3 over = cross(side, m);
		vec2 f = vec2(dot(d, side), dot(d, over)) / sin(moon_wide);
		float ball = sqrt(max(0.0, 1.0 - dot(f, f)));
		vec3 n = vec3(f, ball);
		float seas = smoothstep(0.42, 0.62, fbm(n * 1.7 + 4.2));
		float pits = fbm(n * 6.5 + 9.0);
		vec3 face = moon_colour * (0.8 + 0.25 * ball);
		face = mix(face, face * vec3(0.8, 0.79, 0.88), seas * 0.75);
		face *= 0.93 + 0.14 * pits;
		face += moon_colour * pow(1.0 - ball, 3.0) * 0.12;
		sky = mix(sky, face, in_moon);
	}
	ALBEDO = sky;
	ALPHA = come;
}
