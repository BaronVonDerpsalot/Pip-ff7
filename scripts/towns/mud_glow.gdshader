shader_type spatial;
// What the sea leaves behind after dark (MudGlow): a thin sheet lying on the basin's mud, with slow veins of blue light in it and still pools that hold
// the stars. Only there at low tide and at night: `dry` and `night` are 0 to 1. Round Pip, and where he has just been, it is brighter.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float dry = 0.0;
uniform float night = 0.0;
uniform vec3 pip = vec3(0.0);
uniform vec4 steps[24];          // xyz where, w how long ago (0 fresh, 1 gone)
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float edge = COLOR.r;                                         // 0 at the rim of the mud
	float bend = noise(p * 0.35) * 2.0;
	float vein = 1.0 - abs(noise(p * 0.55 + bend + TIME * 0.03) * 2.0 - 1.0);
	vein = pow(vein, 7.0);
	float fine = pow(1.0 - abs(noise(p * 1.9 - bend) * 2.0 - 1.0), 9.0) * 0.55;
	float breathe = 0.65 + 0.35 * sin(TIME * 0.7 + noise(p * 0.12) * 12.0);
	float pool = smoothstep(0.64, 0.70, noise(p * 0.21 + 7.0));
	vec3 c = mix(vec3(0.05, 0.42, 0.95), vec3(0.10, 0.95, 0.80), noise(p * 0.15)) * (vein + fine) * breathe * (1.0 - pool);
	// the pools: deep blue, with the stars in them where the eye would see them mirrored
	vec3 eye = normalize(at - CAMERA_POSITION_WORLD);
	vec2 sky = (p + eye.xz / max(-eye.y, 0.12) * 6.0) * 1.7;
	vec2 cell = floor(sky);
	vec2 in_cell = fract(sky) - 0.5 - (vec2(hash(cell), hash(cell + 3.0)) - 0.5) * 0.7;
	float star = smoothstep(0.10, 0.0, length(in_cell)) * step(0.55, hash(cell + 9.0)) * (0.6 + 0.4 * sin(TIME * 2.0 + hash(cell) * 40.0));
	float rim = smoothstep(0.60, 0.655, noise(p * 0.21 + 7.0)) * (1.0 - pool);
	c += pool * (vec3(0.05, 0.09, 0.26) + vec3(0.9, 0.95, 1.0) * star) + rim * vec3(0.12, 0.5, 0.75) * 0.7;
	float foot = 0.0;
	for (int i = 0; i < 24; i++) {
		float d = length(p - steps[i].xz);
		float old = steps[i].w;
		foot += (smoothstep(0.24, 0.08, d) * 1.3 + smoothstep(0.9 + old, 0.0, d) * 0.28) * (1.0 - old) * step(0.001, abs(steps[i].x));
	}
	c += vec3(0.15, 0.85, 1.0) * foot;
	c *= 1.0 + 0.8 * smoothstep(7.0, 0.0, length(p - pip.xz));
	ALBEDO = c * edge * dry * night * 0.85;
}
