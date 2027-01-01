// Swaying grass tufts for the 3D districts' ground cover (THE-227).
// Wind and gusts from "Grass Wind Shader (Swaying Blades with Moving Gusts)" for Godot 4,
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
// https://godotshaders.com/shader/grass-wind-shader-swaying-blades-with-moving-gusts/
// Changed here: the mesh is a tuft of tapered blades (no cut-out), and tufts shrink away with distance.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

#include "res://scripts/grass_stir.gdshaderinc"

uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float wind_strength = 0.16;
uniform float wind_speed = 1.0;
uniform float gust_scale = 0.1;
uniform float flutter = 0.3;
uniform float blade_height = 0.4;
uniform vec4 color_base : source_color = vec4(0.247, 0.431, 0.149, 1.0);
uniform vec4 color_tip : source_color = vec4(0.643, 0.769, 0.333, 1.0);
uniform float color_variation = 0.35;
uniform float gust_light = 0.7;
uniform float blown_light = 0.0;   // how much paler still it shows laid flat (Tidesend, whose own wind hardly lights it)
uniform float fade_start = 24.0;
uniform float fade_end = 34.0;

varying float v_gust;
varying float v_rnd;
varying float v_blown;

float gr_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float gr_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gr_hash(i), gr_hash(i + vec2(1.0, 0.0)), f.x),
			mix(gr_hash(i + vec2(0.0, 1.0)), gr_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	// a tuft sinks into the turf as it nears the end of its range, so nothing pops
	VERTEX *= 1.0 - smoothstep(fade_start, fade_end, distance(root, CAMERA_POSITION_WORLD));
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	vec2 wd = normalize(wind_direction);
	float t = TIME * wind_speed;
	float g = gr_noise(root.xz * gust_scale - wd * t * 1.6);
	g += 0.5 * gr_noise(root.xz * gust_scale * 2.3 - wd * t * 2.1 + 7.0);
	g = smoothstep(0.35, 1.0, g / 1.5 * 1.35);
	float rnd = gr_hash(root.xz * 7.13);
	float fl = sin(t * 6.0 + rnd * 40.0 + root.x * 1.7) * flutter * (0.4 + g);
	float bend = (0.12 + g) * wind_strength + fl * wind_strength * 0.25;
	float len = blade_height * length(MODEL_MATRIX[1].xyz);
	vec3 off = vec3(wd.x, 0.0, wd.y) * bend * h * h * len / blade_height;
	off.y = -dot(off, off) * 0.4 / max(len, 0.01);
	vec3 lean = stir_lean(root.xz);
	off += stir_move(lean, mat3(MODEL_MATRIX) * VERTEX);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	v_gust = max(g, lean.z);   // blown flat it shows its pale side, as in a gust
	v_blown = lean.z;
	v_rnd = rnd;
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 c = mix(color_base.rgb, color_tip.rgb, pow(h, 0.8));
	c *= 1.0 - color_variation * (v_rnd - 0.5);
	c += color_tip.rgb * v_gust * gust_light * h * 0.6;
	c += color_tip.rgb * v_blown * blown_light * (0.35 + 0.65 * h);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
