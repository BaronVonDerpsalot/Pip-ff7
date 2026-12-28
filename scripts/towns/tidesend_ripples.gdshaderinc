// The web of light that water throws on what lies under it or beside it (THE-358), worked out, with no picture: two slow nets of cells, and the light runs
// where both have an edge. p is metres; 0 to 1.
vec2 _speck(vec2 cell) {
	return fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
}

float _net(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near = 2.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 d = o + 0.5 + 0.42 * sin(t + 6.2831 * _speck(cell + o)) - f;
			near = min(near, dot(d, d));
		}
	}
	return sqrt(near);
}

float ripple_light(vec2 p, float t) {
	p += 0.18 * sin(p.yx * 2.1 + t * 0.7);
	float web = min(_net(p * 0.95, t * 0.9), _net(p * 1.3 + 7.3, -t * 1.1) + 0.06);
	return smoothstep(0.40, 0.78, web);
}
