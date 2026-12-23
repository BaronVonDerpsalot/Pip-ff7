shader_type canvas_item;
// The minimap's paper (THE-285): a scrap torn out of a bigger map. One shader draws the three parts, by `part`:
// 0 the sheet under the map (its shadow, the pale torn fibres, the aged paper), 1 the map's own ink, cut to the tear,
// 2 the wear on top (stained rim, folds). The tear is one ragged outline shared by all three, so they always agree.

uniform int part = 0;
uniform vec2 centre;
uniform vec2 shift = vec2(0.0);   // how far the item drawing this has been moved from the minimap's corner
uniform float radius;          // the outermost reach of the torn fibres
uniform vec4 paper : source_color = vec4(0.91, 0.85, 0.71, 1.0);
uniform vec4 fibre : source_color = vec4(0.985, 0.965, 0.90, 1.0);
uniform vec4 stain : source_color = vec4(0.50, 0.33, 0.16, 1.0);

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

// How far in from `radius` the sheet ends in direction d: slow bites, then small rips. Sampled round a circle, so it has no seam.
float tear(vec2 d, float seed) {
	float big = noise(d * 2.3 + seed);
	float mid = noise(d * 7.0 + seed * 1.7);
	float fine = noise(d * 26.0 + seed * 2.3);
	return radius * (0.075 * big + 0.045 * mid + 0.018 * fine);
}

void vertex() {
	local = VERTEX + shift;
}

void fragment() {
	vec2 v = local - centre;
	float r = length(v);
	vec2 d = r > 0.001 ? v / r : vec2(1.0, 0.0);
	float outer = radius - tear(d, 3.0);
	// the printed face tears back further than the fibres under it, by a width that wanders
	float inner = outer - radius * (0.016 + 0.05 * noise(d * 5.0 + 9.0) + 0.012 * noise(d * 30.0));
	if (part == 1) {
		COLOR.a *= 1.0 - smoothstep(inner - 1.0, inner + 0.4, r);
	} else if (part == 0) {
		float grain = noise(local * 0.045) * 0.6 + noise(local * 0.4) * 0.4;
		vec3 face = mix(paper.rgb, stain.rgb, 0.20 * smoothstep(0.42, 0.95, grain));
		vec3 col = mix(face, fibre.rgb * (0.94 + 0.06 * noise(local * 0.7)), smoothstep(inner - 0.8, inner + 0.8, r));
		float a = 1.0 - smoothstep(outer - 0.8, outer + 0.6, r);
		vec2 sv = v - vec2(2.5, 4.0);
		float sr = length(sv);
		float shadow = 0.42 * (1.0 - smoothstep(-3.0, 5.0, sr - (radius - tear(sv / max(sr, 0.001), 3.0))));
		COLOR = vec4(mix(vec3(0.10, 0.06, 0.03), col, a), max(a, shadow));
	} else {
		float in_face = 1.0 - smoothstep(inner - 1.0, inner + 0.4, r);
		float rim = smoothstep(inner - radius * 0.24, inner, r + radius * 0.05 * (noise(local * 0.06) - 0.5));
		float line = smoothstep(1.6, 0.4, abs(r - inner + 1.2));
		// two old folds, a dark crease beside a light one
		float fx = v.x + 0.05 * v.y - radius * 0.31 + 1.5 * (noise(vec2(v.y * 0.06, 2.0)) - 0.5);
		float fy = v.y - 0.04 * v.x + radius * 0.27 + 1.5 * (noise(vec2(v.x * 0.06, 7.0)) - 0.5);
		float crease = max(smoothstep(1.4, 0.0, abs(fx)), smoothstep(1.4, 0.0, abs(fy)));
		float glint = max(smoothstep(1.3, 0.0, abs(fx - 1.8)), smoothstep(1.3, 0.0, abs(fy - 1.8)));
		float dark = clamp(0.5 * rim * rim + 0.45 * line + 0.22 * crease, 0.0, 0.8);
		vec3 col = mix(stain.rgb, fibre.rgb, step(dark, glint * 0.3));
		COLOR = vec4(col, max(dark, glint * 0.3) * in_face);
	}
}
