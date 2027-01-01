// The nebula pools' paint, shared by the pool, Pip's legs, the drips and the trail, so that they are all the same stuff.
uniform float night : hint_range(0.0, 1.0) = 1.0;     // 1 it glows, 0 it glints

// Red, orange, yellow, green, blue, violet, and round again. Full strength, in linear light.
vec3 rainbow(float t) {
	t = fract(t) * 6.0;
	const vec3 C[7] = vec3[7](vec3(1.0, 0.03, 0.02), vec3(1.0, 0.20, 0.0), vec3(1.0, 0.66, 0.02), vec3(0.06, 0.85, 0.07),
			vec3(0.0, 0.30, 1.0), vec3(0.30, 0.04, 1.0), vec3(1.0, 0.03, 0.02));
	int i = int(t);
	return mix(C[i], C[i + 1], smoothstep(0.0, 1.0, fract(t)));
}

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Compatibility (phones, Simple graphics) takes our colours as they will be shown, Forward+ as light. `as_shown` is OUTPUT_IS_SRGB.
vec3 shown(vec3 c, bool as_shown) {
	return as_shown ? pow(max(c, 0.0), vec3(1.0 / 2.2)) : c;
}
