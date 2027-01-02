shader_type spatial;
// A frog's mouthful of water on its way over a road (FrogSalute). The tube is thrown here: z along it is how far the water has come.
// INSTANCE_CUSTOM: where its first and its last water have got to, and its own number.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float over = 15.5;
uniform float up = 9.4;              // how hard: the top of the arch is about 4 m over his mouth
uniform float fall = 15.5;
uniform float night = 0.0;
varying float t;
varying vec2 ends;
varying float own;
varying float rim;

vec3 path(float s, float n) {
	return vec3(sin(s * 3.0 + TIME * 1.7 + n * 20.0) * 0.10 * s, up * s - fall * s * s, over * s);
}

void vertex() {
	t = VERTEX.z;
	ends = INSTANCE_CUSTOM.xy;
	own = INSTANCE_CUSTOM.z;
	float s = mix(ends.y, max(ends.x, ends.y + 0.0001), t);
	t = s;
	vec3 mid = path(s, own);
	vec3 along = normalize(path(s + 0.01, own) - mid);
	vec3 side = vec3(1.0, 0.0, 0.0);
	vec3 top = normalize(cross(along, side));
	float thick = mix(0.055, 0.20, s) * (1.0 + 0.30 * sin(s * 34.0 - TIME * 15.0 + own * 30.0) * s);
	vec3 out_ = side * VERTEX.x + top * VERTEX.y;
	VERTEX = mid + out_ * thick;
	NORMAL = out_;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float run = t * 13.0 - TIME * 10.0 + own * 50.0;
	float strand = noise(vec2(UV.x * 7.0, run * 0.55)) * 0.6 + noise(vec2(UV.x * 15.0 + 3.0, run * 1.4)) * 0.4;
	// it comes to pieces as it falls
	float holes = 0.24 + smoothstep(0.30, 1.0, t) * 0.40;
	if (strand < holes) {
		discard;
	}
	vec3 water = mix(vec3(0.55, 0.84, 0.93), vec3(1.0), smoothstep(0.50, 0.72, strand + (1.0 - facing) * 0.35));
	// a rainbow where the sun is behind it, near the top of the arch
	float band = clamp((1.0 - facing) * 1.1, 0.0, 1.0);
	vec3 bow = 0.5 + 0.5 * cos(6.28318 * (band + t * 1.2 + vec3(0.0, 0.33, 0.67)));
	water = mix(water, bow, 0.30 * smoothstep(0.05, 0.3, t) * (1.0 - smoothstep(0.6, 0.95, t)) * (1.0 - night));
	vec3 lit = mix(vec3(0.34, 0.50, 0.78), vec3(0.86, 0.94, 1.0), smoothstep(0.42, 0.70, strand));   // moonlight, and gold from the lamps near the frog
	lit = mix(vec3(1.0, 0.74, 0.34), lit, smoothstep(0.0, 0.42, t));
	ALBEDO = mix(water, lit, night);
	ALPHA = mix(0.45, 0.95, smoothstep(0.30, 0.70, strand)) * (1.0 - 0.35 * t) * mix(1.0, 0.8, night);
}
