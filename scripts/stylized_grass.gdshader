shader_type spatial;
render_mode blend_mix;
// Stylized grass blades on a MultiMesh of quads. Ported from Binbun's "Godot Grass Shader" (CC0, free, no
// attribution needed): https://binbun3d.itch.io/godot-grass . Changes: the horizon curve shared with the
// world-map ground, a wind_amount lever, a colour tint, and no depth_prepass_alpha (blades are dithered or cut,
// never blended, so the Compatibility renderer needs no sorting).

uniform bool billboard = true;
uniform sampler2D shape_atlas;
uniform sampler2D shape_texture;
uniform bool use_atlas = true;

group_uniforms Colors;
uniform sampler2D noise_texture;
uniform sampler2D color_gradient;
uniform float random_variation : hint_range(0.0, 1.0, 0.001) = 0.002;
uniform vec3 tint = vec3(1.0);

group_uniforms Wind;
uniform sampler2D wind_texture;
uniform vec2 wind_velocity = vec2(1.0, 0.5);
uniform float wind_amount = 1.0;

group_uniforms Transparency;
uniform float alpha_cut_start : hint_range(0.0, 1.0, 0.05) = 0.4;
uniform float alpha_cut_end : hint_range(0.0, 1.0, 0.05) = 0.6;
uniform int alpha_mode : hint_enum("Smooth", "Dithered", "Cut") = 1;

group_uniforms Horizon;
uniform float curve = 0.0018;
uniform vec3 curve_centre = vec3(0.0);

varying flat int id;
varying vec3 world_pos;

#include "res://scripts/binbun_dither.gdshaderinc"

vec2 atlas_uv(vec2 uv, int index, int size) {
	int tile_count = size * size;
	int i = index % tile_count;
	float x = float(i % size);
	float y = float(i / size);
	vec2 tile_size = 1.0 / vec2(float(size));
	return uv * tile_size + (vec2(x, y) * tile_size);
}

float randomf(int index, int seed) {
	return sin(float(index + seed)) * 0.5 + 0.5;
}

vec3 wind(vec2 uv) {
	float n = textureLod(wind_texture, (world_pos.xz * 0.03) - (vec2(TIME * 0.01) * wind_velocity), 0.0).r;
	float affect = pow(1.0 - uv.y, 2.0);
	return vec3(n * wind_velocity.x, 0.0, n * wind_velocity.y) * 0.25 * wind_amount * affect;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	id = INSTANCE_ID;
	vec3 w = wind(UV);
	// The map curves away over the horizon: drop the blade with the ground under it.
	vec2 d = world_pos.xz - curve_centre.xz;
	vec3 drop = vec3(0.0, -dot(d, d) * curve, 0.0);
	if (billboard) {
		mat4 billboard_matrix = mat4(
				MAIN_CAM_INV_VIEW_MATRIX[0],
				MAIN_CAM_INV_VIEW_MATRIX[1],
				MAIN_CAM_INV_VIEW_MATRIX[2],
				MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * billboard_matrix;
		VERTEX += (VIEW_MATRIX * vec4(w + drop, 0.0)).xyz;
	} else {
		VERTEX += w + drop;
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float shape_value = texture(shape_texture, UV).r;
	if (use_atlas) {
		shape_value = texture(shape_atlas, atlas_uv(UV, id, 2)).r;
	}
	float noise_value = texture(noise_texture, world_pos.xz * 0.1).r;
	if (randomf(id, 1) < random_variation) noise_value += 0.4;
	vec4 color = texture(color_gradient, vec2(noise_value, 0.0));
	ALBEDO = color.rgb * tint;

	if (alpha_mode == 0) {
		ALPHA = shape_value;
	} else {
		float alpha = clamp((shape_value - alpha_cut_start) / (alpha_cut_end - alpha_cut_start), 0.0, 1.0);
		if (alpha_mode == 1) {
			alpha = step(bayer4(FRAGCOORD.xy) + 0.01, alpha);
		}
		if (alpha < 0.1) discard;
	}
}

void light() {
	DIFFUSE_LIGHT += dot(LIGHT, NORMAL) * ATTENUATION;
}
