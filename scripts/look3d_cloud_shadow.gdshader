shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Drifting cloud shade laid over the ground as a transparent sheet (scripts/look3d_atmosphere.gd, off by default).
// Ours: the godotshaders "cloud shadows analytically" shader replaces the ground's own colour, so this is a plain overlay.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 shade : source_color = vec3(0.16, 0.2, 0.36);
uniform float strength : hint_range(0.0, 1.0) = 0.3;
uniform float tile = 0.03;
uniform vec2 wind = vec2(0.012, 0.005);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise, world.xz * tile + wind * TIME).r;
	float c = smoothstep(0.5, 0.72, n);
	ALBEDO = shade;
	ALPHA = c * strength;
}
