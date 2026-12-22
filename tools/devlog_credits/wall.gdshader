shader_type spatial;
// Plaster over brick. Each dent is (height, depth across, how deep, how wide): the plaster cracks, then falls off round it.
uniform vec4 dent_a = vec4(1.55, 0.0, 0.0, 0.2);
uniform vec4 dent_b = vec4(1.3, 0.0, 0.0, 0.14);
uniform vec3 plaster : source_color = vec3(0.97, 0.93, 0.82);
uniform float blood = 0.0;
uniform float damage = 0.0;
// The shape the rest of him leaves in it, 0 or 1. No head on it, for obvious reasons.
uniform float hole = 0.0;
varying vec3 p;

float hash(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }

float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = smoothstep(0.0, 1.0, fract(v));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float cell_edge(vec2 v) {
	float a = 9.0;
	float b = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = floor(v) + vec2(float(x), float(y));
			float d = distance(v, c + vec2(hash(c), hash(c + 7.3)));
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return b - a;
}

float dip(vec4 d, vec3 at) {
	vec2 r = (vec2(at.y, at.z) - d.xy) / d.w;
	return d.z * exp(-dot(r, r));
}

float limb(vec2 at, vec2 a, vec2 b, float r) {
	vec2 along = b - a;
	float t = clamp(dot(at - a, along) / dot(along, along), 0.0, 1.0);
	return distance(at, a + along * t) - r;
}

float man(vec2 at) {
	at.x = abs(at.x);
	float d = limb(at, vec2(0.0, 1.0), vec2(0.0, 1.42), 0.24);
	d = min(d, limb(at, vec2(0.2, 1.42), vec2(0.66, 1.72), 0.08));
	d = min(d, limb(at, vec2(0.1, 0.95), vec2(0.36, 0.25), 0.11));
	return min(d, limb(at, vec2(0.0, 1.5), vec2(0.0, 1.7), 0.08));
}

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x -= dip(dent_a, p) + dip(dent_b, p);
}

void fragment() {
	vec2 at = p.zy;
	float r = distance(at, dent_a.yx);
	float ragged = r + (noise(at * 9.0) - 0.5) * 0.28;
	float gone = 1.0 - smoothstep(0.0, 0.015, ragged - (damage * 0.62 - 0.12));
	float rim = 1.0 - smoothstep(0.0, 0.03, ragged - (damage * 0.62 - 0.09));
	float crack = (1.0 - smoothstep(0.0, 0.035, cell_edge(at * 5.5))) * (1.0 - smoothstep(0.0, 0.1, r - damage * 1.35));
	vec2 b = at * vec2(4.2, 11.0);
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 f = fract(b);
	float mortar = max(step(f.x, 0.05), step(f.y, 0.12));
	vec3 brick = mix(mix(vec3(0.72, 0.27, 0.2), vec3(0.86, 0.38, 0.26), hash(floor(b))), vec3(0.82, 0.76, 0.7), mortar);
	vec3 paint = mix(plaster, vec3(0.62, 0.84, 0.7), step(0.5, fract(at.x * 1.6)));
	vec2 fl = fract(vec2(at.x * 3.2, at.y * 3.2 + 0.5 * mod(floor(at.x * 3.2), 2.0))) - 0.5;
	float arm = abs(cos(atan(fl.y, fl.x) * 3.0));
	paint = mix(paint, vec3(1.0), step(length(fl), 0.2 * smoothstep(0.75, 1.0, arm)));
	paint = mix(paint, vec3(0.8, 0.13, 0.18), step(at.y, 0.95));
	paint = mix(paint, vec3(1.0), step(abs(at.y - 0.95), 0.025));
	paint = mix(paint, vec3(0.25, 0.16, 0.2), crack * 0.85);
	paint = mix(paint, vec3(1.0, 0.97, 0.9), rim);
	ALBEDO = mix(paint, brick, gone);
	ALBEDO *= 1.0 - 3.0 * (dip(dent_a, p) + dip(dent_b, p));
	vec2 run = vec2(at.x * 7.0, at.y * 1.3);
	float wet = blood * (0.75 - 0.42 * length((at - vec2(dent_b.y, 1.7)) * vec2(0.9, 1.0)));
	float red = max(step(noise(at * 13.0) * 0.6 + noise(at * 31.0) * 0.4, wet), step(noise(run + 4.0), wet - 0.1) * step(at.y, 1.7));
	ALBEDO = mix(ALBEDO, vec3(0.8, 0.02, 0.08), red);
	float edge = man(at) + (noise(at * 22.0) - 0.5) * 0.04;
	if (hole > 0.5) {
		ALBEDO = mix(vec3(0.17, 0.06, 0.09), ALBEDO, smoothstep(-0.03, 0.0, edge));
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
