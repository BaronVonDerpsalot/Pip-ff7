shader_type spatial;
// The sea of cloud the piano sails on (NightFilm): a sheet that heaves, lit by the moon, and melts into the sky far off.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;

uniform float come = 1.0;
uniform vec2 gone_by = vec2(0.0);   // how far it has slid under us, metres
uniform float now = 0.0;
uniform vec3 crest : source_color = vec3(0.95, 0.85, 0.95);
uniform vec3 trough : source_color = vec3(0.12, 0.13, 0.36);
uniform vec3 far_colour : source_color = vec3(0.5, 0.35, 0.5);
uniform vec3 moon_at = vec3(-0.4, 0.33, -0.9);
uniform vec3 moon_colour : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 lamp : source_color = vec3(1.0, 0.7, 0.35);   // the candle's and the lanterns' own light on it
uniform float lamp_bright = 0.5;
uniform float heave = 2.6;

varying vec3 at;
varying float rise;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float billow(vec2 p) {
	float h = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		float n = noise(p);
		h += a * (1.0 - abs(n * 2.0 - 1.0) * 0.75);   // round heads with creases between
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.05 + 3.7;
		a *= 0.46;
	}
	return h;
}

float height(vec2 p) {
	return billow(p * 0.085 + vec2(now * 0.012, 0.0)) * heave;
}

void vertex() {
	vec2 p = VERTEX.xz;
	rise = height(p + gone_by);
	float near = smoothstep(1.5, 9.0, length(p));
	VERTEX.y += rise - heave * mix(1.0, 0.55, near);   // it lies low round the piano
	at = VERTEX;
}

void fragment() {
	vec2 p = at.xz + gone_by;
	float e = 0.35;
	float h = height(p);
	vec3 n = normalize(vec3(h - height(p + vec2(e, 0.0)), e * 0.8, h - height(p + vec2(0.0, e))));
	vec3 m = normalize(moon_at);
	float lit = clamp(dot(n, normalize(m + vec3(0.0, 0.5, 0.0))) * 0.5 + 0.5, 0.0, 1.0);
	float head = smoothstep(0.5, 0.92, h / heave);
	vec3 c = mix(trough, crest, clamp(head * 0.85 * lit + lit * lit * lit * 0.35, 0.0, 1.0));
	float against = pow(max(0.0, dot(normalize(vec3(at.x, 0.0, at.z)), normalize(vec3(m.x, 0.0, m.z)))), 6.0);
	c += moon_colour * against * head * lit * 0.35 * smoothstep(4.0, 40.0, length(at.xz));
	c += lamp * lamp_bright * exp(-length(at.xz) * 0.22) * (0.35 + 0.65 * lit);
	float far = length(at.xz);
	c = mix(c, far_colour, smoothstep(45.0, 165.0, far) * 0.92);
	ALBEDO = c;
	ALPHA = come * (1.0 - smoothstep(120.0, 185.0, far));
}
