// Grass Wind Shader (Swaying Blades with Moving Gusts) for Godot 4
// MIT License. Copyright (c) 2026 gennai (https://gennai.itch.io)
// https://godotshaders.com/shader/grass-wind-shader-swaying-blades-with-moving-gusts/
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec2 wind_direction = vec2(1.0, 0.35);
uniform float wind_strength : hint_range(0.0, 2.0) = 0.55;
uniform float wind_speed : hint_range(0.0, 4.0) = 1.0;
uniform float gust_scale : hint_range(0.02, 1.0) = 0.1;
uniform float flutter : hint_range(0.0, 1.0) = 0.3;
uniform float blade_height : hint_range(0.1, 3.0) = 0.9;
uniform float tip_sharpness : hint_range(0.3, 3.0) = 1.0;
uniform float base_width : hint_range(0.3, 1.0) = 0.9;
uniform vec4 color_base : source_color = vec4(0.02, 0.1, 0.04, 1.0);
uniform vec4 color_tip : source_color = vec4(0.3, 0.62, 0.16, 1.0);
uniform float color_variation : hint_range(0.0, 1.0) = 0.35;
uniform float gust_light : hint_range(0.0, 2.0) = 0.7;

varying float v_gust;
varying float v_rnd;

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
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	vec2 wd = normalize(wind_direction + vec2(0.0001, 0.0));
	float t = TIME * wind_speed;
	float g = gr_noise(root.xz * gust_scale - wd * t * 1.6);
	g += 0.5 * gr_noise(root.xz * gust_scale * 2.3 - wd * t * 2.1 + 7.0);
	g = smoothstep(0.35, 1.0, g / 1.5 * 1.35);
	float rnd = gr_hash(root.xz * 7.13);
	float fl = sin(t * 6.0 + rnd * 40.0 + root.x * 1.7) * flutter * (0.4 + g);
	float bend = (0.12 + g) * wind_strength + fl * wind_strength * 0.25;
	float hh = h * h;
	float len = blade_height * length(MODEL_MATRIX[1].xyz);
	vec3 off = vec3(wd.x, 0.0, wd.y) * bend * hh * len / max(blade_height, 0.01);
	off.y = -dot(off, off) * 0.4 / max(len, 0.01);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * off;
	v_gust = g;
	v_rnd = rnd;
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float x = abs(UV.x * 2.0 - 1.0);
	float w = base_width * (1.0 - pow(h, tip_sharpness));
	if (x > w || h > 0.995) {
		discard;
	}
	vec3 c = mix(color_base.rgb, color_tip.rgb, pow(h, 0.8));
	c *= 1.0 - color_variation * (v_rnd - 0.5);
	c += color_tip.rgb * v_gust * gust_light * h * 0.6;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
