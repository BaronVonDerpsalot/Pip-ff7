// Adapted from "Flat Parallax Turf" (CC0), https://godotshaders.com/shader/flat-parallax-turf/
// Changed: takes its coordinates from world position (our terrain tiles have no UVs or tangents).
shader_type spatial;

uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_noise_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D colour_noise_texture : filter_linear_mipmap, repeat_enable;
uniform int layers = 10;
uniform float depth = 0.6;
uniform float depth_strength = 0.4;
uniform float shape_detail_mix_factor = 0.4;
uniform float tile_metres = 7.0;
uniform vec3 highlight_color : source_color = vec3(0.55, 0.70, 0.26);
uniform vec3 base_color : source_color = vec3(0.22, 0.40, 0.12);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - world);
	vec2 uv = world.xz / tile_metres;
	vec2 uv_step = to_cam.xz / max(to_cam.y, 0.25) * depth / tile_metres / float(layers);
	vec2 patch_uv = world.xz / 60.0;
	vec3 tip = mix(highlight_color, highlight_color * vec3(1.15, 1.05, 0.7), texture(colour_noise_texture, patch_uv).x);
	vec3 col = base_color;
	for (int i = 0; i < layers; i++) {
		float r = float(i) / float(layers);
		float n = mix(texture(noise_texture, uv).x, texture(detail_noise_texture, uv * 4.0).x, 1.0 - shape_detail_mix_factor);
		if (n > (depth_strength + 0.3) * (1.0 - r)) {
			col = mix(tip, base_color, r);
			break;
		}
		uv -= uv_step;
	}
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.05;
}
