shader_type canvas_item;
// Wood, rope and torn paper for the map (LPR-20, scripts/ui/rustic.gd), drawn in the shader so they are sharp at any size
// and cost no pictures. `shape`: 0 a board of planks, 1 a round barrel lid with a rope round it, 2 a signpost arm pointing
// left, 3 a hanging name board, 4 a torn sheet of paper.

uniform int shape = 0;
uniform vec2 extent = vec2(100.0);     // the control's size in pixels
uniform float planks = 6.0;            // boards in it, one above another
uniform float seed = 0.0;
uniform float worn = 0.0;              // 0 warm wood, 1 grey with weather
uniform float lit = 0.0;               // the picked one: warmer and brighter
uniform vec4 wood : source_color = vec4(0.62, 0.41, 0.23, 1.0);
uniform vec4 ink : source_color = vec4(0.20, 0.12, 0.07, 1.0);
uniform vec4 paper : source_color = vec4(0.91, 0.85, 0.71, 1.0);
uniform vec4 stain : source_color = vec4(0.50, 0.33, 0.16, 1.0);
uniform vec4 rope : source_color = vec4(0.80, 0.65, 0.40, 1.0);

varying vec2 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Painted planks: long grain in three flat tones, a knot or two, a dark gap between boards with a light lip under it.
vec3 timber(vec2 p, float boards) {
	float tall = extent.y / boards;
	float row = floor(p.y / tall);
	float in_row = p.y - row * tall;
	float s = seed + row * 17.3;
	vec2 g = vec2(p.x * 0.011 + s * 3.1, in_row * 0.16 + s);
	vec2 knot = vec2(extent.x * hash(vec2(s, 1.0)), tall * (0.3 + 0.4 * hash(vec2(s, 2.0))));
	float near = length((vec2(p.x, in_row) - knot) * vec2(0.45, 1.0));
	g.y += 2.6 * exp(-near * near / 160.0);
	float grain = noise(g) * 0.55 + noise(g * vec2(3.0, 2.7)) * 0.45;
	vec3 base = mix(wood.rgb, vec3(0.50, 0.47, 0.42), worn * 0.75);
	base *= 0.90 + 0.18 * hash(vec2(s, 5.0));
	base = mix(base, vec3(0.93, 0.66, 0.34), lit * 0.55);
	vec3 col = base * 1.10;
	col = mix(col, base * 0.93, smoothstep(0.44, 0.48, grain));
	col = mix(col, base * 0.76, smoothstep(0.62, 0.66, grain));
	col = mix(col, base * 0.55, (1.0 - smoothstep(5.0, 6.5, near)) * step(0.35, hash(vec2(s, 8.0))));
	if (boards > 1.5) {
		float gap = min(in_row, tall - in_row);
		col = mix(col, base * 1.28, (1.0 - smoothstep(3.0, 4.5, in_row)) * 0.7);
		col = mix(ink.rgb, col, smoothstep(1.0, 2.4, gap));
	}
	return col;
}

float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// How far outside the shape a point is, in pixels.
float edge(vec2 p) {
	vec2 half_size = extent * 0.5 - 7.0;
	vec2 v = p - extent * 0.5;
	float ragged = 3.0 * (noise(p * 0.035 + seed) - 0.5) + 1.6 * (noise(p * 0.16 + seed) - 0.5);
	if (shape == 1) {
		return length(v) - half_size.x + 0.4 * ragged;
	}
	if (shape == 2) {
		float point = extent.y * 0.42;
		float tip = (abs(v.y) / half_size.y) * point - (v.x + half_size.x);
		return max(box(v, half_size, 4.0), tip) + ragged;
	}
	if (shape == 4) {
		float rip = 9.0 * noise(p * 0.02 + seed) + 6.0 * noise(p * 0.07 + seed) + 2.5 * noise(p * 0.3 + seed);
		return box(v, half_size, 6.0) + rip;
	}
	return box(v, half_size, shape == 0 ? 10.0 : 5.0) + ragged;
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	float d = edge(local);
	float a = 1.0 - smoothstep(-0.6, 0.6, d);
	float shade = 0.45 * (1.0 - smoothstep(-5.0, 5.0, edge(local - vec2(2.5, 4.5))));
	vec3 col;
	if (shape == 4) {
		float grain = noise(local * 0.03 + seed) * 0.6 + noise(local * 0.35) * 0.4;
		col = mix(paper.rgb, stain.rgb, 0.20 * smoothstep(0.42, 0.95, grain));
		float rim = smoothstep(-46.0, -4.0, d + 12.0 * (noise(local * 0.05) - 0.5));
		col = mix(col, stain.rgb, 0.42 * rim * rim);
		// two old folds, a dark crease beside a light one
		vec2 f = local - extent * vec2(0.52, 0.49) + 1.5 * (vec2(noise(vec2(local.y * 0.05, 2.0)), noise(vec2(local.x * 0.05, 7.0))) - 0.5);
		f += vec2(0.012, -0.012) * local.yx;
		float crease = max(1.0 - smoothstep(0.0, 1.5, abs(f.x)), 1.0 - smoothstep(0.0, 1.5, abs(f.y)));
		float glint = max(1.0 - smoothstep(0.0, 1.5, abs(f.x - 2.0)), 1.0 - smoothstep(0.0, 1.5, abs(f.y - 2.0)));
		col = mix(col, stain.rgb, 0.22 * crease);
		col = mix(col, vec3(1.0, 0.98, 0.92), 0.30 * glint);
		col = mix(col, vec3(0.99, 0.97, 0.91), smoothstep(-4.5, -3.0, d));   // the pale fibres of the tear
	} else {
		col = timber(local, planks);
		col = mix(col, col * 0.72, smoothstep(-9.0, -2.0, d));
		col = mix(col, ink.rgb, smoothstep(-3.2, -2.0, d));
		if (shape == 1) {   // a rope round the rim, twisted
			vec2 v = local - extent * 0.5;
			float across = (d + 9.0) / 6.5;
			float turn = atan(v.y, v.x) * 30.0 + across * 1.5;
			float strand = abs(fract(turn / TAU * 2.0) - 0.5) * 2.0;
			vec3 cord = rope.rgb * mix(0.62, 1.08, smoothstep(0.12, 0.5, strand)) * (1.0 - 0.28 * across * across);
			cord = mix(cord, ink.rgb, smoothstep(0.86, 1.0, abs(across)));
			col = mix(col, cord, 1.0 - smoothstep(0.98, 1.06, abs(across)));
		}
	}
	COLOR = vec4(mix(vec3(0.08, 0.05, 0.03), col, a), max(a, shade));
}
