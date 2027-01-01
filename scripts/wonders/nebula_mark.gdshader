shader_type spatial;
render_mode unshaded, depth_draw_never, blend_premul_alpha, shadows_disabled;
// What he leaves on the ground: footprints and splats of nebula paint. INSTANCE_CUSTOM is when it landed, how far along the rainbow, what it is
// (0 a print, 1 a splat, 2 the light his feet throw) and how wet. Its age is worked out here, so nothing is sent to the card once it lies there.
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
uniform float now = 0.0;
uniform float lasts = 45.0;
uniform vec3 sun_way = vec3(-0.5, 0.55, 0.6);
varying flat vec4 mark;
varying flat float seed;
varying vec3 world;

void vertex() {
	mark = INSTANCE_CUSTOM;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = fract(mark.x * 7.31 + mark.y * 13.7) * 50.0;
	if (mark.w <= 0.0 || now - mark.x > lasts) { VERTEX = vec3(0.0); }
}

float oval(vec2 p, vec2 at, vec2 r, float turn) {
	p -= at;
	p = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float join(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// The marsh's print (marsh_footprint.gdshader) at half the size of its square, with paint run together between the toes.
float print_shape(vec2 p) {
	p *= 1.75;
	float pad = join(oval(p, vec2(0.0, 0.10), vec2(0.17), 0.0), oval(p, vec2(0.01, 0.24), vec2(0.115, 0.12), 0.0), 0.08);
	float toes = min(oval(p, vec2(-0.165, -0.14), vec2(0.056, 0.076), -0.35), min(oval(p, vec2(0.0, -0.20), vec2(0.062, 0.084), 0.0), oval(p, vec2(0.165, -0.14), vec2(0.056, 0.076), 0.35)));
	return join(pad, toes, 0.05) / 1.75;
}

float splat_shape(vec2 p) {
	float d = length(p) - 0.13 - 0.05 * (noise2(vec2(atan(p.y, p.x) * 1.6 + 8.0, seed)) - 0.5);
	for (int i = 0; i < 3; i++) {       // and the little ones it threw out
		float a = seed * 3.0 + float(i) * 2.3;
		d = min(d, length(p - vec2(cos(a), sin(a)) * (0.21 + 0.07 * fract(seed * float(i + 2)))) - 0.018 - 0.02 * fract(seed * 1.7 * float(i + 1)));
	}
	return d;
}

void fragment() {
	vec2 p = UV - 0.5;
	float age = (now - mark.x) / lasts;
	float fade = 1.0 - smoothstep(0.35, 1.0, age);
	if (mark.z > 1.5) {       // light on the ground round his feet, red on his left to violet on his right
		float soft = smoothstep(0.5, 0.0, length(p) + (noise2(p * 7.0 + now * 0.3) - 0.5) * 0.12);
		ALBEDO = shown(rainbow(clamp(p.x * 1.5 + 0.42 + (noise2(p * 5.0 - now * 0.2) - 0.5) * 0.3, 0.0, 0.86)) * soft * soft * 0.50 * mark.w * night, OUTPUT_IS_SRGB);
		ALPHA = 0.0;
	} else {
		float wob = (noise2(p * 13.0 + seed) - 0.5) * 0.030;
		float d = (mark.z > 0.5 ? splat_shape(p) : print_shape(p)) + wob;
		d += 0.05 * smoothstep(0.5, 1.0, age);       // it dries up from the edges
		float px = fwidth(d);
		float body = smoothstep(px, -px, d);
		vec3 colour = rainbow(mark.y + p.x * 0.20 - p.y * 0.14);
		// domed like a drop: the slope is steep at the edge and flat on top
		float dome = smoothstep(0.0, -0.045, d);
		vec2 way = vec2(dFdx(d), dFdy(d)) / max(px, 1e-5);
		float rim = exp(-abs(d + 0.008) * 75.0);
		float halo = exp(-max(d, 0.0) * 19.0) * smoothstep(0.5, 0.33, length(p));
		float wink = 0.75 + 0.25 * sin(now * 1.3 + seed * 3.0);
		float hot = pow(max(dot(normalize(way + 1e-4), normalize(vec2(-0.5, -0.8))), 0.0), 8.0) * (1.0 - dome) * body;
		vec3 glow = colour * (body * (0.16 + 0.10 * dome) + rim * 1.25 + halo * 0.24) + (colour * 0.3 + 0.7) * hot * 1.3 * wink;
		float wet = clamp(mark.w, 0.0, 1.0);
		vec3 day = colour * (0.36 + 0.34 * dome) * body + vec3(1.0, 0.98, 0.94) * hot * 1.2;
		float shade = exp(-max(d, 0.0) * 42.0) * 0.30 * (1.0 - body);
		ALBEDO = shown(mix(day, glow, night) * fade * wet, OUTPUT_IS_SRGB);
		ALPHA = mix(body * 0.94 + shade, body * 0.85, night) * fade * wet;
	}
}
