shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The cut through the cliff that DigGame draws: earth, and tunnels where `dug` is over a half. One unit is one cell.

uniform sampler2D dug : filter_linear, repeat_disable;
uniform vec4 frame;          // left, top, width and height of `dug`, in cells (y down)
uniform vec2 lamp;           // where Pip is
uniform vec3 ring;           // the tap: where, and how old (seconds)
uniform float ring_loud = 0.0;
uniform vec2 nudge;          // which way it is from Pip, when it's too far off to see
uniform float nudge_loud = 0.0;
// Colours are mixed as painted (sRGB) and turned at the very end, so that both renderers show the same picture.
uniform vec3 earth = vec3(0.46, 0.35, 0.25);
uniform vec3 back = vec3(0.30, 0.22, 0.21);
uniform vec3 ink = vec3(0.13, 0.08, 0.08);
uniform vec3 light = vec3(1.0, 0.86, 0.56);

varying vec2 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float hole(vec2 p) { return texture(dug, (p - frame.xy) / frame.zw).r + (noise(p * 5.0) - 0.5) * 0.09; }

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy * vec2(1.0, -1.0); }

void fragment() {
	float h = hole(at);
	// earth in bands that wander, with stones and roots of paler stuff in it
	float band = at.y * 0.55 + noise(at * vec2(0.35, 0.9)) * 1.3;
	vec3 c = earth * (0.86 + 0.24 * step(0.5, fract(band)) - 0.10 * smoothstep(0.0, 8.0, at.y));
	c *= 0.93 + 0.14 * step(0.5, noise(at * 2.3 + 7.0));
	vec2 cell = floor(at * 2.6);
	vec2 mid = vec2(hash(cell), hash(cell + 9.0)) * 0.5 + 0.25;
	float stone = length((fract(at * 2.6) - mid) * vec2(0.8, 1.2));
	float big = hash(cell + 3.0);
	if (big > 0.72) {
		float r = 0.10 + 0.14 * (big - 0.72) / 0.28;
		c = mix(c, ink, smoothstep(r + 0.05, r + 0.03, stone) * 0.55);
		c = mix(c, earth * 1.42, smoothstep(r + 0.01, r - 0.01, stone));
	}
	c = mix(c, c * 1.32, smoothstep(0.30, 0.42, h));      // the lit lip of a tunnel
	vec3 b = back * (0.9 + 0.25 * step(0.55, noise(at * 1.7)));
	b *= mix(0.45, 1.0, smoothstep(0.42, 0.60, hole(at - vec2(0.0, 0.24))));   // the roof's shadow
	c = mix(c, b, smoothstep(0.49, 0.51, h));
	c = mix(c, ink, 1.0 - smoothstep(0.025, 0.05, abs(h - 0.5)));
	float far = length(at - lamp);
	c *= mix(vec3(0.50, 0.50, 0.62), vec3(1.0) + light * 0.32, smoothstep(6.0, 0.6, far));
	// the tap, as rings going out through the rock
	for (int i = 0; i < 2; i++) {
		float age = ring.z - float(i) * 0.24;
		if (age > 0.0 && age < 1.0) {
			float d = abs(length(at - ring.xy) - 0.25 - age * 1.9);
			c = mix(c, light, smoothstep(0.11, 0.04, d) * (1.0 - age) * ring_loud);
		}
		if (age > 0.0 && age < 0.8) {
			vec2 to = at - lamp;
			float side = smoothstep(0.80, 0.86, dot(normalize(to + 0.0001), nudge));
			float d = abs(length(to) - 0.95 - age * 0.7);
			c = mix(c, light, smoothstep(0.09, 0.04, d) * side * (1.0 - age / 0.8) * nudge_loud);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
