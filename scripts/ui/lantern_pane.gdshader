shader_type canvas_item;
// The game's window (Lantern window, DECISIONS 2026-12-29): a sheet of night-blue glass in a frame of the map's own wood
// (rustic.gdshader has the same planks). LanternPane draws it a little bigger than the window; colours come from the UI theme.

uniform vec2 extent = vec2(400.0, 200.0);   // the frame's outside, in pixels
uniform float rail = 30.0;                  // how thick the wood is
uniform float margin = 12.0;                // room round the frame for its shadow
uniform float seed = 0.0;
uniform vec4 top_colour : source_color = vec4(0.19, 0.34, 0.63, 0.90);
uniform vec4 bottom_colour : source_color = vec4(0.043, 0.067, 0.22, 0.95);
uniform vec4 wood : source_color = vec4(0.62, 0.41, 0.23, 1.0);
uniform vec4 ink : source_color = vec4(0.20, 0.12, 0.07, 1.0);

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

// One length of timber: `p` along and across it, `size` long and thick.
vec3 timber(vec2 p, vec2 size, float s) {
	vec2 g = vec2(p.x * 0.011 + s * 3.1, p.y * 0.16 + s);
	vec2 knot = vec2(size.x * (0.15 + 0.7 * hash(vec2(s, 1.0))), size.y * (0.35 + 0.3 * hash(vec2(s, 2.0))));
	float near = length((p - knot) * vec2(0.45, 1.0));
	g.y += 2.6 * exp(-near * near / 90.0);
	float grain = noise(g) * 0.55 + noise(g * vec2(3.0, 2.7)) * 0.45;
	vec3 base = wood.rgb * (0.90 + 0.18 * hash(vec2(s, 5.0)));
	vec3 col = base * 1.10;
	col = mix(col, base * 0.93, smoothstep(0.44, 0.48, grain));
	col = mix(col, base * 0.76, smoothstep(0.62, 0.66, grain));
	col = mix(col, base * 1.28, (1.0 - smoothstep(4.0, 6.5, p.y)) * 0.6);
	return col;
}

// How far outside a length of timber a point is.
float piece(vec2 p, vec2 from, vec2 size, float ragged) {
	vec2 q = abs(p - from - size * 0.5) - size * 0.5 + 5.0;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 5.0 + ragged;
}

vec4 lay(vec4 under, vec3 col, float d) {
	col = mix(col, col * 0.72, smoothstep(-8.0, -2.0, d));
	col = mix(col, ink.rgb, smoothstep(-3.0, -1.9, d));
	float a = 1.0 - smoothstep(-0.6, 0.6, d);
	float out_a = a + under.a * (1.0 - a);
	return vec4(mix(under.rgb * under.a, col, a) / max(out_a, 0.001), out_a);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local - margin;
	float ragged = 1.0 + 2.4 * (noise(p * 0.035 + seed) - 0.5) + 1.4 * (noise(p * 0.16 + seed) - 0.5);
	vec2 post = vec2(rail, extent.y - 12.0);
	vec2 plank = vec2(extent.x, rail);
	vec4 col = vec4(0.0);
	vec2 far = extent - rail;

	// its shadow on whatever is behind
	float s = piece(p - vec2(2.0, 6.0), vec2(0.0), extent, 0.0);
	col = vec4(0.02, 0.03, 0.10, 0.42 * (1.0 - smoothstep(-6.0, margin - 6.0, s)));

	// the glass: blue, darker towards the bottom right, with two bands of light and the frame's shadow on it
	vec2 inner = p - rail * 0.7;
	vec2 pane = extent - rail * 1.4;
	if (inner.x > 0.0 && inner.y > 0.0 && inner.x < pane.x && inner.y < pane.y) {
		vec2 t = inner / pane;
		col = mix(top_colour, bottom_colour, clamp(t.y * 0.8 + t.x * 0.2, 0.0, 1.0));
		float slant = inner.x + inner.y * 0.55;
		float long_ = pane.x * 0.62 + pane.y * 0.3;
		float shine = 0.15 * (1.0 - smoothstep(long_ * 0.30, long_ * 0.30 + 1.5, slant)) + 0.10 * smoothstep(long_ * 0.36, long_ * 0.36 + 1.5, slant) * (1.0 - smoothstep(long_ * 0.43, long_ * 0.43 + 1.5, slant));
		col.rgb = mix(col.rgb, vec3(0.60, 0.82, 1.0), shine * (1.0 - 0.75 * t.y));
		vec2 edge = p - rail;
		vec2 back = extent - rail - p;
		float dark = max(max(1.0 - edge.y / 16.0, 1.0 - edge.x / 11.0), max(1.0 - back.x / 6.0, 1.0 - back.y / 6.0) * 0.6);
		col.rgb = mix(col.rgb, vec3(0.015, 0.03, 0.11), 0.6 * clamp(dark, 0.0, 1.0));
	}

	if (p.x < rail + 8.0) {
		col = lay(col, timber(vec2(p.y, p.x - 4.0), post.yx, seed + 1.0), piece(p, vec2(4.0, 6.0), post, ragged));
	} else if (p.x > far.x - 8.0) {
		col = lay(col, timber(vec2(p.y, p.x - far.x + 4.0), post.yx, seed + 2.0), piece(p, vec2(far.x - 4.0, 6.0), post, ragged));
	}
	if (p.y < rail + 4.0) {
		col = lay(col, timber(p, plank, seed + 3.0), piece(p, vec2(0.0), plank, ragged));
	} else if (p.y > far.y - 4.0) {
		col = lay(col, timber(p - vec2(0.0, far.y), plank, seed + 4.0), piece(p, vec2(0.0, far.y), plank, ragged));
	}
	COLOR = col * vec4(1.0, 1.0, 1.0, COLOR.a);
}
