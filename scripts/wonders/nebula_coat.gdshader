shader_type spatial;
render_mode unshaded, cull_back;
// The paint on Pip's legs and feet: a second skin a little way out from his own, found from where his leg bones are, so no model is changed.
// `level` is how far up from the sole it reaches, in metres; it runs down in tongues as it drips away (nebula_feet.gd).
#include "res://scripts/wonders/nebula_paint.gdshaderinc"
uniform vec3 thigh[2];
uniform vec3 knee[2];
uniform vec3 ankle[2];
uniform vec3 toe[2];
uniform vec3 pip_at;
uniform vec3 pip_right = vec3(1.0, 0.0, 0.0);
uniform vec3 sun_way = vec3(-0.5, 0.55, 0.6);
uniform float level = 0.0;
uniform float leg = 0.2;             // ankle to hip, metres
uniform float stout = 0.085;         // metres from the bone that are still leg, not belly
uniform float thick = 0.03;          // in the model's units
uniform float drift = 0.0;
varying vec3 world;

void vertex() {
	float wet = step(0.001, level);
	VERTEX += normalize(NORMAL) * thick * wet;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wet < 0.5) { VERTEX = vec3(0.0); }     // dry: nothing to draw at all
}

vec2 on_bone(vec3 p, vec3 a, vec3 b) {     // how far off it, and how far along
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
	return vec2(length(p - a - ab * t), t);
}

void fragment() {
	float best = 1e3;
	float up = 1e3;
	float round_it = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 f = on_bone(world, ankle[i], toe[i]);
		vec2 s = on_bone(world, ankle[i], knee[i]);
		vec2 t = on_bone(world, knee[i], thigh[i]);
		if (f.x < best) { best = f.x; up = 0.02; }
		if (s.x < best) { best = s.x; up = 0.02 + s.y * leg * 0.42; }
		if (t.x < best) { best = t.x; up = 0.02 + (0.42 + t.y * 0.58) * leg; }
		if (min(f.x, min(s.x, t.x)) <= best) {
			vec3 d = world - ankle[i];
			round_it = atan(dot(d, pip_right), dot(d, cross(pip_right, vec3(0.0, 1.0, 0.0)))) + float(i) * 9.0;
		}
	}
	// tongues: some run down further than others, and the top edge is never level
	float tongue = noise2(vec2(round_it * 1.9, 2.0)) * 0.75 + noise2(vec2(round_it * 4.0, 7.0)) * 0.25;
	float top = level * (0.74 + 0.42 * tongue);
	float under_top = top - up;
	if (under_top < 0.0 || up > leg * 1.02 || best > stout) { discard; }

	vec3 n = normalize(NORMAL);
	// it ripples as it runs
	vec3 bump = vec3(noise2(vec2(round_it * 4.0, up * 42.0 + drift)) - 0.5, noise2(vec2(round_it * 5.0 + 9.0, up * 34.0 + drift * 0.8)) - 0.5, 0.0);
	n = normalize(n + bump * 0.75);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 see = normalize(world - CAMERA_POSITION_WORLD);
	float face = clamp(dot(wn, -see), 0.0, 1.0);
	float edge = pow(1.0 - face, 1.9);
	float lip = exp(-under_top * 130.0);      // the thick rolled edge at the top
	float side = dot(world - pip_at, pip_right);
	float hue = side * 2.9 + 0.40 + (up / leg - 0.35) * 0.42 + bump.x * 0.30 + 0.05 * sin(drift * 0.6);
	vec3 colour = rainbow(clamp(hue, 0.0, 0.86));
	vec3 mirror = reflect(see, wn);
	float box = smoothstep(0.55, 0.72, mirror.y) * smoothstep(0.98, 0.86, mirror.y);      // a window's worth of sky in it
	float spark = smoothstep(0.90, 0.99, dot(mirror, normalize(vec3(sun_way.x, 0.45, sun_way.z))));
	// two long windows reflected down the leg, broken up by the ripples: this is what makes it wet
	float pane = smoothstep(0.13, 0.04, abs(n.x + 0.46 + bump.y * 0.35)) * smoothstep(-0.5, 0.1, n.y) + 0.5 * smoothstep(0.07, 0.02, abs(n.x - 0.62 + bump.x * 0.35));
	vec3 glow = colour * (0.13 + 0.30 * smoothstep(0.1, -0.5, n.y) + 1.45 * edge + 0.9 * lip) + (colour * 0.45 + 0.55) * (box * 0.45 + spark * 1.4 + pane * 0.75);
	vec3 day = colour * (0.42 + 0.35 * max(dot(wn, normalize(sun_way)), 0.0)) + 0.10 * edge + vec3(1.0, 0.98, 0.94) * (box * 0.40 + spark * 1.8 + pane * 0.85) + colour * lip * 0.4;
	ALBEDO = shown(mix(day, glow, night), OUTPUT_IS_SRGB);
}
