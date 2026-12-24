// Where each paper lantern of the night piano's film is: adrift through the air, or in rings that turn about the piano.
uniform float now = 0.0;
uniform float share = 0.0;       // how many of them are out
uniform float climbed = 0.0;     // metres the piano has gone up: they pass it by
uniform float rings = 0.0;       // 0 adrift, 1 in their rings
uniform float spin = 0.0;
uniform float breathe = 0.0;
uniform float clear = 7.0;       // nobody nearer than this while adrift
uniform float ground = -1000.0;

const float TALL = 56.0;

vec4 lantern(vec4 s, float idx) {   // place, and size 0 to 1
	float a = s.x * TAU + now * 0.018 * (0.4 + s.w);
	float r = clear + 58.0 * pow(s.y, 0.75);
	float y = mod(s.z * TALL + now * (0.35 + 0.5 * s.w) - climbed, TALL) - TALL * 0.45;
	float size = smoothstep(-TALL * 0.45, -TALL * 0.38, y) * (1.0 - smoothstep(TALL * 0.46, TALL * 0.55, y));
	vec3 free = vec3(sin(a) * r + 0.6 * sin(now * 0.5 + s.w * 30.0), y, cos(a) * r + 0.6 * cos(now * 0.43 + s.x * 30.0));
	float k = 0.0;
	float first = 0.0;
	for (int i = 0; i < 7; i++) {
		if (idx < first + 10.0 * (k + 1.0)) {
			break;
		}
		first += 10.0 * (k + 1.0);
		k += 1.0;
	}
	if (k < 7.0) {
		float turn = (idx - first) / (10.0 * (k + 1.0)) * TAU + spin * (mod(k, 2.0) < 0.5 ? 1.0 : -0.8);
		float wide = 3.4 + k * 2.1 + breathe * (0.35 + 0.12 * k) + 0.9 * sin(turn * 5.0 + k * 0.6);
		free = mix(free, vec3(sin(turn) * wide, -0.9 + 0.1 * k * k + 0.35 * sin(turn * 3.0 + now), cos(turn) * wide), rings);
		size = mix(size, 1.0, rings);
	}
	size *= smoothstep(0.0, 0.03, share - s.w) * smoothstep(ground, ground + 1.5, free.y);
	return vec4(free, size);
}
