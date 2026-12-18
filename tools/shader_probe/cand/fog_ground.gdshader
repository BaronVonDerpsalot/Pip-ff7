// SOURCE: https://godotshaders.com/shader/ground-fog-shader-drifting-low-mist-no-fog-volumes/ (copied for the THE-180 shortlist probe; see docs/research/godotshaders-shortlist.md)
// Ground Fog Shader (Drifting Low Mist in a Box) for Godot 4
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
//
// A patch of low fog that hugs the ground and drifts slowly, drawn by marching through noise
// inside a box. No fog volumes, no particles. It reads the depth texture, so the fog stops in
// front of anything standing in the box and fogs the floor and objects inside it. Put it
// on a MeshInstance3D with a BoxMesh of size 1 x 1 x 1 as Material Override and scale the node to cover the area you
// want to fill: for example 20 x 1.5 x 20 with the bottom of the box a little below the floor.
// The fog is thickest at the bottom of the box, thins out toward the top, and fades at the
// sides, so the edges of the box do not show. You can walk the camera into it.
//
// density is how thick it is, height_falloff how quickly it thins with height, and drift is
// the wind. softness blurs the shapes. The color runs from color_low at the ground to
// color_high at the top. It does not read scene lights, so match the colors to your scene.
// Works in Forward+ and Compatibility (checked in 4.4 and 4.7). Compatibility comes out a little darker. It costs 24 noise samples per pixel
// of the box, so keep the box no bigger than you need.
shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D fg_depth : hint_depth_texture, filter_nearest, repeat_disable;

group_uniforms fog;
// Overall thickness. Higher makes the fog opaque sooner.
uniform float density : hint_range(0.0, 8.0) = 2.2;
// How quickly the fog thins out going up. 0 = same thickness all the way.
uniform float height_falloff : hint_range(0.0, 6.0) = 2.5;
// Size of the cloud shapes. Higher gives smaller puffs.
uniform float noise_scale : hint_range(0.2, 8.0) = 1.4;
// How much the noise breaks the fog into patches. 0 = an even layer.
uniform float patchiness : hint_range(0.0, 1.0) = 0.75;
// Direction and speed of the drift, in box units per second.
uniform vec3 drift = vec3(0.04, 0.0, 0.02);
// Fraction of the box width over which the sides fade out.
uniform float edge_fade : hint_range(0.01, 0.5) = 0.3;

group_uniforms look;
uniform vec4 color_low : source_color = vec4(0.5, 0.58, 0.68, 1.0);
uniform vec4 color_high : source_color = vec4(0.22, 0.28, 0.4, 1.0);
// Brightness of the fog colour.
uniform float brightness : hint_range(0.0, 3.0) = 1.0;

varying vec3 v_exit;
varying vec3 v_origin;

float fg_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float fg_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fg_hash(i), fg_hash(i + vec3(1.0, 0.0, 0.0)), f.x),
			mix(fg_hash(i + vec3(0.0, 1.0, 0.0)), fg_hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
			mix(mix(fg_hash(i + vec3(0.0, 0.0, 1.0)), fg_hash(i + vec3(1.0, 0.0, 1.0)), f.x),
			mix(fg_hash(i + vec3(0.0, 1.0, 1.0)), fg_hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

float fg_density(vec3 p) {
	vec3 q = p * noise_scale + drift * TIME * noise_scale;
	float n = fg_noise(q) * 0.6 + fg_noise(q * 2.1 + 5.0) * 0.3 + fg_noise(q * 4.3 + 11.0) * 0.1;
	float h = clamp(0.5 - p.y, 0.0, 1.0);
	float prof = exp(-h * height_falloff * 2.0) * smoothstep(0.0, 0.08, 0.5 - p.y + 0.5);
	float ex = smoothstep(0.0, edge_fade, 0.5 - abs(p.x)) * smoothstep(0.0, edge_fade, 0.5 - abs(p.z));
	float top = smoothstep(0.0, 0.2, 0.5 - p.y);
	float pat = mix(1.0, smoothstep(0.3, 0.8, n), patchiness);
	return pat * prof * ex * top;
}

void vertex() {
	v_exit = VERTEX;
	v_origin = (inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz;
}

void fragment() {
	vec3 ro = v_origin;
	vec3 rd = v_exit - ro;
	vec3 inv = 1.0 / (rd + vec3(0.000001));
	vec3 t1 = (vec3(-0.5) - ro) * inv;
	vec3 t2 = (vec3(0.5) - ro) * inv;
	vec3 tmin = min(t1, t2);
	float tnear = max(max(tmin.x, tmin.y), max(tmin.z, 0.0));
	float depth = texture(fg_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 vpos = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vpos.xyz /= vpos.w;
	vec3 wpos = (INV_VIEW_MATRIX * vec4(vpos.xyz, 1.0)).xyz;
	vec3 opos = (inverse(MODEL_MATRIX) * vec4(wpos, 1.0)).xyz;
	float tscene = dot(opos - ro, rd) / dot(rd, rd);
	float tfar = clamp(tscene, 0.0, 1.0);
	ALPHA = 0.0;
	if (tfar > tnear) {
		const int STEPS = 24;
		float jitter = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
		float wlen = length((MODEL_MATRIX * vec4(rd, 0.0)).xyz) * (tfar - tnear) / float(STEPS);
		float trans = 1.0;
		vec3 acc = vec3(0.0);
		for (int i = 0; i < STEPS; i++) {
			float t = mix(tnear, tfar, (float(i) + jitter) / float(STEPS));
			vec3 p = ro + rd * t;
			float d = fg_density(p);
			float a = 1.0 - exp(-d * density * wlen);
			vec3 col = mix(color_low.rgb, color_high.rgb, clamp(p.y + 0.5, 0.0, 1.0));
			acc += col * a * trans;
			trans *= 1.0 - a;
		}
		float alpha = 1.0 - trans;
		ALBEDO = acc / max(alpha, 0.0001) * brightness;
		ALPHA = alpha;
	}
}
