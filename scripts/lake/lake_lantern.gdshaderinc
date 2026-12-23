// How a lantern on the lake rides the water (THE-319): shared by the lantern and its glow so they stay together.
// `own` is INSTANCE_CUSTOM: x a seed, y how freely it floats, z how brightly it burns, w 1 for one of the village's.

vec3 riding(vec4 own, float t) {
	vec2 round_ = vec2(sin(t * 0.13 + own.x * 5.0), cos(t * 0.11 + own.x * 3.0)) * 0.55;
	return vec3(round_.x, sin(t * 1.1 + own.x * 7.0) * 0.03, round_.y) * own.y;
}

// Fades in and out a little, each in its own time.
float flicker(vec4 own, float t) {
	return own.z * (0.9 + 0.07 * sin(t * 2.3 + own.x * 9.0) + 0.05 * sin(t * 5.9 + own.x * 4.0));
}

// Pip's are gold. The village's run from cream to rose.
vec3 paper(vec4 own) {
	vec3 theirs = mix(vec3(1.0, 0.72, 0.42), vec3(1.0, 0.46, 0.4), fract(own.x * 1.7));
	return mix(vec3(1.0, 0.66, 0.24), theirs, own.w);
}
